import SwiftUI
import Combine

enum Theme {
    static let red = Color(red: 0.88, green: 0.07, blue: 0.13)
}

struct ScanList: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var created = Date()
    /// barcode value -> number of times it has been scanned
    var counts: [String: Int] = [:]
    /// every scan in order (oldest first); the last entry is the most recent scan, used for undo
    var history: [String] = []

    var totalCount: Int { counts.values.reduce(0, +) }
    var uniqueCount: Int { counts.count }
    var lastScanned: String? { history.last }

    init(name: String) {
        self.name = name
    }

    enum CodingKeys: String, CodingKey {
        case id, name, created, counts, history
    }

    // Custom decoding so lists saved before `history` existed still load.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        created = try c.decode(Date.self, forKey: .created)
        counts = try c.decode([String: Int].self, forKey: .counts)
        history = try c.decodeIfPresent([String].self, forKey: .history) ?? []
    }
}

final class ListStore: ObservableObject {
    @Published var lists: [ScanList] = []

    private let fileURL: URL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("scan_lists.json")

    init() {
        load()
    }

    func create(name: String) -> UUID {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let list = ScanList(name: trimmed.isEmpty ? "Untitled" : trimmed)
        lists.insert(list, at: 0)
        save()
        return list.id
    }

    func record(code: String, in id: UUID) {
        guard let index = lists.firstIndex(where: { $0.id == id }) else { return }
        lists[index].counts[code, default: 0] += 1
        lists[index].history.append(code)
        save()
    }

    /// Removes the most recent scan from the list.
    func undoLast(in id: UUID) {
        guard let index = lists.firstIndex(where: { $0.id == id }),
              let last = lists[index].history.popLast() else { return }
        if let n = lists[index].counts[last] {
            if n <= 1 {
                lists[index].counts.removeValue(forKey: last)
            } else {
                lists[index].counts[last] = n - 1
            }
        }
        save()
    }

    func delete(_ id: UUID) {
        lists.removeAll { $0.id == id }
        save()
    }

    func list(_ id: UUID) -> ScanList? {
        lists.first { $0.id == id }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([ScanList].self, from: data) else { return }
        lists = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(lists) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
