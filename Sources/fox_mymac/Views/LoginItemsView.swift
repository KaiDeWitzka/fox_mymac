import SwiftUI

struct LoginItemsView: View {
    @Bindable var service: LoginItemsService
    @State private var appPath = "/Applications"

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Login-Items")
                .font(.largeTitle.bold())

            if !service.automationGranted {
                ContentUnavailableView(
                    "Automation-Berechtigung nötig",
                    systemImage: "lock.shield",
                    description: Text("Systemeinstellungen → Datenschutz & Sicherheit → Automation → dieses Tool erlauben und „System Events“ anhaken, dann aktualisieren.")
                )
            }

            List(service.items) { item in
                HStack {
                    VStack(alignment: .leading) {
                        Text(item.name).font(.headline)
                        Text(item.path)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Button(role: .destructive) {
                        service.remove(item)
                    } label: {
                        Label("Entfernen", systemImage: "minus.circle")
                    }
                    .buttonStyle(.borderless)
                }
                .padding(.vertical, 2)
            }

            HStack {
                Text(service.statusMessage)
                    .foregroundStyle(.secondary)
                if service.hasFailed { LogButton() }
                Spacer()
                TextField("App-Pfad", text: $appPath)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 320)
                Button("App hinzufügen") {
                    service.addApp(at: appPath)
                }
                Button("Aktualisieren") {
                    service.refresh()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .onAppear { service.refresh() }
    }
}
