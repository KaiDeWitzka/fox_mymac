import Foundation

struct LogFileEntry: Identifiable, Hashable, Sendable {
    let id = UUID()
    let path: String
    let name: String
    var sizeBytes: Int64
    var modified: Date
    var isSelected: Bool = false

    var sizeText: String {
        ByteCountFormatter.string(fromByteCount: sizeBytes, countStyle: .file)
    }
}
