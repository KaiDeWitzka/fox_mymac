import Foundation

struct SystemInfo: Equatable {
    var modelIdentifier: String = ""
    var chip: String = ""
    var cpuBrand: String = ""
    var cpuCores: Int = 0
    var ramBytes: Int64 = 0
    var gpu: String = ""
    var serial: String = ""
    var osVersion: String = ""
    var volumeTotal: Int64 = 0
    var volumeFree: Int64 = 0
    var pendingUpdates: [String] = []

    var ramText: String {
        ByteCountFormatter.string(fromByteCount: ramBytes, countStyle: .memory)
    }

    var volumeTotalText: String {
        ByteCountFormatter.string(fromByteCount: volumeTotal, countStyle: .file)
    }

    var volumeFreeText: String {
        ByteCountFormatter.string(fromByteCount: volumeFree, countStyle: .file)
    }
}
