import Foundation
import Observation
import FoxMymacCore

/// B20: Ressourcenfresser – nur lesend via `ps`.
@MainActor
@Observable
final class ResourceService {
    var topCPU: [ProcessLoad] = []
    var isLoading = false
    var statusMessage = ""

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        statusMessage = String(localized: "Prozesse werden gemessen …")
        let result = await Task.detached {
            ShellRunner.run("/bin/ps", ["-Ao", "pid,pcpu,pmem,rss,comm"]).map(ResourceParsing.parsePs) ?? []
        }.value
        topCPU = ResourceParsing.top(result, byCPU: 10)
        statusMessage = String(localized: "Top 10 nach CPU.")
    }
}
