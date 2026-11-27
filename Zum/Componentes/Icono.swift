import SwiftUI

/// Un ícono del diseño dibujado con su trazo original (no SF Symbols): mismo grosor y remates que app.js.
struct Icono: View {
    let nombre: String
    var tamano: CGFloat = 20
    var trazo: CGFloat = 1.9
    var lleno = false

    init(_ nombre: String, tamano: CGFloat = 20, trazo: CGFloat = 1.9, lleno: Bool = false) {
        self.nombre = nombre; self.tamano = tamano; self.trazo = trazo; self.lleno = lleno
    }

    var body: some View {
        let forma = FormaIcono(nombre: nombre)
        ZStack {
            if lleno { forma.fill() }
            if trazo > 0 { forma.stroke(style: StrokeStyle(lineWidth: trazo * tamano / 24, lineCap: .round, lineJoin: .round)) }
        }
        .frame(width: tamano, height: tamano)
        .accessibilityHidden(true)
    }
}

/// La forma de un ícono escalada a su caja (viewBox 0 0 24 24).
struct FormaIcono: Shape {
    let nombre: String

    func path(in r: CGRect) -> Path {
        let base = FormaIcono.cache(nombre)
        let s = min(r.width, r.height) / 24
        return base.applying(CGAffineTransform(a: s, b: 0, c: 0, d: s, tx: r.minX, ty: r.minY))
    }

    private static var guardados: [String: Path] = [:]
    private static let candado = NSLock()

    static func cache(_ nombre: String) -> Path {
        candado.lock()
        defer { candado.unlock() }
        if let p = guardados[nombre] { return p }
        let p = armar(Iconos.svg[nombre] ?? "")
        guardados[nombre] = p
        return p
    }

    /// Lee los <path d>, <circle> y <rect> del fragmento SVG.
    static func armar(_ svg: String) -> Path {
        var p = Path()
        for el in svg.components(separatedBy: "/>") {
            let e = el.trimmingCharacters(in: .whitespaces)
            if e.hasPrefix("<path") {
                if let d = atributo(e, "d") { p.addPath(SVGPath.path(d)) }
            } else if e.hasPrefix("<circle") {
                let cx = numero(e, "cx"), cy = numero(e, "cy"), rr = numero(e, "r")
                p.addEllipse(in: CGRect(x: cx - rr, y: cy - rr, width: rr * 2, height: rr * 2))
            } else if e.hasPrefix("<rect") {
                let x = numero(e, "x"), y = numero(e, "y"), w = numero(e, "width"), h = numero(e, "height"), rx = numero(e, "rx")
                p.addRoundedRect(in: CGRect(x: x, y: y, width: w, height: h), cornerSize: CGSize(width: rx, height: rx))
            }
        }
        return p
    }

    private static func atributo(_ e: String, _ n: String) -> String? {
        guard let r = e.range(of: " " + n + "=\"") else { return nil }
        let resto = e[r.upperBound...]
        guard let fin = resto.firstIndex(of: "\"") else { return nil }
        return String(resto[..<fin])
    }

    private static func numero(_ e: String, _ n: String) -> CGFloat {
        CGFloat(Double(atributo(e, n) ?? "") ?? 0)
    }
}
