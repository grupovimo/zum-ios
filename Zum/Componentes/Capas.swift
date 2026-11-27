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
