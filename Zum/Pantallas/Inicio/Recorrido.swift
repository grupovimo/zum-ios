import SwiftUI

/// Presenta el recorrido la primera vez, en la raíz de la app: arriba de las pestañas y de la barra,
/// con el velo tapando todo (antes vivía dentro de Inicio y la barra le tapaba el botón).
struct CapaRecorrido: View {
    @AppStorage("tourVisto") private var tourVisto = false
    @State private var visible = false

    var body: some View {
        ZStack {
            if visible {
                TourVista { withAnimation(.easeOut(duration: 0.25)) { visible = false } }
                    .transition(.opacity)
                    .onAppear { Medidas.recorridoEnLaRaiz = true }
            }
        }
        .task {
            guard (!tourVisto && Arranque.pantalla == nil) || Arranque.pantalla == "tour" else { return }
            tourVisto = true
            try? await Task.sleep(for: .milliseconds(600))
            withAnimation(.easeOut(duration: 0.3)) { visible = true }
        }
    }
}

/// El recorrido corto la primera vez (tres ideas, poco texto).
struct TourVista: View {
    let alTerminar: () -> Void
    @State private var paso = 0
    static let pasos: [(String, String, String)] = [
        ("Lo de tu barrio, al precio del mostrador.", "Sin cargos escondidos: sólo el envío y la propina, que va entera.", "zum-cat-pizza"),
        ("Seguilo en vivo.", "Mirá la moto en el mapa y hablá con quien te lo trae.", "zum-foto-moto-noche"),
        ("Pidan juntos.", "Mandá un link: cada uno elige lo suyo y paga su parte.", "zum-foto-amigos"),
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.choco.opacity(0.45).ignoresSafeArea().onTapGesture(perform: alTerminar)
                .accessibilityHidden(true)
            // Si a letra grande no entra, la tarjeta se desplaza adentro: el botón nunca queda afuera.
            ViewThatFits(in: .vertical) {
                TarjetaRecorrido(paso: $paso, alTerminar: alTerminar)
                ScrollView { TarjetaRecorrido(paso: $paso, alTerminar: alTerminar) }
                    .scrollBounceBehavior(.basedOnSize)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)
            .padding(.bottom, 12)
        }
    }
}

/// La tarjeta del recorrido: foto, título, bajada y los botones.
private struct TarjetaRecorrido: View {
    @Binding var paso: Int
    let alTerminar: () -> Void
    @Environment(\.dynamicTypeSize) private var dts

    private var actual: (String, String, String) { TourVista.pasos[paso] }
    private var ultimo: Bool { paso == TourVista.pasos.count - 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Foto(nombre: actual.2).frame(height: dts >= .xLarge ? 130 : 170)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .id(paso).transition(.opacity)
                .accessibilityHidden(true)
            Titulo(actual.0, tamano: 24).padding(.top, 16).id("t\(paso)")
            Text(actual.1).parrafo().padding(.top, 6)
            botones.padding(.top, 18)
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color.papel))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private var botones: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                Puntos(total: TourVista.pasos.count, actual: paso)
                Spacer(minLength: 8)
                saltar
                siguiente
            }
            VStack(alignment: .leading, spacing: 12) {
                Puntos(total: TourVista.pasos.count, actual: paso)
                HStack(spacing: 8) { saltar; Spacer(minLength: 8); siguiente }
            }
            VStack(spacing: 8) {
                Puntos(total: TourVista.pasos.count, actual: paso)
                siguiente.frame(maxWidth: .infinity)
                saltar
            }
        }
    }

    private var saltar: some View {
        Button("Saltar", action: alTerminar)
            .font(.txt(15, 800)).foregroundStyle(Color.sec).lineLimit(1).fixedSize()
            .frame(minHeight: 44)
    }

    private var siguiente: some View {
        Button(ultimo ? "Empezar" : "Siguiente") {
            Haptico.tocar()
            if ultimo { alTerminar() } else { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { paso += 1 } }
        }
        .buttonStyle(.zum(.principal, chico: true))
        .lineLimit(1).fixedSize(horizontal: true, vertical: false)
    }
}
