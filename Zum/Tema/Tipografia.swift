import SwiftUI
import UIKit

/// Dos familias de la marca, variables (UIAppFonts): Nunito para títulos, precios y la marca (800 a 1000);
/// Nunito Sans para leer (400 a 800). El peso se pide al eje «wght» de la fuente.
enum Familia {
    case titulo, texto
    var postscript: String { self == .titulo ? "Nunito-ExtraLight" : "NunitoSans-12ptExtraLight" }
}

enum Fuentes {
    private static let cache = NSCache<NSString, UIFont>()
    private static let wght = 0x7767_6874 // 'wght'

    static func ui(_ familia: Familia, _ tamano: CGFloat, _ peso: CGFloat) -> UIFont {
        let clave = "\(familia.postscript)-\(peso)-\(tamano)" as NSString
        if let f = cache.object(forKey: clave) { return f }
        guard let base = UIFont(name: familia.postscript, size: tamano) else {
            return .systemFont(ofSize: tamano, weight: peso >= 900 ? .black : peso >= 800 ? .heavy : peso >= 700 ? .bold : peso >= 600 ? .semibold : .regular)
        }
        let atributo = UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String)
        let d = base.fontDescriptor.addingAttributes([atributo: [wght: peso]])
        let f = UIFont(descriptor: d, size: tamano)
        cache.setObject(f, forKey: clave)
        return f
    }
}

extension Font {
    /// Nunito (títulos, precios): 900 por defecto.
    static func tit(_ tamano: CGFloat, _ peso: CGFloat = 900) -> Font {
        Font(Fuentes.ui(.titulo, tamano, peso))
    }
    /// Nunito Sans (texto de interfaz): acompaña al Dynamic Type con tope en la raíz.
    static func txt(_ tamano: CGFloat, _ peso: CGFloat = 400) -> Font {
        Font(UIFontMetrics(forTextStyle: .body).scaledFont(for: Fuentes.ui(.texto, tamano, peso), maximumPointSize: tamano * 1.3))
    }
    /// Nunito Sans de tamaño fijo (pestañas, etiquetas sobre fotos).
    static func txtFijo(_ tamano: CGFloat, _ peso: CGFloat = 700) -> Font {
        Font(Fuentes.ui(.texto, tamano, peso))
    }
}

extension View {
    /// Texto corrido (.p: 15, segundo color, interlineado 1,45).
    func parrafo(_ tamano: CGFloat = 15, color: Color = .sec, peso: CGFloat = 400) -> some View {
        self.font(.txt(tamano, peso)).foregroundStyle(color).lineSpacing(tamano * 0.18).fixedSize(horizontal: false, vertical: true)
    }
    /// Rótulo (.rotulo): 12, 800, mayúsculas espaciadas.
    func rotulo(_ color: Color = .sec) -> some View {
        self.font(.txt(12, 800)).tracking(1).textCase(.uppercase).foregroundStyle(color).lineLimit(1)
    }
    /// Precio (.precio): Nunito 900 con cifras tabulares.
    func precio(_ tamano: CGFloat = 16, color: Color = .texto) -> some View {
        self.font(.tit(tamano)).monospacedDigit().tracking(-tamano * 0.02).foregroundStyle(color).lineLimit(1)
    }
}

/// Título en Nunito 900 con renglones balanceados (sin viudas, text-wrap: balance): si ocupa dos o más
/// renglones, busca el ancho más angosto que mantiene la misma cantidad.
struct Titulo: View {
    let texto: String
    var tamano: CGFloat = 30
    var color: Color = .texto
    var centrado = false
    @Environment(\.dynamicTypeSize) private var dts

    init(_ texto: String, tamano: CGFloat = 30, color: Color = .texto, centrado: Bool = false) {
        self.texto = texto; self.tamano = tamano; self.color = color; self.centrado = centrado
    }

    private var escala: CGFloat {
        switch dts {
        case .xSmall, .small, .medium: return 0.96
        case .large: return 1
        case .xLarge: return 1.04
        default: return 1.08
        }
    }

    var body: some View {
        let t = tamano * escala
        EtiquetaTitulo(texto: texto, fuente: Fuentes.ui(.titulo, t, 900), color: UIColor(color),
                       interlineado: tamano >= 30 ? 1.04 : 1.1, tracking: t * (tamano >= 24 ? -0.028 : -0.018), centrado: centrado)
            .frame(maxWidth: .infinity, alignment: centrado ? .center : .leading)
            .accessibilityElement()
            .accessibilityLabel(texto.replacingOccurrences(of: "\u{00A0}", with: " "))
            .accessibilityAddTraits(.isHeader)
    }
}

/// UILabel con interlineado fijo y renglones balanceados.
struct EtiquetaTitulo: UIViewRepresentable {
    let texto: String
    let fuente: UIFont
    let color: UIColor
    var interlineado: CGFloat = 1.1
    var tracking: CGFloat = 0
    var centrado = false

    func makeUIView(context: Context) -> UILabel {
        let l = UILabel()
        l.numberOfLines = 0
        l.lineBreakMode = .byWordWrapping
        l.lineBreakStrategy = .pushOut
        l.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        l.setContentHuggingPriority(.defaultLow, for: .horizontal)
        l.isAccessibilityElement = false
        return l
    }

    func updateUIView(_ l: UILabel, context: Context) {
        l.attributedText = atribuido
    }

    var atribuido: NSAttributedString {
        let alto = fuente.pointSize * interlineado
        let p = NSMutableParagraphStyle()
        p.minimumLineHeight = alto
        p.maximumLineHeight = alto
        p.alignment = centrado ? .center : .natural
        p.lineBreakStrategy = .pushOut
        let natural = fuente.ascender - fuente.descender
        let desplazar = (alto - natural) / 2
        return NSAttributedString(string: texto, attributes: [
            .font: fuente, .foregroundColor: color, .paragraphStyle: p, .kern: tracking,
            .baselineOffset: desplazar / 2,
        ])
    }

    func sizeThatFits(_ propuesta: ProposedViewSize, uiView: UILabel, context: Context) -> CGSize? {
        let ancho = propuesta.width ?? 10_000
        let a = atribuido
        func medir(_ w: CGFloat) -> CGSize {
            a.boundingRect(with: CGSize(width: w, height: .greatestFiniteMagnitude),
                           options: [.usesLineFragmentOrigin], context: nil).integral.size
        }
        let completo = medir(ancho)
        let alto = fuente.pointSize * interlineado
        let renglones = Int((completo.height / alto).rounded())
        guard renglones >= 2, propuesta.width != nil else {
            return CGSize(width: propuesta.width ?? completo.width, height: completo.height)
        }
        var bajo: CGFloat = ancho / CGFloat(renglones), alto2 = ancho
        for _ in 0..<12 {
            let medio = (bajo + alto2) / 2
            if Int((medir(medio).height / alto).rounded()) > renglones { bajo = medio } else { alto2 = medio }
        }
        let w = min(ancho, ceil(alto2) + 1)
        uiView.preferredMaxLayoutWidth = w
        let final = medir(w)
        return CGSize(width: w, height: final.height)
    }
}
