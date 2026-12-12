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

    // Werte stehen nie im Skripttext, sondern kommen über argv an (W1). Ein Name wie
    // `x" & (do shell script "…") & "` bleibt so ein harmloser String.
    public static func remove(name: String) -> OsascriptInvocation {
        let script = """
        on run argv
            tell application "System Events" to delete login item (item 1 of argv)
        end run
        """
        return OsascriptInvocation(script: script, values: [name])
    }

    /// Fügt eine App als Login-Item hinzu. Erlaubt sind nur absolute Pfade auf ein `.app`-Bundle.
    public static func add(appPath: String) throws -> OsascriptInvocation {
        try validateAppPath(appPath)
        let script = """
        on run argv
            tell application "System Events" to make login item at end with properties {path:(item 1 of argv), hidden:false}
        end run
        """
        return OsascriptInvocation(script: script, values: [appPath])
    }

    public static func validateAppPath(_ path: String) throws {
        guard path.hasPrefix("/") else { throw AppPathError.notAbsolute }
        var trimmed = path
        while trimmed.count > 1 && trimmed.hasSuffix("/") {
            trimmed.removeLast()
        }
        guard trimmed.lowercased().hasSuffix(".app") else { throw AppPathError.notAnApplication }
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
