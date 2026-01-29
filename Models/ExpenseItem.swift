import Foundation
import SwiftData

@Model
final class ExpenseItem {
    var id: UUID
    var vendor: String
    var amount: Double
    var date: Date
    var category: String
    var receiptImageData: Data?
    
    @Relationship(deleteRule: .cascade) var items: [LineItem] = []
    
    init(vendor: String = "Unknown", amount: Double = 0.0, date: Date = Date(), category: String = "Uncategorized", receiptImageData: Data? = nil, items: [LineItem] = []) {
        self.id = UUID()
        self.vendor = vendor
        self.amount = amount
        self.date = date
        self.category = category
        self.receiptImageData = receiptImageData
        self.items = items
    }
}

@Model
final class LineItem {
    var name: String
    var price: Double
    
    init(name: String, price: Double) {
        self.name = name
        self.price = price
    }
}
