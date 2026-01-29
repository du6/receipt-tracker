import SwiftUI
import VisionKit
import Vision

struct ScannerView: UIViewControllerRepresentable {
    var completion: (Result<ExpenseItem, Error>) -> Void
    
    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let scannerViewController = VNDocumentCameraViewController()
        scannerViewController.delegate = context.coordinator
        return scannerViewController
    }
    
    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(completion: completion)
    }
    
    class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        var completion: (Result<ExpenseItem, Error>) -> Void
        
        init(completion: @escaping (Result<ExpenseItem, Error>) -> Void) {
            self.completion = completion
        }
        
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            // Process the first page of the scan
            guard scan.pageCount > 0 else {
                controller.dismiss(animated: true)
                return
            }
            
            let image = scan.imageOfPage(at: 0)
            processImage(image)
        }
        
        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            controller.dismiss(animated: true)
        }
        
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            completion(.failure(error))
            controller.dismiss(animated: true)
        }
        
        private func processImage(_ image: UIImage) {
            guard let cgImage = image.cgImage else { return }
            
            let request = VNRecognizeTextRequest { [weak self] request, error in
                guard let observations = request.results as? [VNRecognizedTextObservation], error == nil else {
                    self?.completion(.failure(error ?? NSError(domain: "OCR", code: -1, userInfo: nil)))
                    return
                }
                
                let recognizedText = observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
                
                // Simple Heuristic Extraction (Very basic - in a real app, use an LLM or stricter Regex)
                let extractedAmount = self?.extractAmount(from: recognizedText) ?? 0.0
                let extractedVendor = self?.extractVendor(from: recognizedText) ?? "Unknown Vendor"
                
                let newItem = ExpenseItem(
                    vendor: extractedVendor,
                    amount: extractedAmount,
                    date: Date(),
                    category: "Uncategorized", // Logic to categorize would go here
                    receiptImageData: image.jpegData(compressionQuality: 0.8)
                )
                
                DispatchQueue.main.async {
                    self?.completion(.success(newItem))
                }
            }
            
            request.recognitionLevel = .accurate
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            
            DispatchQueue.global(qos: .userInitiated).async {
                try? handler.perform([request])
            }
        }
        
        // Basic Regex helper to find the largest dollar amount
        private func extractAmount(from text: String) -> Double {
            // Looks for $XX.XX or XX.XX
            let pattern = "\\$?\\d+\\.\\d{2}"
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return 0.0 }
            
            let nsString = text as NSString
            let results = regex.matches(in: text, range: NSRange(location: 0, length: nsString.length))
            
            let amounts = results.map { result -> Double in
                let stringVal = nsString.substring(with: result.range).replacingOccurrences(of: "$", with: "")
                return Double(stringVal) ?? 0.0
            }
            
            // Assumption: The Total is usually the largest number on the receipt
            return amounts.max() ?? 0.0
        }
        
        private func extractVendor(from text: String) -> String {
            // Assumption: Vendor is usually the first line of text
            let lines = text.split(separator: "\n")
            return lines.first.map(String.init) ?? "Unknown"
        }
    }
}
