import Combine
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var themeStore: ThemeStore
    @ObservedObject private var manager = LiveActivityManager.shared

    @State private var selectedModule: IslandModule?
    @State private var linkMessage: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    statusRow
                } header: {
                    Text("Activité en direct")
                }

                Section {
                    ForEach(IslandModule.allCases, id: \.self) { module in
                        Button {
                            selectedModule = module
                        } label: {
                            moduleRow(module)
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text("Modules")
                } footer: {
                    Text("Un seul module peut occuper l'île à la fois : démarrer un nouveau module remplace le précédent.")
                }

                Section {
                    ThemePickerView()
                } header: {
                    Text("Thème")
                } footer: {
                    Text("La couleur s'applique à l'interface et aux prochaines activités démarrées.")
                }
            }
            .navigationTitle("Freenamic Island")
            .sheet(item: $selectedModule) { module in
                NavigationStack {
                    moduleView(for: module)
                        .navigationTitle(module.displayName)
                        .navigationBarTitleDisplayMode(.inline)
                }
                .presentationDetents([.medium, .large])
            }
            .alert("Activité en direct", isPresented: .init(
                get: { manager.lastErrorMessage != nil },
                set: { if !$0 { manager.lastErrorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(manager.lastErrorMessage ?? "")
            }
            .onReceive(NotificationCenter.default.publisher(for: DeepLinkRouter.received)) { notification in
                handle(link: notification.object as? URL)
            }
        }
    }

    private var statusRow: some View {
        HStack(spacing: 12) {
            Image(systemName: manager.isActive ? "checkmark.seal.fill" : "info.circle")
                .foregroundStyle(manager.isActive ? Color.green : themeStore.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(manager.isActive ? "Un module est actif dans l'île" : "Aucun module actif")
                    .font(.subheadline.weight(.semibold))
                Text(manager.areActivitiesEnabled
                     ? "Activités en direct autorisées sur cet appareil"
                     : "Activez les activités en direct dans Réglages > Face ID & Code")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if manager.isActive {
                Button(role: .destructive) {
                    Task { await manager.endAll() }
                } label: {
                    Text("Arrêter")
                        .font(.caption.weight(.semibold))
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func moduleRow(_ module: IslandModule) -> some View {
        HStack(spacing: 12) {
            Image(systemName: module.symbolName)
                .font(.title3)
                .frame(width: 34, height: 34)
                .background(themeStore.accent.opacity(0.16), in: RoundedRectangle(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 2) {
                Text(module.displayName)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                Text(subtitle(for: module))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: manager.isShowing(module: module) ? "dot.radiowaves.left.and.right" : "chevron.right")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private func moduleView(for module: IslandModule) -> some View {
        switch module {
        case .timer:
            TimerModuleView()
        case .music:
            MusicModuleView()
        case .battery:
            BatteryModuleView()
        case .customText:
            CustomTextModuleView()
        }
    }

    private func subtitle(for module: IslandModule) -> String {
        switch module {
        case .timer:
            return "Compte à rebours auto-actualisé"
        case .music:
            return "Titre, artiste et pochette"
        case .battery:
            return "Niveau de batterie en temps réel"
        case .customText:
            return "Afficher un texte libre dans l'île"
        }
    }

    private func handle(link url: URL?) {
        guard let url, url.scheme == "freenamicisland" else { return }
        if url.host == "stop" {
            Task { await manager.endAll() }
            linkMessage = nil
            return
        }
        guard url.host == "module",
              let name = url.pathComponents.last,
              let module = IslandModule(rawValue: name) else { return }
        selectedModule = module
    }
}

extension IslandModule: Identifiable {
    public var id: String { rawValue }
}

extension LiveActivityManager {
    func isShowing(module: IslandModule) -> Bool {
        currentActivity?.content.state.module == module
    }
}

struct ThemePickerView: View {
    @EnvironmentObject private var themeStore: ThemeStore

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 6), spacing: 14) {
            ForEach(IslandThemes.all) { theme in
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        themeStore.apply(theme)
                    }
                } label: {
                    VStack(spacing: 6) {
                        Circle()
                            .fill(Color(freenamicHex: theme.hex))
                            .frame(width: 40, height: 40)
                            .overlay {
                                if themeStore.accentHex == theme.hex {
                                    Circle().strokeBorder(.primary, lineWidth: 2).padding(-3)
                                }
                            }
                        Text(theme.name)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }
}
