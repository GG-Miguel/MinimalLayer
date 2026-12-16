import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Prefs.secondsKey) private var seconds = Prefs.secondsDefault
    @AppStorage(Prefs.unlockKey) private var unlock = Prefs.unlockDefault
    @AppStorage(Prefs.guardedKey) private var guarded = Prefs.guardedDefault
    @AppStorage(Prefs.favKey) private var favorites = Prefs.favDefault
    @AppStorage(Prefs.ccKey) private var countryCode = Prefs.ccDefault

    var body: some View {
        NavigationStack {
            Form {
                Section("Pausa consciente") {
                    Stepper("Espera: \(seconds) s", value: $seconds, in: 3...60)
                    Stepper("Desbloqueo: \(unlock) min", value: $unlock, in: 1...60)
                    NavigationLink("Apps protegidas (\(Prefs.set(guarded).count))") {
                        AppPickerView(title: "Apps protegidas", csv: $guarded)
                    }
                    NavigationLink("Pausa también fuera del lanzador") {
                        GuideView(title: "Automatización", text: Guides.pause)
                    }
                }

                Section("Inicio") {
                    NavigationLink("Apps favoritas del hub") {
                        AppPickerView(title: "Favoritas", csv: $favorites)
                    }
                    HStack {
                        Text("Prefijo de país")
                        Spacer()
                        TextField("34", text: $countryCode)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }
                }

                Section("Sistema") {
                    NavigationLink("Escala de grises") {
                        GuideView(title: "Escala de grises", text: Guides.grayscale, showsSettingsButton: true)
                    }
                    NavigationLink("Botón de Acción y toque trasero") {
                        GuideView(title: "Acceso rápido", text: Guides.quickAccess)
                    }
                    NavigationLink("Widget") {
                        GuideView(title: "Widget", text: Guides.widget)
                    }
                }

                Section("Comandos") {
                    Text(Guides.commands).font(.system(.footnote, design: .monospaced))
                }
            }
            .navigationTitle("Config")
            .toolbar { Button("Listo") { dismiss() } }
        }
        .preferredColorScheme(.dark)
    }
}

struct AppPickerView: View {
    let title: String
    @Binding var csv: String

    var body: some View {
        List(AppCatalog.all) { app in
            Toggle(app.name, isOn: Binding(
                get: { Prefs.set(csv).contains(app.id) },
                set: { on in
                    var s = Prefs.set(csv)
                    if on { s.insert(app.id) } else { s.remove(app.id) }
                    csv = Prefs.csv(s)
                }))
        }
        .navigationTitle(title)
    }
}

struct GuideView: View {
    let title: String
    let text: String
    var showsSettingsButton = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(text).font(.system(.callout, design: .monospaced))
                if showsSettingsButton {
                    Button("Abrir Ajustes") {
                        if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .navigationTitle(title)
    }
}

enum Guides {
    static let commands = """
    texto          filtra apps · ⏎ abre
    - texto        nueva tarea
    ! texto        nota rápida (solo ! = lista)
    @Ana: hola     iMessage / SMS
    wa Ana: hola   WhatsApp
    tel Ana        llamar
    ? texto        buscar en la web
    """

    static let pause = """
    Desde el widget y desde esta app, las apps protegidas ya pasan por la pausa.

    Para que la pausa salte también al abrir Instagram desde cualquier sitio:

    1. Atajos > Automatización > + > App.
    2. Elige la app (p. ej. Instagram), marca «Se abre» y «Ejecutar inmediatamente».
    3. Nuevo atajo en blanco. Añade la acción «¿Toca pausa consciente?» (MinimalLayer) y elige la misma app.
    4. Añade «Si»: condición «es verdadero».
    5. Dentro del «Si», añade «Pausa consciente» (MinimalLayer) con la misma app.
    6. Repite para cada app.

    Tras la espera, la app queda desbloqueada los minutos que elijas y la automatización no vuelve a saltar.
    """

    static let grayscale = """
    iOS no deja a otras apps activar el gris por código, pero puedes dejarlo automático:

    Manual:
    Ajustes > Accesibilidad > Pantalla y tamaño del texto > Filtros de color > activar > Escala de grises.

    Triple clic:
    Ajustes > Accesibilidad > Atajo de accesibilidad > Filtros de color. Pulsa 3 veces el botón lateral.

    Con un modo de concentración:
    1. Crea un modo «Minimal» en Ajustes > Concentración.
    2. Atajos > Automatización > + > Modo de concentración > Minimal > «Al activarse» > Ejecutar inmediatamente.
    3. Acción «Filtros de color» > Activar.
    4. Otra automatización «Al desactivarse» con Filtros de color > Desactivar.
    """

    static let quickAccess = """
    Doble toque trasero (iPhone 8 y posteriores, incluido el 13 mini):
    1. En Atajos crea un atajo con la acción «Barra de comandos» (MinimalLayer).
    2. Ajustes > Accesibilidad > Tocar > Tocar atrás > Doble toque > elige ese atajo.

    Botón de Acción (solo iPhone 15 Pro y posteriores):
    Ajustes > Botón de Acción > Atajo > MinimalLayer > «Barra de comandos».

    Siri / Spotlight:
    «Nueva tarea en MinimalLayer», «Nota rápida en MinimalLayer».
    """

    static let widget = """
    1. Mantén pulsada la pantalla de inicio > Editar > Añadir widget > MinimalLayer.
    2. Elige el tamaño grande o mediano.
    3. Mantén pulsado el widget > Editar widget > elige tus apps.

    Para un inicio limpio: deja solo el widget en la primera página, mueve el resto de apps a la Biblioteca de apps y usa un fondo negro.
    """
}
