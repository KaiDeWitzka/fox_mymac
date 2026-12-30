import Foundation

/// Version samt Commit, aus dem die App gebaut wurde, z. B. „1.1.0 (5bac466)“. Zwischen zwei Releases
/// tragen alle Bauten dieselbe Version; erst der Commit zeigt, ob eine Änderung schon enthalten ist.
public enum AppVersion {
    /// Trägt `scripts/build-app.sh` in die Info.plist ein.
    static let commitKey = "FoxCommit"

    public static var current: String { text(info: Bundle.main.infoDictionary ?? [:]) }

    static func text(info: [String: Any]) -> String {
        let version = info["CFBundleShortVersionString"] as? String ?? "?"
        guard let commit = info[commitKey] as? String, !commit.isEmpty else { return version }
        return "\(version) (\(commit))"
    }
}
