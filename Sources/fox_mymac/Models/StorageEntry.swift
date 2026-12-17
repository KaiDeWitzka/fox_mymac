import Foundation

struct StorageEntry: Identifiable, Hashable, Sendable {
    let id = UUID()
    let name: String
    let path: String
    var sizeBytes: Int64
    var isCache: Bool = false

    var sizeText: String {
        ByteCountFormatter.string(fromByteCount: sizeBytes, countStyle: .file)
    }
}
