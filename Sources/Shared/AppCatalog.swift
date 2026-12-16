import Foundation

/// Una app que se puede abrir por URL scheme. Compartido entre app y widget.
struct CatalogApp: Identifiable, Hashable {
    let id: String
    let name: String
    let scheme: String
    var aliases: [String] = []

    var url: URL? { URL(string: scheme) }

    /// URL que abre MinimalLayer y este a su vez lanza la app destino.
    var launchURL: URL { URL(string: "minimallayer://launch?target=\(id)")! }

    func matches(_ query: String) -> Bool {
        let opts: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        if name.range(of: query, options: opts) != nil { return true }
        return aliases.contains { $0.range(of: query, options: opts) != nil }
    }
}

enum AppCatalog {
    /// Solo apps con URL scheme conocido: iOS no permite abrir apps arbitrarias.
    static let all: [CatalogApp] = [
        CatalogApp(id: "phone",     name: "Teléfono",      scheme: "mobilephone://",      aliases: ["llamar", "phone"]),
        CatalogApp(id: "messages",  name: "Mensajes",      scheme: "sms://",              aliases: ["sms", "imessage"]),
        CatalogApp(id: "whatsapp",  name: "WhatsApp",      scheme: "whatsapp://",         aliases: ["wa"]),
        CatalogApp(id: "telegram",  name: "Telegram",      scheme: "tg://"),
        CatalogApp(id: "mail",      name: "Correo",        scheme: "message://",          aliases: ["mail", "email"]),
        CatalogApp(id: "gmail",     name: "Gmail",         scheme: "googlegmail://"),
        CatalogApp(id: "calendar",  name: "Calendario",    scheme: "calshow://",          aliases: ["agenda"]),
        CatalogApp(id: "reminders", name: "Recordatorios", scheme: "x-apple-reminderkit://", aliases: ["tareas"]),
        CatalogApp(id: "notes",     name: "Notas",         scheme: "mobilenotes://"),
        CatalogApp(id: "maps",      name: "Mapas",         scheme: "maps://"),
        CatalogApp(id: "gmaps",     name: "Google Maps",   scheme: "comgooglemaps://"),
        CatalogApp(id: "photos",    name: "Fotos",         scheme: "photos-redirect://"),
        CatalogApp(id: "music",     name: "Música",        scheme: "music://"),
        CatalogApp(id: "spotify",   name: "Spotify",       scheme: "spotify://"),
        CatalogApp(id: "podcasts",  name: "Podcasts",      scheme: "podcasts://"),
        CatalogApp(id: "files",     name: "Archivos",      scheme: "shareddocuments://"),
        CatalogApp(id: "shortcuts", name: "Atajos",        scheme: "shortcuts://"),
        CatalogApp(id: "appstore",  name: "App Store",     scheme: "itms-apps://"),
        CatalogApp(id: "youtube",   name: "YouTube",       scheme: "youtube://"),
        CatalogApp(id: "instagram", name: "Instagram",     scheme: "instagram://"),
        CatalogApp(id: "tiktok",    name: "TikTok",        scheme: "snssdk1233://"),
        CatalogApp(id: "x",         name: "X",             scheme: "twitter://",          aliases: ["twitter"]),
        CatalogApp(id: "facebook",  name: "Facebook",      scheme: "fb://"),
        CatalogApp(id: "reddit",    name: "Reddit",        scheme: "reddit://"),
        CatalogApp(id: "settings",  name: "Ajustes",       scheme: "App-prefs:",          aliases: ["settings"])
    ]

    static let defaultWidgetIDs = ["phone", "messages", "whatsapp", "calendar", "maps", "music", "notes"]

    static var defaultWidgetApps: [CatalogApp] { defaultWidgetIDs.compactMap(app(id:)) }

    static func app(id: String) -> CatalogApp? { all.first { $0.id == id } }
}
