import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }

    /// Color que cambia con la apariencia: el primero es el claro (crema, la cara de la marca), el segundo el oscuro.
    static func dinamico(_ claro: UInt32, _ oscuro: UInt32, ac: CGFloat = 1, ao: CGFloat = 1) -> UIColor {
        UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: oscuro, alpha: ao) : UIColor(hex: claro, alpha: ac) }
    }
}

/// Tokens de pantallas/app.css (colorway crema) y marca/tokens.css. El oscuro sale de la paleta «noche»
/// del diseño (chocolate hondo, texto crema, tomate más claro para que lea).
extension Color {
    private static func d(_ c: UInt32, _ o: UInt32, ac: CGFloat = 1, ao: CGFloat = 1) -> Color {
        Color(UIColor.dinamico(c, o, ac: ac, ao: ao))
    }

    // Superficies
    /// Crema (#FFF3E3): el fondo de todas las pantallas.
    static let fondo = d(0xFFF3E3, 0x24130A)
    /// Papel (#FFFBF5): tarjetas, hojas, campos.
    static let papel = d(0xFFFBF5, 0x321C10)
    static let crema2 = d(0xF8E6CF, 0x3E2416)
    static let crema3 = d(0xF1D9BB, 0x4A2E1E)
    static let linea = d(0xEBD8C1, 0x4A2E1E)
    static let linea2 = d(0xDCC3A5, 0x5C3A28)
    /// Fondo de las fotos de platos (.ft0).
    static let fondoPlato = d(0xFCEFE3, 0x2E1A0F)

    // Texto
    /// Chocolate (#3A1F12).
    static let texto = d(0x3A1F12, 0xFFF3E3)
    static let sec = d(0x6F4E3C, 0xC9AE97)
    static let ter = d(0x7A5845, 0xA88C76)

    /// Botón chocolate (.btn.c): chocolate con crema en claro, crema con chocolate en oscuro.
    static let tinta = d(0x3A1F12, 0xFFF3E3)
    static let sobreTinta = d(0xFFF3E3, 0x24130A)

    // Tomate
    static let tomate = Color(UIColor(hex: 0xE8341C))
    /// Los botones principales (#D72F18, texto blanco 4,9:1).
    static let tomateBoton = d(0xD72F18, 0xE23A22)
    /// Texto rojo sobre crema (#C42A14).
    static let tomateTexto = d(0xC42A14, 0xFF6A4D)
    static let tomateSuave = d(0xFCDCD3, 0x4A1D12)
    static let tomateTinta = d(0x9E2210, 0xFFB3A3)
    static let tomateSeleccion = d(0xFFF6F2, 0x3A1A10)

    // Mostaza (decorativo: líneas de velocidad, etiquetas, sellos)
    static let mostaza = Color(UIColor(hex: 0xF2B705))
    static let mostazaSuave = d(0xFCEBB4, 0x3D3010)
    static let mostazaTinta = d(0x5C4500, 0xF2C94C)
    static let estrella = Color(UIColor(hex: 0xE9A800))

    // Estados
    static let ok = d(0x1F7A4A, 0x7FD7A3)
    static let okSuave = d(0xD8EEDD, 0x16301F)
    static let okTinta = d(0x175C38, 0x9FE3BA)

    // Fijos de marca
    static let choco = Color(UIColor(hex: 0x3A1F12))
    static let crema = Color(UIColor(hex: 0xFFF3E3))
    static let cremaSobreChoco = Color(UIColor(hex: 0xE3CBB5))
    /// zas (la billetera de Grupo Vimo): azul noche y amarillo.
    static let zasNoche = Color(UIColor(hex: 0x14161F))
    static let zasAmarillo = Color(UIColor(hex: 0xFFC800))
    static let zasGris = Color(UIColor(hex: 0xC9CCD6))
    static let azulYo = Color(UIColor(hex: 0x2F7BF2))

    // Mapa de Mar del Plata (dibujo)
    static let mapaTierra = d(0xFBEEDC, 0x2E1A0F)
    static let mapaCalle = d(0xFFFFFF, 0x43291A)
    static let mapaAvenida = d(0xFFE7A8, 0x5A3825)
    static let mapaMar = d(0xCFE3E2, 0x1D2A2C)
    static let mapaPlaza = d(0xDDE7C6, 0x2C3320)
    static let mapaTexto = d(0x8A6A55, 0xB59A84)
    static let mapaCosta = d(0xF3DDBF, 0x5A3825)
    static let mapaHecho = d(0xC9AE97, 0x7A5440)
    static let mapaRuta = d(0xE8341C, 0xFF6A4D)

    /// La sombra cálida del sistema (rgba(58,31,18,…)).
    static let sombra = Color(UIColor(hex: 0x3A1F12))
}

extension View {
    /// --sombra: 0 1px 2px .06, 0 6px 18px -8px .18
    func sombra() -> some View {
        self.shadow(color: Color.sombra.opacity(0.06), radius: 1, y: 1)
            .shadow(color: Color.sombra.opacity(0.16), radius: 9, y: 6)
    }
    /// --sombra-alta: 0 2px 6px .08, 0 18px 40px -14px .32
    func sombraAlta() -> some View {
        self.shadow(color: Color.sombra.opacity(0.08), radius: 3, y: 2)
            .shadow(color: Color.sombra.opacity(0.26), radius: 18, y: 14)
    }
}
