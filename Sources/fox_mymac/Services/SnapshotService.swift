import Foundation
import Observation
import FoxMymacCore

/// A17: lokale Time-Machine-Snapshots – nur lesend (`tmutil listlocalsnapshots /`).
@MainActor
@Observable
final class SnapshotService {
    var snapshots: [LocalSnapshot] = []
    var isLoading = false
    var statusMessage = ""

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        let output = await Task.detached {
            ShellRunner.run("/usr/bin/tmutil", ["listlocalsnapshots", "/"]) ?? ""
        }.value
        snapshots = SnapshotParsing.parseList(output).sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
        statusMessage = snapshots.isEmpty
            ? String(localized: "Keine lokalen Snapshots vorhanden.")
            : String(format: String(localized: "%lld lokale Snapshots – sie können Speicher binden, obwohl der Finder Platz anzeigt. Löschen nur über Time Machine bzw. später per Admin."), snapshots.count)
    }
}
