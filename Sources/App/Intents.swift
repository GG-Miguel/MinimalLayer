import AppIntents

// MARK: - Barra de comandos (Botón de Acción, toque trasero, Siri)

struct OpenHubIntent: AppIntent {
    static var title: LocalizedStringResource = "Barra de comandos"
    static var description = IntentDescription("Abre MinimalLayer con el teclado listo.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Router.shared.focusToken = UUID()
        return .result()
    }
}

struct RunCommandIntent: AppIntent {
    static var title: LocalizedStringResource = "Ejecutar comando"
    static var description = IntentDescription("Ejecuta un comando de la barra, p. ej. «wa Ana: llego tarde».")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Comando")
    var command: String

    @MainActor
    func perform() async throws -> some IntentResult {
        Router.shared.pendingCommand = command
        return .result()
    }
}

// MARK: - Acciones sin abrir la app

struct NewTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Nueva tarea"
    static var description = IntentDescription("Guarda una tarea en Recordatorios.")

    @Parameter(title: "Tarea", requestValueDialog: "¿Qué tarea?")
    var text: String

    func perform() async throws -> some IntentResult & ProvidesDialog {
        try await AgendaService.shared.addReminder(text)
        return .result(dialog: "Tarea guardada.")
    }
}

struct QuickNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Nota rápida"
    static var description = IntentDescription("Guarda una nota local en MinimalLayer.")

    @Parameter(title: "Nota", requestValueDialog: "¿Qué quieres anotar?")
    var text: String

    func perform() async throws -> some IntentResult & ProvidesDialog {
        try NotesStore.add(text)
        return .result(dialog: "Nota guardada.")
    }
}

// MARK: - Pausa consciente (para automatizaciones de Atajos)

struct NeedsPauseIntent: AppIntent {
    static var title: LocalizedStringResource = "¿Toca pausa consciente?"
    static var description = IntentDescription("Verdadero si la app no está desbloqueada ahora mismo.")

    @Parameter(title: "App")
    var app: LaunchAppEntity

    func perform() async throws -> some IntentResult & ReturnsValue<Bool> {
        .result(value: !PauseStore.isUnlocked(app.id))
    }
}

struct PauseIntent: AppIntent {
    static var title: LocalizedStringResource = "Pausa consciente"
    static var description = IntentDescription("Muestra la cuenta atrás antes de abrir la app.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "App")
    var app: LaunchAppEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        if let target = AppCatalog.app(id: app.id) { Router.shared.pauseTarget = target }
        return .result()
    }
}

// MARK: - Atajos de app (Siri y Spotlight sin configurar nada)

struct MinimalShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: OpenHubIntent(),
                    phrases: ["Abrir \(.applicationName)", "Comando en \(.applicationName)"],
                    shortTitle: "Barra de comandos",
                    systemImageName: "terminal")
        AppShortcut(intent: NewTaskIntent(),
                    phrases: ["Nueva tarea en \(.applicationName)"],
                    shortTitle: "Nueva tarea",
                    systemImageName: "checklist")
        AppShortcut(intent: QuickNoteIntent(),
                    phrases: ["Nota rápida en \(.applicationName)"],
                    shortTitle: "Nota rápida",
                    systemImageName: "note.text")
    }
}
