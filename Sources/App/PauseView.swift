import SwiftUI

/// Pantalla de fricción intencional: cuenta atrás + pregunta antes de abrir una app protegida.
struct PauseView: View {
    let app: CatalogApp
    let onClose: () -> Void

    @State private var remaining = PauseStore.seconds
    @State private var failed = false
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            Text("PAUSA")
                .font(.system(size: 11, design: .monospaced)).tracking(2).foregroundStyle(.gray)

            Text("¿Realmente necesitas abrir \(app.name) ahora?")
                .font(.system(size: 28, design: .monospaced))
                .foregroundStyle(.white)

            Text(remaining > 0 ? "\(remaining)" : " ")
                .font(.system(size: 72, weight: .thin, design: .monospaced))
                .foregroundStyle(.white)
                .contentTransition(.numericText())

            Spacer()

            Button(action: onClose) {
                Text("no, volver")
                    .font(.system(size: 22, design: .monospaced))
                    .foregroundStyle(.white)
            }

            Button(action: openApp) {
                Text(remaining > 0
                     ? "abrir en \(remaining) s"
                     : "abrir \(app.name.lowercased()) · \(PauseStore.unlockMinutes) min")
                    .font(.system(size: 18, design: .monospaced))
                    .foregroundStyle(remaining > 0 ? Color.gray : Color.white)
            }
            .disabled(remaining > 0)

            if failed {
                Text("No he podido abrirla. Queda desbloqueada \(PauseStore.unlockMinutes) min: ábrela tú.")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(.gray)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.black.ignoresSafeArea())
        .onReceive(tick) { _ in
            if remaining > 0 { withAnimation { remaining -= 1 } }
        }
    }

    private func openApp() {
        PauseStore.unlock(app.id)
        Task {
            if await Launcher.open(app) { onClose() } else { failed = true }
        }
    }
}
