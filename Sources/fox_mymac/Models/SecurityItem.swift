import Foundation
import FoxMymacCore

struct SecurityItem: Identifiable, Hashable, Sendable {
    let id = UUID()
    let title: String
    let level: SecurityLevel
    let detail: String
    let settingsURL: String?
}

struct LaunchAgentEntry: Identifiable, Hashable, Sendable {
    let id = UUID()
    let label: String
    let path: String
    let location: String
    let startKind: String
    let program: String?
    let programExists: Bool?
    let signedBy: String?
    let running: Bool?
    let pid: Int?
    let lastExitStatus: Int?

    var isOrphaned: Bool {
        programExists == false
    }
}
