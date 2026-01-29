import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ExpenseItem.date, order: .reverse) private var items: [ExpenseItem]
    
    @State private var showingScanner = false
    @State private var showingManualEntry = false
    
    var body: some View {
        NavigationView {
            List {
                if items.isEmpty {
                    ContentUnavailableView("No Receipts Yet", systemImage: "doc.text.viewfinder", description: Text("Tap the + button to scan a receipt."))
                }
                
                ForEach(items) { item in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(item.vendor)
                                .font(.headline)
                            Text(item.date.formatted(date: .numeric, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(item.amount, format: .currency(code: "USD"))
                                .bold()
                            Text(item.category)
                                .font(.caption2)
                                .padding(4)
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(4)
                        }
                    }
                }
                .onDelete(perform: deleteItems)
            }
            .navigationTitle("Expenses")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingScanner = true }) {
                        Label("Scan Receipt", systemImage: "camera")
                    }
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    EditButton()
                }
            }
            .sheet(isPresented: $showingScanner) {
                ScannerView { result in
                    switch result {
                    case .success(let expense):
                        modelContext.insert(expense)
                    case .failure(let error):
                        print("Scanning failed: \(error.localizedDescription)")
                    }
                    showingScanner = false
                }
            }
        }
    }
    
    private func deleteItems(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(items[index])
            }
        }
    }
}
