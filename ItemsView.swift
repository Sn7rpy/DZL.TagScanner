import SwiftUI

struct ItemsView: View {
    @EnvironmentObject var store: ListStore
    @Environment(\.dismiss) private var dismiss

    let listID: UUID

    @State private var csvURL: URL?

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

            ScrollView {
                LazyVStack(spacing: 0) {
                    if sortedItems.isEmpty {
                        Text("Nothing scanned yet.")
                            .font(.system(size: 15))
                            .foregroundColor(Color.black.opacity(0.5))
                            .padding(.top, 32)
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
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)

                        Rectangle()
                            .fill(Color.black.opacity(0.15))
                            .frame(height: 1)
                    }
                }
            }
        }
        .background(Color.white.ignoresSafeArea())
        .onAppear { csvURL = makeCSV() }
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

        var csv = "Barcode, \n"
        for item in sortedItems {
            for _ in 0..<item.count{
                csv += "\(escape(item.code)), \n"}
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
