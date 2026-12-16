import SwiftUI

private enum Mono {
    static func label(_ size: CGFloat = 11) -> Font { .system(size: size, design: .monospaced) }
}

struct HubView: View {
    @EnvironmentObject private var router: Router
    @StateObject private var model = HubModel()
    @FocusState private var focused: Bool
    @State private var showSettings = false
    @Environment(\.scenePhase) private var phase
    @AppStorage(Prefs.favKey) private var favCSV = Prefs.favDefault

    private var favorites: [CatalogApp] {
        let ids = Prefs.set(favCSV)
        return AppCatalog.all.filter { ids.contains($0.id) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            ScrollView {
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 20)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.never)

            if let s = model.status {
                Text(s).font(Mono.label(13)).foregroundStyle(.white).padding(.bottom, 6)
            } else if let p = model.preview {
                Text(p).font(Mono.label(13)).foregroundStyle(.gray).padding(.bottom, 6)
            }

            commandBar
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 16)
        .background(Color.black.ignoresSafeArea())
        .sheet(isPresented: $showSettings) { SettingsView() }
        .fullScreenCover(item: $router.pauseTarget) { app in
            PauseView(app: app) { router.pauseTarget = nil }
        }
        .onAppear {
            model.reload()
            consumePendingCommand()
            focusSoon()
        }
        .onChange(of: phase) { _, newPhase in
            if newPhase == .active { model.reload(); focusSoon() }
        }
        .onChange(of: router.focusToken) { _, _ in focusSoon() }
        .onChange(of: router.pendingCommand) { _, _ in consumePendingCommand() }
        .onChange(of: showSettings) { _, open in if !open { focusSoon() } }
    }

    // MARK: Partes

    private var header: some View {
        HStack {
            Text("MINIMAL").font(Mono.label()).tracking(2).foregroundStyle(.gray)
            Spacer()
            Button("config") { showSettings = true }
                .font(Mono.label(12))
                .foregroundStyle(.gray)
        }
    }

    @ViewBuilder
    private var content: some View {
        if !model.contactChoices.isEmpty {
            section("¿CUÁL?") {
                ForEach(model.contactChoices) { c in
                    Button { model.choose(c) } label: {
                        Text("\(c.name)  \(c.phone)").font(Mono.label(18)).foregroundStyle(.white)
                    }
                }
            }
        } else {
            switch model.command {
            case .empty:
                hub
            case .filter:
                appRows(model.filteredApps, highlightFirst: true)
            case .note(let t) where t.isEmpty:
                notesList(model.notes)
            default:
                EmptyView()
            }
        }
    }

    private var hub: some View {
        VStack(alignment: .leading, spacing: 28) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)).uppercased())
                .font(Mono.label(13)).tracking(2).foregroundStyle(.white)

            if !model.agendaConnected {
                Button {
                    Task { await model.connectAgenda() }
                } label: {
                    Text("› conectar calendario y recordatorios").font(Mono.label(14)).foregroundStyle(.gray)
                }
            }

            if !model.events.isEmpty {
                section("HOY") {
                    ForEach(model.events) { e in
                        Text("\(e.allDay ? "todo el día" : e.start.formatted(date: .omitted, time: .shortened))  \(e.title)")
                            .font(Mono.label(15)).foregroundStyle(.white)
                    }
                }
            }

            if !model.reminders.isEmpty {
                section("PENDIENTE") {
                    ForEach(model.reminders) { r in
                        Button { model.complete(r) } label: {
                            Text("○ \(r.title)").font(Mono.label(15)).foregroundStyle(.white)
                                .multilineTextAlignment(.leading)
                        }
                    }
                }
            }

            if !model.notes.isEmpty {
                notesList(Array(model.notes.prefix(3)))
            }

            if !favorites.isEmpty {
                section("APPS") { appRows(favorites, highlightFirst: false) }
            }
        }
    }

    private func notesList(_ notes: [QuickNote]) -> some View {
        section("NOTAS") {
            if notes.isEmpty {
                Text("sin notas · escribe ! y tu idea").font(Mono.label(15)).foregroundStyle(.gray)
            }
            ForEach(notes) { n in
                Text("! \(n.text)")
                    .font(Mono.label(15)).foregroundStyle(.white)
                    .contextMenu {
                        Button("Copiar") { UIPasteboard.general.string = n.text }
                        Button("Borrar", role: .destructive) { model.deleteNote(n) }
                    }
            }
        }
    }

    private func appRows(_ apps: [CatalogApp], highlightFirst: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(apps.enumerated()), id: \.element.id) { index, app in
                Button { model.open(app) } label: {
                    Text(app.name.lowercased())
                        .font(.system(size: 26, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(!highlightFirst || index == 0 ? 1 : 0.5))
                }
            }
        }
    }

    private func section<C: View>(_ title: String, @ViewBuilder _ body: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(Mono.label()).tracking(2).foregroundStyle(.gray)
            body()
        }
    }

    private var commandBar: some View {
        HStack(spacing: 10) {
            Text(">").font(Mono.label(18)).foregroundStyle(.gray)
            TextField("", text: $model.query, prompt: Text("escribe para actuar").foregroundColor(Color.gray.opacity(0.6)))
                .font(Mono.label(18))
                .foregroundStyle(.white)
                .tint(.white)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.go)
                .focused($focused)
                .onSubmit {
                    Task {
                        await model.submit()
                        focusSoon()
                    }
                }
        }
        .padding(.vertical, 10)
    }

    // MARK: Ayudas

    private func focusSoon() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { focused = true }
    }

    private func consumePendingCommand() {
        guard let cmd = router.pendingCommand else { return }
        router.pendingCommand = nil
        model.query = cmd
        Task { await model.submit() }
    }
}
