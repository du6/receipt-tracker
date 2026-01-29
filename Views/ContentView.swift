import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ExpenseItem.date, order: .reverse) private var items: [ExpenseItem]
    
    @State private var showingScanner = false
    
    var body: some View {
        NavigationView {
            List {
                if items.isEmpty {
                    ContentUnavailableView("No Receipts Yet", systemImage: "doc.text.viewfinder", description: Text("Tap the + button to scan a receipt."))
                }
                
                ForEach(items) { item in
                    NavigationLink(destination: ExpenseDetailView(item: item)) {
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
                                if !item.items.isEmpty {
                                    Text("\(item.items.count) items")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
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

struct ExpenseDetailView: View {
    let item: ExpenseItem
    @State private var showingImage = false
    
    var body: some View {
        List {
            Section(header: Text("Details")) {
                HStack {
                    Text("Vendor")
                    Spacer()
                    Text(item.vendor).foregroundStyle(.secondary)
                }
                HStack {
                    Text("Date")
                    Spacer()
                    Text(item.date.formatted(date: .long, time: .short)).foregroundStyle(.secondary)
                }
                HStack {
                    Text("Total Amount")
                    Spacer()
                    Text(item.amount, format: .currency(code: "USD")).bold()
                }
            }
            
            if let imageData = item.receiptImageData, let uiImage = UIImage(data: imageData) {
                Section(header: Text("Receipt Image")) {
                    Button(action: { showingImage = true }) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 200)
                            .cornerRadius(8)
                    }
                }
                .sheet(isPresented: $showingImage) {
                    VStack {
                        HStack {
                            Spacer()
                            Button("Done") { showingImage = false }
                            .padding()
                        }
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                        Spacer()
                    }
                }
            }
            
            Section(header: Text("Items Detected (\(item.items.count))")) {
                if item.items.isEmpty {
                    Text("No individual items detected")
                        .italic()
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(item.items) { lineItem in
                        HStack {
                            Text(lineItem.name)
                            Spacer()
                            Text(lineItem.price, format: .currency(code: "USD"))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Receipt Details")
    }
}
