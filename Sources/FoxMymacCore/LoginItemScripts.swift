import Foundation

public enum AppPathError: Error, Equatable {
    case notAbsolute
    case notAnApplication
}

/// Baut die osascript-Aufrufe für Login-Items über System Events.
public enum LoginItemScripts {
    public static func list() -> OsascriptInvocation {
        let script = """
        tell application "System Events"
            set output to ""
            repeat with li in login items
                set output to output & (name of li) & "|" & (path of li) & linefeed
            end repeat
        end tell
        return output
        """
        return OsascriptInvocation(arguments: ["-e", script])
    }

    // Stand vor W1, unverändert aus LoginItemsService übernommen.
    public static func remove(name: String) -> OsascriptInvocation {
        let script = """
        tell application "System Events" to delete login item "\(name)"
        """
        return OsascriptInvocation(arguments: ["-e", script])
    }

    // Stand vor W1, unverändert aus LoginItemsService übernommen.
    public static func add(appPath: String) throws -> OsascriptInvocation {
        let script = """
        tell application "System Events" to make login item at end with properties {path:"\(appPath)"}
        """
        return OsascriptInvocation(arguments: ["-e", script])
    }

    /// Zerlegt die Ausgabe von `list()` in Name und Pfad.
    public static func parseList(_ output: String) -> [(name: String, path: String)] {
        output.split(separator: "\n").compactMap { line in
            let parts = line.split(separator: "|", maxSplits: 1)
            guard parts.count == 2 else { return nil }
            return (name: String(parts[0]), path: String(parts[1]))
        }
    }
}
