import Observation
import SwiftUI
import FoxMymacCore

/// Merkt sich das Hilfethema, damit der Hilfe-Knopf eines Bereichs direkt dorthin springt.
@MainActor
@Observable
final class HelpNavigator {
    static let windowID = "help"
    var topicID: String? = "start"
}

/// Hilfefenster: links die Themen, rechts die Erklärung. Alles liegt in der App, nichts kommt aus dem Netz.
struct HelpView: View {
    @Bindable var navigator: HelpNavigator
    @State private var query = ""
    private let topics: [HelpTopic]

    init(navigator: HelpNavigator, content: HelpContent? = HelpContent.bundled()) {
        self.navigator = navigator
        self.topics = content?.topics ?? []
    }

    private var visible: [HelpTopic] { topics.filter { $0.matches(query) } }

    var body: some View {
        NavigationSplitView {
            List(visible, selection: $navigator.topicID) { topic in
                Label(topic.title, systemImage: topic.icon).tag(topic.id)
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 230)
            .searchable(text: $query, placement: .sidebar, prompt: Text("Hilfe durchsuchen"))
        } detail: {
            if let topic = topics.first(where: { $0.id == navigator.topicID }) {
                HelpTopicView(topic: topic).id(topic.id)
            } else if topics.isEmpty {
                ContentUnavailableView("Die Hilfe ist nur im App-Paket enthalten.", systemImage: "questionmark.circle")
            } else {
                ContentUnavailableView("Wähle links ein Thema.", systemImage: "questionmark.circle")
            }
        }
    }
}

private struct HelpTopicView: View {
    let topic: HelpTopic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(topic.title).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                Text(topic.text)

                if !topic.results.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Was die Ergebnisse bedeuten").font(.headline).accessibilityAddTraits(.isHeader)
                        ForEach(topic.results, id: \.term) { result in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(result.term).font(.body.bold())
                                Text(result.meaning)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }

                if !topic.tips.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Gut zu wissen").font(.headline).accessibilityAddTraits(.isHeader)
                        ForEach(topic.tips, id: \.self) { Text($0) }
                    }
                }
            }
            .textSelection(.enabled)
            .padding(24)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Fragezeichen in der Symbolleiste: öffnet die Hilfe zum gerade gezeigten Bereich.
struct HelpButton: View {
    let topicID: String
    @Environment(HelpNavigator.self) private var navigator
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button {
            navigator.topicID = topicID
            openWindow(id: HelpNavigator.windowID)
        } label: {
            Label("Hilfe zu diesem Bereich", systemImage: "questionmark.circle")
        }
        .help("Hilfe zu diesem Bereich")
    }
}

/// Eintrag im Hilfe-Menü (⌘?).
struct HelpMenuButton: View {
    let navigator: HelpNavigator
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("fox_mymac-Hilfe") {
            navigator.topicID = "start"
            openWindow(id: HelpNavigator.windowID)
        }
        .keyboardShortcut("?")
    }
}
