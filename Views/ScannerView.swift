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
            
            // We need to set recognitionLevel to .accurate for receipt data
            let request = VNRecognizeTextRequest { [weak self] request, error in
                guard let observations = request.results as? [VNRecognizedTextObservation], error == nil else {
                    self?.completion(.failure(error ?? NSError(domain: "OCR", code: -1, userInfo: nil)))
                    return
                }
                
                // Process the full text to find items
                let (vendor, total, items) = self?.parseReceipt(observations) ?? ("Unknown", 0.0, [])
                
                let newItem = ExpenseItem(
                    vendor: vendor,
                    amount: total,
                    date: Date(),
                    category: "Uncategorized",
                    receiptImageData: image.jpegData(compressionQuality: 0.8),
                    items: items
                )
                
                DispatchQueue.main.async {
                    self?.completion(.success(newItem))
                }
            }
            
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            
            DispatchQueue.global(qos: .userInitiated).async {
                try? handler.perform([request])
            }
        }
        
        private func parseReceipt(_ observations: [VNRecognizedTextObservation]) -> (String, Double, [LineItem]) {
            // Get all text strings
            let fullText = observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
            let lines = fullText.components(separatedBy: "\n")
            
            var vendor: String = "Unknown"
            var items: [LineItem] = []
            var potentialTotals: [Double] = []
            
            // Regex to find "Item Name ... Price"
            // Looks for: text, maybe spaces, maybe $, then digits.digits
            let lineItemPattern = #"^(.+?)\s+\$?\s*(\d+\.\d{2})$"#
            
            // Regex to check if a line is likely the vendor (heuristics: no numbers, shortish, top of file)
            // For now, we just take the first non-empty line as Vendor
            if let firstLine = lines.first(where: { !$0.isEmpty }) {
                vendor = firstLine
            }
            
            for line in lines {
                // Check if it's a line item
                if let (name, price) = extractLineItem(from: line, pattern: lineItemPattern) {
                    // Filter out likely non-items based on keywords
                    let lowerName = name.lowercased()
                    if isSummaryLine(lowerName) {
                        potentialTotals.append(price)
                    } else {
                        items.append(LineItem(name: name, price: price))
                    }
                }
            }
            
            // If we found items, the total is likely the max of the "summary" prices, or the sum of items
            // Fallback: just find the max number in the whole text like before
            let maxPrice = potentialTotals.max() ?? items.map { $0.price }.reduce(0, +)
            
            // Double check: scan the whole text for the largest number again, just in case OCR missed the structure but got the number
            let fallbackTotal = extractMaxAmount(from: fullText)
            let finalTotal = max(maxPrice, fallbackTotal)
            
            return (vendor, finalTotal, items)
        }
        
        private func isSummaryLine(_ text: String) -> Bool {
            let keywords = ["total", "subtotal", "tax", "balance", "amount", "change", "cash", "credit", "visa", "debit"]
            return keywords.contains { text.contains($0) }
        }
        
        private func extractLineItem(from line: String, pattern: String) -> (String, Double)? {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
            let nsString = line as NSString
            let results = regex.matches(in: line, range: NSRange(location: 0, length: nsString.length))
            
            guard let result = results.first, result.numberOfRanges == 3 else { return nil }
            
            let nameRange = result.range(at: 1)
            let priceRange = result.range(at: 2)
            
            let name = nsString.substring(with: nameRange).trimmingCharacters(in: .whitespacesAndNewlines)
            let priceString = nsString.substring(with: priceRange)
            
            guard let price = Double(priceString) else { return nil }
            
            return (name, price)
        }
        
        private func extractMaxAmount(from text: String) -> Double {
            let pattern = #"\$?\d+\.\d{2}"#
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return 0.0 }
            
            let nsString = text as NSString
            let results = regex.matches(in: text, range: NSRange(location: 0, length: nsString.length))
            
            let amounts = results.map { result -> Double in
                let stringVal = nsString.substring(with: result.range).replacingOccurrences(of: "$", with: "")
                return Double(stringVal) ?? 0.0
            }
            
            return amounts.max() ?? 0.0
        }
    }
}
