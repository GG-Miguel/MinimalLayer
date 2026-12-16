import Foundation
import EventKit
import Contacts

// MARK: - Preferencias

enum Prefs {
    static let guardedKey = "pause.guarded"
    static let guardedDefault = "instagram,tiktok,youtube,x,facebook,reddit"
    static let secondsKey = "pause.seconds"
    static let secondsDefault = 10
    static let unlockKey = "pause.unlock"
    static let unlockDefault = 5
    static let ccKey = "phone.cc"
    static let ccDefault = "34"
    static let favKey = "hub.favorites"
    static let favDefault = "phone,messages,whatsapp,calendar,maps,music"

    static func set(_ csv: String) -> Set<String> {
        Set(csv.split(separator: ",").map(String.init))
    }
    static func csv(_ set: Set<String>) -> String { set.sorted().joined(separator: ",") }

    static func str(_ key: String, _ def: String) -> String { UserDefaults.standard.string(forKey: key) ?? def }
    static func int(_ key: String, _ def: Int) -> Int { UserDefaults.standard.object(forKey: key) as? Int ?? def }
}

// MARK: - Pausa consciente

enum PauseStore {
    static var guarded: Set<String> { Prefs.set(Prefs.str(Prefs.guardedKey, Prefs.guardedDefault)) }
    static var seconds: Int { Prefs.int(Prefs.secondsKey, Prefs.secondsDefault) }
    static var unlockMinutes: Int { Prefs.int(Prefs.unlockKey, Prefs.unlockDefault) }

    private static func key(_ id: String) -> String { "pause.until.\(id)" }

    static func isUnlocked(_ id: String) -> Bool {
        UserDefaults.standard.double(forKey: key(id)) > Date().timeIntervalSince1970
    }

    static func unlock(_ id: String) {
        let until = Date().addingTimeInterval(Double(unlockMinutes) * 60).timeIntervalSince1970
        UserDefaults.standard.set(until, forKey: key(id))
    }

    /// Para el lanzador y el widget: solo apps marcadas como protegidas.
    static func needsPause(_ id: String) -> Bool { guarded.contains(id) && !isUnlocked(id) }
}

// MARK: - Notas rápidas (locales, JSON en Documentos)

struct QuickNote: Codable, Identifiable, Hashable {
    var id = UUID()
    var text: String
    var date: Date
}

enum NotesStore {
    private static var url: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("notas.json")
    }

    static func load() -> [QuickNote] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([QuickNote].self, from: data)) ?? []
    }

    static func add(_ text: String) throws {
        var notes = load()
        notes.insert(QuickNote(text: text, date: Date()), at: 0)
        try save(notes)
    }

    static func delete(_ id: UUID) {
        try? save(load().filter { $0.id != id })
    }

    private static func save(_ notes: [QuickNote]) throws {
        try JSONEncoder().encode(notes).write(to: url, options: .atomic)
    }
}

// MARK: - Errores

enum ServiceError: LocalizedError {
    case denied(String)
    case noList

    var errorDescription: String? {
        switch self {
        case .denied(let what): return "Sin permiso para \(what). Actívalo en Ajustes > MinimalLayer."
        case .noList: return "No hay una lista de Recordatorios por defecto."
        }
    }
}

// MARK: - Calendario y Recordatorios (EventKit)

struct EventItem: Identifiable, Hashable {
    let id: String
    let title: String
    let start: Date
    let allDay: Bool
}

struct ReminderItem: Identifiable, Hashable {
    let id: String
    let title: String
    let due: Date?
}

final class AgendaService {
    static let shared = AgendaService()
    private let store = EKEventStore()

    var remindersAccess: Bool { EKEventStore.authorizationStatus(for: .reminder) == .fullAccess }
    var eventsAccess: Bool { EKEventStore.authorizationStatus(for: .event) == .fullAccess }

    func requestReminders() async -> Bool { (try? await store.requestFullAccessToReminders()) ?? false }
    func requestEvents() async -> Bool { (try? await store.requestFullAccessToEvents()) ?? false }

    func addReminder(_ title: String) async throws {
        guard await requestReminders() else { throw ServiceError.denied("Recordatorios") }
        guard let list = store.defaultCalendarForNewReminders() else { throw ServiceError.noList }
        let r = EKReminder(eventStore: store)
        r.title = title
        r.calendar = list
        try store.save(r, commit: true)
    }

    func complete(_ id: String) throws {
        guard let r = store.calendarItem(withIdentifier: id) as? EKReminder else { return }
        r.isCompleted = true
        try store.save(r, commit: true)
    }

    /// Pendientes sin fecha, vencidos o de hoy.
    func pendingReminders(limit: Int) async -> [ReminderItem] {
        guard remindersAccess else { return [] }
        let predicate = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
        let items: [ReminderItem] = await withCheckedContinuation { cont in
            _ = store.fetchReminders(matching: predicate) { reminders in
                let mapped = (reminders ?? []).map { r in
                    ReminderItem(id: r.calendarItemIdentifier,
                                 title: r.title ?? "",
                                 due: r.dueDateComponents.flatMap { Calendar.current.date(from: $0) })
                }
                cont.resume(returning: mapped)
            }
        }
        let endOfToday = Calendar.current.startOfDay(for: Date()).addingTimeInterval(86_400)
        let filtered = items
            .filter { item in item.due.map { $0 < endOfToday } ?? true }
            .sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
        return Array(filtered.prefix(limit))
    }

    func todayEvents() async -> [EventItem] {
        guard eventsAccess else { return [] }
        let start = Calendar.current.startOfDay(for: Date())
        let end = start.addingTimeInterval(86_400)
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        let now = Date()
        return store.events(matching: predicate)
            .filter { $0.isAllDay || $0.endDate > now }
            .sorted { $0.startDate < $1.startDate }
            .map { e in
                EventItem(id: "\(e.eventIdentifier ?? UUID().uuidString)-\(e.startDate.timeIntervalSince1970)",
                          title: e.title ?? "",
                          start: e.startDate,
                          allDay: e.isAllDay)
            }
    }
}

// MARK: - Contactos

struct ContactMatch: Identifiable, Hashable {
    let id: String
    let name: String
    let phone: String
}

final class ContactsService {
    static let shared = ContactsService()
    private let store = CNContactStore()

    func search(_ name: String) async throws -> [ContactMatch] {
        guard try await store.requestAccess(for: .contacts) else { throw ServiceError.denied("Contactos") }
        let keys = [CNContactGivenNameKey, CNContactFamilyNameKey, CNContactPhoneNumbersKey] as [CNKeyDescriptor]
        let contacts = try store.unifiedContacts(matching: CNContact.predicateForContacts(matchingName: name),
                                                 keysToFetch: keys)
        return contacts.flatMap { c in
            c.phoneNumbers.map { p in
                ContactMatch(id: c.identifier + p.identifier,
                             name: "\(c.givenName) \(c.familyName)".trimmingCharacters(in: .whitespaces),
                             phone: p.value.stringValue)
            }
        }
    }
}
