import SwiftUI

enum ContactAction {
    case whatsapp(String)
    case sms(String)
    case call
}

@MainActor
final class HubModel: ObservableObject {
    @Published var query = "" {
        didSet {
            if oldValue != query {
                status = nil
                contactChoices = []
            }
        }
    }
    @Published var status: String?
    @Published var contactChoices: [ContactMatch] = []
    @Published var events: [EventItem] = []
    @Published var reminders: [ReminderItem] = []
    @Published var notes: [QuickNote] = []
    @Published var agendaConnected = false

    private var pendingAction: ContactAction?

    var command: Command { CommandParser.parse(query) }

    var filteredApps: [CatalogApp] {
        guard case .filter(let q) = command else { return [] }
        return AppCatalog.all.filter { $0.matches(q) }
    }

    /// Línea gris sobre la barra que dice qué hará ⏎.
    var preview: String? {
        switch command {
        case .empty: return nil
        case .filter: return filteredApps.first.map { "⏎ abrir \($0.name)" } ?? "sin coincidencias · ? para buscar en la web"
        case .task(let t): return t.isEmpty ? "- texto → nueva tarea" : "⏎ nueva tarea en Recordatorios"
        case .note(let t): return t.isEmpty ? "tus notas · ! texto → nueva nota" : "⏎ guardar nota"
        case .whatsapp(let n, let m): return "⏎ WhatsApp a «\(n)»" + (m.isEmpty ? "" : " · con mensaje")
        case .message(let n, let m): return "⏎ mensaje a «\(n)»" + (m.isEmpty ? "" : " · con texto")
        case .call(let n): return "⏎ llamar a «\(n)»"
        case .web: return "⏎ buscar en la web"
        }
    }

    // MARK: Datos del hub

    func reload() {
        notes = NotesStore.load()
        let agenda = AgendaService.shared
        agendaConnected = agenda.remindersAccess && agenda.eventsAccess
        Task {
            let ev = await agenda.todayEvents()
            let rem = await agenda.pendingReminders(limit: 6)
            events = ev
            reminders = rem
        }
    }

    func connectAgenda() async {
        _ = await AgendaService.shared.requestEvents()
        _ = await AgendaService.shared.requestReminders()
        reload()
    }

    func complete(_ r: ReminderItem) {
        do { try AgendaService.shared.complete(r.id) } catch { status = error.localizedDescription }
        reload()
    }

    func deleteNote(_ n: QuickNote) {
        NotesStore.delete(n.id)
        reload()
    }

    // MARK: Acciones

    func open(_ app: CatalogApp) {
        if PauseStore.needsPause(app.id) {
            Router.shared.pauseTarget = app
            return
        }
        Task {
            let ok = await Launcher.open(app)
            if ok { query = "" } else { status = "No puedo abrir \(app.name) (¿está instalada?)" }
        }
    }

    func submit() async {
        switch command {
        case .empty:
            return
        case .filter:
            if let first = filteredApps.first { open(first) }
        case .task(let t):
            guard !t.isEmpty else { return }
            do {
                try await AgendaService.shared.addReminder(t)
                done("✓ tarea guardada")
            } catch { status = error.localizedDescription }
        case .note(let t):
            guard !t.isEmpty else { return }
            do {
                try NotesStore.add(t)
                done("✓ nota guardada")
            } catch { status = error.localizedDescription }
        case .web(let q):
            guard !q.isEmpty, let url = Links.web(q) else { return }
            await Launcher.open(url)
            query = ""
        case .whatsapp(let n, let m):
            await resolve(n, .whatsapp(m))
        case .message(let n, let m):
            await resolve(n, .sms(m))
        case .call(let n):
            await resolve(n, .call)
        }
    }

    func choose(_ contact: ContactMatch) {
        if let action = pendingAction { perform(action, contact) }
        pendingAction = nil
        contactChoices = []
    }

    private func done(_ message: String) {
        query = ""
        status = message
        reload()
    }

    private func resolve(_ name: String, _ action: ContactAction) async {
        guard !name.isEmpty else { return }
        do {
            let matches = try await ContactsService.shared.search(name)
            switch matches.count {
            case 0: status = "No encuentro «\(name)» en contactos"
            case 1: perform(action, matches[0])
            default:
                pendingAction = action
                contactChoices = matches
            }
        } catch {
            status = error.localizedDescription
        }
    }

    private func perform(_ action: ContactAction, _ c: ContactMatch) {
        let intl = Phone.international(c.phone, defaultCountryCode: Prefs.str(Prefs.ccKey, Prefs.ccDefault))
        let url: URL?
        var fallback: URL? = nil
        switch action {
        case .whatsapp(let m):
            url = Links.whatsappApp(intl, m)
            fallback = Links.whatsappWeb(intl, m)
        case .sms(let m):
            url = Links.sms(intl, m)
        case .call:
            url = Links.call(intl)
        }
        guard let url else { return }
        Task {
            if await Launcher.open(url, fallback: fallback) { query = "" }
        }
    }
}
