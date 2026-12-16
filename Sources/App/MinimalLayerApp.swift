import SwiftUI

@main
struct MinimalLayerApp: App {
    @StateObject private var router = Router.shared

    var body: some Scene {
        WindowGroup {
            HubView()
                .environmentObject(router)
                .preferredColorScheme(.dark)
                .onOpenURL { router.handle(url: $0) }
        }
    }
}

/// Estado global de navegación: URLs entrantes, pausa consciente y comandos desde Siri/Atajos.
@MainActor
final class Router: ObservableObject {
    static let shared = Router()

    @Published var pauseTarget: CatalogApp?
    @Published var pendingCommand: String?
    @Published var focusToken = UUID()

    /// minimallayer://launch?target=whatsapp · minimallayer://pause?target=instagram
    /// minimallayer://cmd?q=-%20comprar%20pan · minimallayer://hub
    func handle(url: URL) {
        guard url.scheme == "minimallayer" else { return }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let target = items.first { $0.name == "target" }?.value

        switch url.host {
        case "launch":
            guard let id = target, let app = AppCatalog.app(id: id) else { return }
            if PauseStore.needsPause(id) {
                pauseTarget = app
            } else {
                Task {
                    try? await Task.sleep(nanoseconds: 150_000_000) // deja que la escena se active
                    await Launcher.open(app)
                }
            }
        case "pause":
            if let id = target, let app = AppCatalog.app(id: id) { pauseTarget = app }
        case "cmd":
            pendingCommand = items.first { $0.name == "q" }?.value
        default:
            focusToken = UUID()
        }
    }
}

@MainActor
enum Launcher {
    @discardableResult
    static func open(_ url: URL, fallback: URL? = nil) async -> Bool {
        if await UIApplication.shared.open(url, options: [:]) { return true }
        if let fallback { return await UIApplication.shared.open(fallback, options: [:]) }
        return false
    }

    @discardableResult
    static func open(_ app: CatalogApp) async -> Bool {
        guard let url = app.url else { return false }
        let fallback = app.id == "settings" ? URL(string: UIApplication.openSettingsURLString) : nil
        return await open(url, fallback: fallback)
    }
}
