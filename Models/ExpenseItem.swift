import Foundation
import SwiftData

@Model
final class ExpenseItem {
    var id: UUID
    var vendor: String
    var amount: Double
    var date: Date
    var category: String
    var receiptImageData: Data? // Storing image locally for now
    
    init(vendor: String = "Unknown", amount: Double = 0.0, date: Date = Date(), category: String = "Uncategorized", receiptImageData: Data? = nil) {
        self.id = UUID()
        self.vendor = vendor
        self.amount = amount
        self.date = date
        self.category = category
        self.receiptImageData = receiptImageData
    }
}
