import Foundation

/// Größen für die Anzeige, z. B. „5 GB“ oder „20 MB“ (Zählweise wie im Finder).
public enum ByteSize {
    public static func text(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}
