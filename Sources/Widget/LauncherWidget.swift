import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Configuración (mantén pulsado el widget > Editar widget)

struct LauncherConfigIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Apps del lanzador"
    static var description = IntentDescription("Elige las apps que aparecen en el widget.")

    @Parameter(title: "Apps")
    var apps: [LaunchAppEntity]?

    init() {}
}

// MARK: - Timeline

struct LauncherEntry: TimelineEntry {
    let date: Date
    let apps: [CatalogApp]
}

struct LauncherProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> LauncherEntry {
        LauncherEntry(date: .now, apps: AppCatalog.defaultWidgetApps)
    }

    func snapshot(for configuration: LauncherConfigIntent, in context: Context) async -> LauncherEntry {
        makeEntry(configuration)
    }

    func timeline(for configuration: LauncherConfigIntent, in context: Context) async -> Timeline<LauncherEntry> {
        // Solo cambia la fecha: refrescamos a medianoche.
        let midnight = Calendar.current.startOfDay(for: Date().addingTimeInterval(86_400))
        return Timeline(entries: [makeEntry(configuration)], policy: .after(midnight))
    }

    private func makeEntry(_ c: LauncherConfigIntent) -> LauncherEntry {
        let chosen = (c.apps ?? []).compactMap { AppCatalog.app(id: $0.id) }
        return LauncherEntry(date: .now, apps: chosen.isEmpty ? AppCatalog.defaultWidgetApps : chosen)
    }
}

// MARK: - Vista

struct LauncherWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LauncherEntry

    private var isLarge: Bool { family == .systemLarge }
    // 6 líneas caben en el widget grande del iPhone mini (≈ 329×345 pt)
    private var maxApps: Int { isLarge ? 6 : 3 }
    private let hubURL = URL(string: "minimallayer://hub")!

    var body: some View {
        VStack(alignment: .leading, spacing: isLarge ? 8 : 4) {
            Link(destination: hubURL) {
                Text(entry.date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)).uppercased())
                    .font(.system(size: 11, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(.gray)
            }
            .padding(.bottom, isLarge ? 6 : 2)

            ForEach(Array(entry.apps.prefix(maxApps))) { app in
                Link(destination: app.launchURL) {
                    Text(app.name.lowercased())
                        .font(.system(size: isLarge ? 22 : 17, design: .monospaced))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }

            Spacer(minLength: 0)

            Link(destination: hubURL) {
                Text("> _")
                    .font(.system(size: isLarge ? 18 : 14, design: .monospaced))
                    .foregroundStyle(.gray)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) { Color.black }
    }
}

// MARK: - Widget

struct LauncherWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "MinimalLauncher",
                               intent: LauncherConfigIntent.self,
                               provider: LauncherProvider()) { entry in
            LauncherWidgetView(entry: entry)
        }
        .configurationDisplayName("Minimal")
        .description("Lanzador de solo texto.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

@main
struct MinimalWidgets: WidgetBundle {
    var body: some Widget {
        LauncherWidget()
    }
}
