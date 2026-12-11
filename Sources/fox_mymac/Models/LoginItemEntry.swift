import Foundation

struct LoginItemEntry: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let path: String
}
