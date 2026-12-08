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
                    HStack(spacing: 12) {
                        IslandContentMenu(
                            label: "Choisir le contenu de l'île…",
                            systemImage: "slider.horizontal.3",
                            onOpenModule: { selectedModule = $0 }
                        )
                        .font(.subheadline.weight(.semibold))
                    }
                } header: {
                    Text("Activité en direct")
                }

                Section {
                    IslandPreviewView()
                } header: {
                    Text("Aperçu interactif")
                } footer: {
                    Text("Démo des gestes de la version Android : appui simple = déployer/réduire, triple-appui = point, double-appui sur le point = restaurer. Glissez la pilule pour l'effet jelly.")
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
            .navigationTitle("Andronomic Island")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    IslandContentMenu(
                        label: "Contenu",
                        systemImage: "square.grid.2x2.fill",
                        onOpenModule: { selectedModule = $0 }
                    )
                }
            }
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
        case .clock:
            ClockModuleView()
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
        case .clock:
            return "L'heure, auto-actualisée"
        case .customText:
            return "Afficher un texte libre dans l'île"
        }
    }

    private func handle(link url: URL?) {
        guard let url, url.scheme == "andronic" else { return }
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

/// Menu rapide : choisir et lancer directement le contenu affiché dans l'île,
/// sans passer par les formulaires détaillés.
struct IslandContentMenu: View {
    @EnvironmentObject private var themeStore: ThemeStore

    var label: String
    var systemImage: String
    var onOpenModule: (IslandModule) -> Void

    private let timerPresets = [1, 5, 10, 25, 45, 60]

    var body: some View {
        Menu {
            Section("Minuteur") {
                ForEach(timerPresets, id: \.self) { minutes in
                    Button("\(minutes) min") {
                        startTimer(minutes: minutes)
                    }
                }
            }

            Section("Musique") {
                Button {
                    onOpenModule(.music)
                } label: {
                    Label("Choisir un titre…", systemImage: "music.note.list")
                }
            }

            Section("Divers") {
                Button {
                    startClock()
                } label: {
                    Label("Horloge", systemImage: "clock")
                }
                Button {
                    startBattery()
                } label: {
                    Label("Batterie", systemImage: "battery.75percent")
                }
                Button {
                    onOpenModule(.customText)
                } label: {
                    Label("Texte personnalisé…", systemImage: "text.bubble")
                }
            }

            Section {
                Button(role: .destructive) {
                    Task { await LiveActivityManager.shared.endAll() }
                } label: {
                    Label("Arrêter l'activité", systemImage: "stop.fill")
                }
            }
        } label: {
            Label(label, systemImage: systemImage)
        }
    }

    private func startTimer(minutes: Int) {
        var state = IslandAttributes.ContentState.base(module: .timer, accentHex: themeStore.accentHex)
        let end = Date().addingTimeInterval(Double(minutes) * 60)
        state.timerEnd = end
        state.timerLabel = "Minuteur \(minutes) min"
        Task {
            await LiveActivityManager.shared.startActivity(named: IslandModule.timer.rawValue, state: state, staleDate: end)
        }
    }

    private func startClock() {
        var state = IslandAttributes.ContentState.base(module: .clock, accentHex: themeStore.accentHex)
        Task {
            await LiveActivityManager.shared.startActivity(named: IslandModule.clock.rawValue, state: state)
        }
    }

    private func startBattery() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let device = UIDevice.current
        var state = IslandAttributes.ContentState.base(module: .battery, accentHex: themeStore.accentHex)
        if device.batteryState != .unknown, device.batteryLevel >= 0 {
            state.batteryLevel = max(0, min(100, Int(round(device.batteryLevel * 100))))
            state.batteryCharging = device.batteryState == .charging || device.batteryState == .full
        }
        Task {
            let manager = LiveActivityManager.shared
            await manager.startActivity(named: IslandModule.battery.rawValue, state: state)
            manager.startBatteryMonitoring()
        }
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
                            .fill(Color(glassHex: theme.hex))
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

/// Recréation des gestes et de la physique de la version Android
/// (point 16 dp, jelly stretch, déploiement) dans un aperçu interactif :
/// la vraie Live Activity iOS ne permet pas les gestes personnalisés.
struct IslandPreviewView: View {
    private enum PreviewMode {
        case compact
        case expanded
        case dot
    }

    @State private var mode: PreviewMode = .compact
    @State private var dragOffset: CGFloat = 0
    @State private var jelly: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 0.08), Color(white: 0.02)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: mode == .expanded ? 165 : 115)

                pill(maxIslandWidth: geo.size.width * 0.9)
            }
            .frame(maxWidth: .infinity)
        }
        .frame(height: 175)
        .frame(maxWidth: .infinity)
        .listRowBackground(Color.clear)
    }

    @ViewBuilder
    private func pill(maxIslandWidth: CGFloat) -> some View {
        switch mode {
        case .dot:
            Circle()
                .fill(Color.black)
                .frame(width: 16, height: 16)
                .overlay {
                    Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                }
                .transition(.scale.combined(with: .opacity))
                .onTapGesture(count: 2) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                        mode = .compact
                    }
                }
        case .compact:
            HStack(spacing: 10) {
                Image(systemName: "timer")
                    .foregroundStyle(.teal)
                Text("04:59")
                    .font(.system(.callout, design: .monospaced).weight(.semibold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color.black, in: Capsule())
            .overlay {
                Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
            }
            .frame(maxWidth: maxIslandWidth)
            .scaleEffect(x: 1 + jelly, y: 1 - jelly * 0.6)
            .offset(x: dragOffset)
            .transition(.scale.combined(with: .opacity))
            .gesture(jellyDrag)
            .onTapGesture {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                    mode = .expanded
                }
            }
            .onTapGesture(count: 3) {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                    mode = .dot
                }
            }
        case .expanded:
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "timer")
                        .foregroundStyle(.teal)
                    Text("Minuteur 5 min")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text("04:59")
                        .font(.system(.callout, design: .monospaced).weight(.semibold))
                        .foregroundStyle(.teal)
                }
                HStack(spacing: 8) {
                    Label("Arrêter", systemImage: "stop.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.red)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay {
                            Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                        }
                    Label("Réduire", systemImage: "arrow.down.right.and.arrow.up.left")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay {
                            Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                        }
                }
            }
            .padding(16)
            .background(Color.black, in: RoundedRectangle(cornerRadius: 28))
            .overlay {
                RoundedRectangle(cornerRadius: 28)
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
            }
            .frame(maxWidth: maxIslandWidth)
            .transition(.scale(scale: 0.6).combined(with: .opacity))
            .onTapGesture {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                    mode = .compact
                }
            }
        }
    }

    private var jellyDrag: some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = value.translation.width * 0.4
                let speed = abs(value.predictedEndTranslation.width - value.translation.width)
                jelly = min(0.25, speed / 3000)
            }
            .onEnded { _ in
                withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) {
                    dragOffset = 0
                    jelly = 0
                }
            }
    }
}
