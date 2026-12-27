import Foundation

/// Entfernt alles aus Protokolltexten, was den Mac oder seine Nutzer kenntlich macht.
/// Lieber zu viel schwärzen als zu wenig: Das Protokoll landet auch in öffentlichen Fehlermeldungen.
public struct LogRedactor: Sendable {
    static let mark = "…"
    let home: String
    /// Benutzername, voller Name, Rechnername.
    let names: [String]

    public init(home: String, names: [String]) {
        self.home = home
        self.names = names.filter { $0.count >= 2 }.sorted { $0.count > $1.count }
    }

    public static func current() -> LogRedactor {
        // gethostname statt ProcessInfo.hostName: Letzteres kann auf eine DNS-Antwort warten.
        var buffer = [CChar](repeating: 0, count: 256)
        gethostname(&buffer, buffer.count - 1)
        let host = String(cString: buffer)
        let short = host.split(separator: ".").first.map(String.init) ?? host
        return LogRedactor(home: NSHomeDirectory(), names: [
            NSUserName(), NSFullUserName(), host, short, short.replacingOccurrences(of: "-", with: " ")
        ])
    }

    /// Eine Zeile, höchstens `maxLength` Zeichen, ohne persönliche Angaben.
    public func clean(_ text: String, maxLength: Int = 300) -> String {
        var result = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        if home.count > 1 { result = result.replacingOccurrences(of: home, with: "~") }
        let mark = Self.mark
        // Unterhalb des Benutzerordners bleibt nur die erste Ebene stehen, z. B. „~/Library/…“.
        result = Self.replace(#"~/([^/\s"']+)/[^"'\n]*"#, in: result, with: "~/$1/\(mark)")
        result = Self.replace(#"/Users/[^/\s"']+(/[^"'\n]*)?"#, in: result, with: "/Users/\(mark)")
        result = Self.replace(#"/Volumes/[^"'\n]+"#, in: result, with: "/Volumes/\(mark)")
        for name in names {
            let word = #"(?i)(?<![\p{L}\p{N}])"# + NSRegularExpression.escapedPattern(for: name) + #"(?![\p{L}\p{N}])"#
            result = Self.replace(word, in: result, with: mark)
        }
        for pattern in Self.identifiers { result = Self.replace(pattern, in: result, with: mark) }
        return result.count > maxLength ? String(result.prefix(maxLength)) + mark : result
    }

    private static let identifiers = [
        #"[\w.+-]+@[\w-]+(\.[\w-]+)+"#,                                                // E-Mail
        #"\b[0-9A-Fa-f]{8}(-[0-9A-Fa-f]{4}){3}-[0-9A-Fa-f]{12}\b"#,                    // UUID
        #"\b([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}\b"#,                                 // MAC-Adresse
        #"\b\d{1,3}(\.\d{1,3}){3}\b"#,                                                 // IPv4
        #"\b(?=[A-Z0-9]*[0-9])(?=[A-Z0-9]*[A-Z])[A-Z0-9]{8,17}\b"#                     // Seriennummer, Team-ID
    ]

    private static func replace(_ pattern: String, in text: String, with template: String) -> String {
        text.replacingOccurrences(of: pattern, with: template, options: .regularExpression)
    }

    /// Name eines Befehls fürs Protokoll: Programm und unverfängliche Argumente. Pfade, Skripte und
    /// Kennungen fremder Programme fallen weg.
    public static func commandLabel(path: String, arguments: [String]) -> String {
        let harmless = arguments.filter {
            $0.range(of: #"^(-{0,2}[A-Za-z][A-Za-z0-9-]*|com\.apple\.[A-Za-z]+)$"#, options: .regularExpression) != nil
        }
        return ([(path as NSString).lastPathComponent] + harmless).joined(separator: " ")
    }
}
