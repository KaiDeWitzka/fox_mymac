import Foundation

public enum LogLevel: String, CaseIterable, Sendable {
    case start, ok, note, action
    case failure = "fail"

    /// Fehler und Hinweise: das, was bei der Fehlersuche zählt.
    public var needsAttention: Bool { self == .failure || self == .note }
}

/// Eine Protokollzeile: `Zeitpunkt | Art | Text`.
public struct LogEntry: Equatable, Sendable {
    public let date: Date
    public let level: LogLevel
    public let message: String

    public init(date: Date, level: LogLevel, message: String) {
        self.date = date
        self.level = level
        self.message = message
    }

    public var line: String {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = .current
        return "\(formatter.string(from: date)) | \(level.rawValue) | \(message)"
    }

    public init?(line: String) {
        let parts = line.components(separatedBy: " | ")
        guard parts.count >= 3,
              let date = ISO8601DateFormatter().date(from: parts[0]),
              let level = LogLevel(rawValue: parts[1]) else { return nil }
        self.init(date: date, level: level, message: parts.dropFirst(2).joined(separator: " | "))
    }
}

/// Protokolldatei auf diesem Mac, begrenzt in Größe und Alter.
public struct LogStore: Sendable {
    public let url: URL
    let maxBytes: Int
    let maxAge: TimeInterval

    public init(url: URL, maxBytes: Int = 1_000_000, maxAgeDays: Int = 14) {
        self.url = url
        self.maxBytes = maxBytes
        self.maxAge = TimeInterval(maxAgeDays) * 86_400
    }

    public static func standard() -> LogStore {
        LogStore(url: URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Library/Logs/fox_mymac/fox_mymac.log"))
    }

    func text() -> String {
        (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    }

    func append(_ entry: LogEntry) {
        let data = Data((entry.line + "\n").utf8)
        let size = try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int
        if size == nil { write("") }
        // Auf die Hälfte kürzen, damit nicht jede weitere Zeile die ganze Datei neu schreibt.
        if let size, size + data.count > maxBytes { shrink(to: maxBytes / 2) }
        guard let handle = try? FileHandle(forWritingTo: url) else { return }
        defer { try? handle.close() }
        _ = try? handle.seekToEnd()
        try? handle.write(contentsOf: data)
    }

    /// Entfernt Zeilen, die zu alt oder nicht lesbar sind.
    func removeExpired(now: Date) {
        let lines = text().split(separator: "\n").map(String.init)
        let kept = lines.filter { LogEntry(line: $0).map { now.timeIntervalSince($0.date) <= maxAge } ?? false }
        if kept.count < lines.count { write(kept.map { $0 + "\n" }.joined()) }
    }

    func delete() { try? FileManager.default.removeItem(at: url) }

    private func shrink(to limit: Int) {
        var size = 0
        let kept = text().split(separator: "\n").reversed().prefix { line in
            size += line.utf8.count + 1
            return size <= limit
        }
        write(kept.reversed().map { $0 + "\n" }.joined())
    }

    /// Nur der eigene Benutzer darf die Datei lesen.
    private func write(_ content: String) {
        let manager = FileManager.default
        try? manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? Data(content.utf8).write(to: url, options: .atomic)
        try? manager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}

/// Protokoll der App. Es bleibt auf diesem Mac und wird nie verschickt. Jeder Text läuft durch den
/// `LogRedactor`. Vor `start` schreibt es nichts, Tests hinterlassen also keine Spuren.
public final class AppLog: @unchecked Sendable {
    public static let shared = AppLog()

    private let lock = NSLock()
    private var store: LogStore?
    private var redactor = LogRedactor(home: "", names: [])
    private var lastCleanup = Date.distantPast

    public init() {}

    public func start(store: LogStore = .standard(), redactor: LogRedactor = .current()) {
        lock.lock()
        self.store = store
        self.redactor = redactor
        lastCleanup = .distantPast
        lock.unlock()
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let system = ProcessInfo.processInfo.operatingSystemVersion
        add(.start, "fox_mymac \(version), macOS \(system.majorVersion).\(system.minorVersion).\(system.patchVersion), \(AppLanguage.current)")
    }

    public func stop() {
        lock.lock(); defer { lock.unlock() }
        store = nil
    }

    public var url: URL? {
        lock.lock(); defer { lock.unlock() }
        return store?.url
    }

    /// Auffälligkeit ohne Fehlercode, z. B. eine Ausgabe, die die App nicht versteht.
    public func note(_ message: String) { add(.note, message) }

    /// Zusammenfassung einer gelungenen Prüfung.
    public func summary(_ message: String) { add(.ok, message) }

    /// Etwas wurde verändert. Nur Anzahl und Größe angeben, keine Namen.
    public func action(_ message: String) { add(.action, message) }

    public func command(_ label: String, exitStatus: Int32, seconds: TimeInterval, error: String = "") {
        let detail = error.trimmingCharacters(in: .whitespacesAndNewlines)
        let time = String(format: "%.2f s", seconds)
        add(exitStatus == 0 ? .ok : .failure,
            "\(label) | exit \(exitStatus) | \(time)" + (exitStatus == 0 || detail.isEmpty ? "" : " | \(detail)"))
    }

    public func text() -> String {
        lock.lock(); defer { lock.unlock() }
        return store?.text() ?? ""
    }

    /// Neueste zuerst.
    public func entries() -> [LogEntry] {
        text().split(separator: "\n").reversed().compactMap { LogEntry(line: String($0)) }
    }

    public func delete() {
        lock.lock(); defer { lock.unlock() }
        store?.delete()
    }

    private func add(_ level: LogLevel, _ message: String) {
        lock.lock(); defer { lock.unlock() }
        guard let store else { return }
        let now = Date()
        if now.timeIntervalSince(lastCleanup) > 86_400 {
            store.removeExpired(now: now)
            lastCleanup = now
        }
        store.append(LogEntry(date: now, level: level, message: redactor.clean(message)))
    }
}
