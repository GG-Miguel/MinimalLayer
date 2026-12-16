import AppIntents

/// Representa una app del catálogo para Atajos, Siri y la configuración del widget.
struct LaunchAppEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "App"
    static var defaultQuery = LaunchAppQuery()

    let id: String
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }

    init(_ app: CatalogApp) {
        id = app.id
        name = app.name
    }
}

struct LaunchAppQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [LaunchAppEntity] {
        identifiers.compactMap { AppCatalog.app(id: $0) }.map(LaunchAppEntity.init)
    }

    func suggestedEntities() async throws -> [LaunchAppEntity] {
        AppCatalog.all.map(LaunchAppEntity.init)
    }
}
