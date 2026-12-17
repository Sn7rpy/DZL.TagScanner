import SwiftUI

struct ItemsView: View {
    @EnvironmentObject var store: ListStore
    @Environment(\.dismiss) private var dismiss

    let listID: UUID

    @State private var csvURL: URL?
    @State private var barcodeItem: BarcodeItem?

    private var list: ScanList? { store.list(listID) }

    private var sortedItems: [(code: String, count: Int)] {
        (list?.counts ?? [:])
            .sorted { $0.key < $1.key }
            .map { (code: $0.key, count: $0.value) }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack {
                Button {
                    dismiss()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.down")
                        Text("DONE")
                    }
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundColor(Theme.red)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            VStack(alignment: .leading, spacing: 4) {
                Text(list?.name.uppercased() ?? "")
                    .font(.system(size: 28, weight: .black))
                    .foregroundColor(.black)
                Text("\(list?.totalCount ?? 0) items · \(list?.uniqueCount ?? 0) unique")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color.black.opacity(0.6))
                if !sortedItems.isEmpty {
                    Text("SWIPE AN ITEM RIGHT TO SHOW ITS BARCODE")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(Theme.red)
                        .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)

            // Export button
            Group {
                if let csvURL {
                    ShareLink(item: csvURL) {
                        exportLabel
                    }
                } else {
                    exportLabel.opacity(0.4)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)

            Rectangle().fill(Theme.red).frame(height: 4)

            List {
                if sortedItems.isEmpty {
                    Text("Nothing scanned yet.")
                        .font(.system(size: 15))
                        .foregroundColor(Color.black.opacity(0.5))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 16)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.white)
                }

                ForEach(sortedItems, id: \.code) { item in
                    HStack {
                        Text(item.code)
                            .font(.system(size: 17, weight: .semibold, design: .monospaced))
                            .foregroundColor(.black)
                            .lineLimit(2)
                        Spacer()
                        Text("×\(item.count)")
                            .font(.system(size: 17, weight: .heavy))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Theme.red)
                    }
                    .padding(.vertical, 12)
                    .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                    .listRowBackground(Color.white)
                    .listRowSeparatorTint(Color.black.opacity(0.15))
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        Button {
                            barcodeItem = BarcodeItem(code: item.code)
                        } label: {
                            Image(systemName: "barcode")
                        }
                        .tint(Theme.red)
                        .accessibilityLabel("Show barcode")
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .background(Color.white.ignoresSafeArea())
        .onAppear { csvURL = makeCSV() }
        .fullScreenCover(item: $barcodeItem) { item in
            BarcodeView(code: item.code)
        }
    }

    private var exportLabel: some View {
        HStack {
            Image(systemName: "square.and.arrow.up")
            Text("EXPORT CSV")
        }
        .font(.system(size: 17, weight: .heavy))
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Theme.red)
    }

    private func makeCSV() -> URL? {
        guard let list else { return nil }

        func escape(_ value: String) -> String {
            if value.contains(",") || value.contains("\"") || value.contains("\n") {
                return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
            }
            return value
        }

        var csv = "barcode,count\n"
        for item in sortedItems {
            csv += "\(escape(item.code)),\(item.count)\n"
        }

        let safeName = list.name
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "_")
        let fileName = (safeName.isEmpty ? "scan_list" : safeName) + ".csv"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }
}
