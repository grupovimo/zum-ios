import SwiftUI
import UIKit

extension View {
    /// Las capas que van arriba de todo: el aviso flotante. Va en la raíz y en cada flujo modal (las cubiertas tapan la raíz).
    func capas() -> some View { modifier(CapasZum()) }
}

struct CapasZum: ViewModifier {
    @Environment(Estado.self) private var estado
    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let a = estado.aviso {
                    AvisoFlotante(aviso: a)
                        .padding(.top, 6)
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .onTapGesture { withAnimation { estado.aviso = nil } }
                        .zIndex(100)
                }
            }
    }
}

struct AvisoFlotante: View {
    let aviso: Aviso
    var body: some View {
        HStack(spacing: 10) {
            Icono(aviso.tipo == .error ? "alerta" : aviso.tipo == .info ? "info" : "tilde", tamano: 18, trazo: 2.2)
                .foregroundStyle(aviso.tipo == .error ? Color.tomateTexto : aviso.tipo == .info ? Color.texto : Color.ok)
            Text(aviso.texto).font(.txt(14, 700)).foregroundStyle(Color.texto).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.papel))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.linea, lineWidth: 1))
        .sombraAlta()
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isStaticText)
    }
}

/// Copia al portapapeles con aviso y háptico.
@MainActor
func copiar(_ texto: String, aviso: String, estado: Estado) {
    UIPasteboard.general.string = texto
    estado.avisar(aviso)
}

/// La hoja de abajo de las pantallas con mapa (.hoja): papel, radio 28 arriba, manija.
struct HojaInferior<Contenido: View>: View {
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(Color.linea2).frame(width: 40, height: 5).padding(.top, 10).padding(.bottom, 14)
            contenido()
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(Color.papel)
                .shadow(color: Color.sombra.opacity(0.3), radius: 20, y: -8)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

/// Fila de opciones de igual ancho y alto. Su ancho ideal es el de la más ancha por la cantidad, así que dentro
/// de un ViewThatFits cede a una lista vertical antes de que alguna tenga que partir el texto.
struct FilaIgual: Layout {
    var espacio: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let n = CGFloat(subviews.count)
        let huecos = espacio * (n - 1)
        let ancho: CGFloat
        if let w = proposal.width, w.isFinite {
            ancho = (w - huecos) / n
        } else {
            ancho = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        }
        let alto = subviews.map { $0.sizeThatFits(ProposedViewSize(width: ancho, height: nil)).height }.max() ?? 0
        return CGSize(width: ancho * n + huecos, height: alto)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let n = CGFloat(subviews.count)
        let ancho = (bounds.width - espacio * (n - 1)) / n
        var x = bounds.minX
        for s in subviews {
            s.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: ancho, height: bounds.height))
            x += ancho + espacio
        }
    }
}

/// La hoja de abajo de las pantallas con mapa, arrastrable de verdad: compacta (lo fijo: estado, hora, avance)
/// o abierta (además, el resto). Se arrastra desde la parte fija, el tirador alterna al tocarlo y el fondo
/// llega hasta el borde inferior. Abierta nunca pasa de `altoMaximo`, así el mapa sigue a la vista arriba.
struct HojaArrastrable<Fija: View, Resto: View>: View {
    @Binding var abierta: Bool
    let altoMaximo: CGFloat
    @ViewBuilder var fija: () -> Fija
    @ViewBuilder var resto: () -> Resto

    @State private var altoFija: CGFloat = 140
    @State private var altoResto: CGFloat = 260
    @GestureState(resetTransaction: Transaction(animation: .spring(response: 0.4, dampingFraction: 0.86)))
    private var arrastre: CGFloat = 0

    private static var resorte: Animation { .spring(response: 0.42, dampingFraction: 0.86) }

    var body: some View {
        let compacta = altoFija
        let completa = max(compacta, min(altoMaximo, altoFija + altoResto))
        let base = abierta ? completa : compacta
        // Un poco de goma más allá de los topes.
        let alto = min(completa + 24, max(compacta - 24, base - arrastre))
        VStack(spacing: 0) {
            cabeza
            ScrollView {
                resto()
                    .padding(.horizontal, 20).padding(.bottom, 8)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { altoResto = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDisabled(!abierta)
            .accessibilityHidden(!abierta)
        }
        .frame(height: alto, alignment: .top)
        .frame(maxWidth: .infinity)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(Color.papel)
                .shadow(color: Color.sombra.opacity(0.3), radius: 20, y: -8)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var cabeza: some View {
        VStack(spacing: 0) {
            Button { alternar() } label: {
                Capsule().fill(Color.linea2).frame(width: 40, height: 5)
                    .frame(maxWidth: .infinity, minHeight: 29).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(abierta ? "Achicar el detalle" : "Ver el detalle")
            fija().padding(.horizontal, 20).padding(.bottom, 10)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 6)
                .updating($arrastre) { v, s, _ in s = v.translation.height }
                .onEnded { v in
                    let fin = v.predictedEndTranslation.height
                    if fin < -50, !abierta { Haptico.seleccion(); withAnimation(Self.resorte) { abierta = true } }
                    else if fin > 50, abierta { Haptico.seleccion(); withAnimation(Self.resorte) { abierta = false } }
                }
        )
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { altoFija = $0 }
    }

    private func alternar() {
        Haptico.seleccion()
        withAnimation(Self.resorte) { abierta.toggle() }
    }
}
