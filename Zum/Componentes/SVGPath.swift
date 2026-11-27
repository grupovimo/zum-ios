import SwiftUI

/// Lector mínimo de `d` de SVG (M L H V C S Q T A Z, absolutos y relativos, con repetición implícita).
enum SVGPath {
    static func path(_ d: String) -> Path {
        var p = Path()
        var s = Escaner(Array(d.utf8))
        var actual = CGPoint.zero, inicio = CGPoint.zero
        var ultimoControl: CGPoint? = nil
        var comando: UInt8 = 0
        while true {
            s.saltarSeparadores()
            guard let c = s.mirar() else { break }
            if Escaner.esLetra(c) { comando = c; s.i += 1 } else if comando == 0 { break }
            let rel = comando >= 97
            let base = rel ? actual : .zero
            switch comando | 0x20 { // en minúscula
            case UInt8(ascii: "m"):
                guard let x = s.numero(), let y = s.numero() else { return p }
                actual = CGPoint(x: base.x + x, y: base.y + y); inicio = actual
                p.move(to: actual)
                comando = rel ? UInt8(ascii: "l") : UInt8(ascii: "L") // pares siguientes: lineto
                ultimoControl = nil
            case UInt8(ascii: "l"):
                guard let x = s.numero(), let y = s.numero() else { return p }
                actual = CGPoint(x: base.x + x, y: base.y + y); p.addLine(to: actual); ultimoControl = nil
            case UInt8(ascii: "h"):
                guard let x = s.numero() else { return p }
                actual = CGPoint(x: (rel ? actual.x : 0) + x, y: actual.y); p.addLine(to: actual); ultimoControl = nil
            case UInt8(ascii: "v"):
                guard let y = s.numero() else { return p }
                actual = CGPoint(x: actual.x, y: (rel ? actual.y : 0) + y); p.addLine(to: actual); ultimoControl = nil
            case UInt8(ascii: "c"):
                guard let x1 = s.numero(), let y1 = s.numero(), let x2 = s.numero(), let y2 = s.numero(),
                      let x = s.numero(), let y = s.numero() else { return p }
                let c1 = CGPoint(x: base.x + x1, y: base.y + y1), c2 = CGPoint(x: base.x + x2, y: base.y + y2)
                actual = CGPoint(x: base.x + x, y: base.y + y)
                p.addCurve(to: actual, control1: c1, control2: c2); ultimoControl = c2
            case UInt8(ascii: "s"):
                guard let x2 = s.numero(), let y2 = s.numero(), let x = s.numero(), let y = s.numero() else { return p }
                let c1 = ultimoControl.map { CGPoint(x: 2 * actual.x - $0.x, y: 2 * actual.y - $0.y) } ?? actual
                let c2 = CGPoint(x: base.x + x2, y: base.y + y2)
                actual = CGPoint(x: base.x + x, y: base.y + y)
                p.addCurve(to: actual, control1: c1, control2: c2); ultimoControl = c2
            case UInt8(ascii: "q"):
                guard let x1 = s.numero(), let y1 = s.numero(), let x = s.numero(), let y = s.numero() else { return p }
                let c = CGPoint(x: base.x + x1, y: base.y + y1)
                actual = CGPoint(x: base.x + x, y: base.y + y)
                p.addQuadCurve(to: actual, control: c); ultimoControl = c
            case UInt8(ascii: "t"):
                guard let x = s.numero(), let y = s.numero() else { return p }
                let c = ultimoControl.map { CGPoint(x: 2 * actual.x - $0.x, y: 2 * actual.y - $0.y) } ?? actual
                actual = CGPoint(x: base.x + x, y: base.y + y)
                p.addQuadCurve(to: actual, control: c); ultimoControl = c
            case UInt8(ascii: "a"):
                guard let rx = s.numero(), let ry = s.numero(), let rot = s.numero(),
                      let grande = s.bandera(), let barrido = s.bandera(),
                      let x = s.numero(), let y = s.numero() else { return p }
                let fin = CGPoint(x: base.x + x, y: base.y + y)
                arco(&p, desde: actual, hasta: fin, rx: rx, ry: ry, rotacion: rot, grande: grande, barrido: barrido)
                actual = fin; ultimoControl = nil
            case UInt8(ascii: "z"):
                p.closeSubpath(); actual = inicio; ultimoControl = nil
                comando = 0
                continue
            default:
                return p
            }
        }
        return p
    }

    /// Arco elíptico de SVG pasado a curvas de Bézier (parametrización por centro, W3C F.6).
    private static func arco(_ p: inout Path, desde p0: CGPoint, hasta p1: CGPoint, rx rx0: CGFloat, ry ry0: CGFloat,
                             rotacion: CGFloat, grande: Bool, barrido: Bool) {
        var rx = abs(rx0), ry = abs(ry0)
        if rx == 0 || ry == 0 || p0 == p1 { p.addLine(to: p1); return }
        let phi = rotacion * .pi / 180, cp = cos(phi), sp = sin(phi)
        let dx = (p0.x - p1.x) / 2, dy = (p0.y - p1.y) / 2
        let x1 = cp * dx + sp * dy, y1 = -sp * dx + cp * dy
        let lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lambda > 1 { rx *= sqrt(lambda); ry *= sqrt(lambda) }
        let num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        let den = rx * rx * y1 * y1 + ry * ry * x1 * x1
        var coef = sqrt(max(0, num / den))
        if grande == barrido { coef = -coef }
        let cxp = coef * rx * y1 / ry, cyp = -coef * ry * x1 / rx
        let cx = cp * cxp - sp * cyp + (p0.x + p1.x) / 2
        let cy = sp * cxp + cp * cyp + (p0.y + p1.y) / 2
        func angulo(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            let a = atan2(ux * vy - uy * vx, ux * vx + uy * vy)
            return a
        }
        let t1 = angulo(1, 0, (x1 - cxp) / rx, (y1 - cyp) / ry)
        var dt = angulo((x1 - cxp) / rx, (y1 - cyp) / ry, (-x1 - cxp) / rx, (-y1 - cyp) / ry)
        if !barrido && dt > 0 { dt -= 2 * .pi } else if barrido && dt < 0 { dt += 2 * .pi }
        let n = max(1, Int(ceil(abs(dt) / (.pi / 2))))
        let paso = dt / CGFloat(n)
        let k = 4.0 / 3.0 * tan(paso / 4)
        func punto(_ t: CGFloat) -> CGPoint {
            CGPoint(x: cx + rx * cos(t) * cp - ry * sin(t) * sp, y: cy + rx * cos(t) * sp + ry * sin(t) * cp)
        }
        func derivada(_ t: CGFloat) -> CGPoint {
            CGPoint(x: -rx * sin(t) * cp - ry * cos(t) * sp, y: -rx * sin(t) * sp + ry * cos(t) * cp)
        }
        var t = t1
        for _ in 0..<n {
            let a = punto(t), b = punto(t + paso), da = derivada(t), db = derivada(t + paso)
            p.addCurve(to: b, control1: CGPoint(x: a.x + k * da.x, y: a.y + k * da.y),
                       control2: CGPoint(x: b.x - k * db.x, y: b.y - k * db.y))
            t += paso
        }
    }

    private struct Escaner {
        let b: [UInt8]
        var i = 0
        init(_ b: [UInt8]) { self.b = b }
        func mirar() -> UInt8? { i < b.count ? b[i] : nil }
        static func esLetra(_ c: UInt8) -> Bool { (c >= 65 && c <= 90) || (c >= 97 && c <= 122) && c != 101 }
        mutating func saltarSeparadores() {
            while i < b.count, b[i] == 32 || b[i] == 44 || b[i] == 10 || b[i] == 9 || b[i] == 13 { i += 1 }
        }
        mutating func bandera() -> Bool? {
            saltarSeparadores()
            guard i < b.count else { return nil }
            let c = b[i]
            if c == 48 || c == 49 { i += 1; return c == 49 }
            return nil
        }
        mutating func numero() -> CGFloat? {
            saltarSeparadores()
            let ini = i
            if i < b.count, b[i] == 43 || b[i] == 45 { i += 1 }
            var punto = false, digitos = false
            while i < b.count {
                let c = b[i]
                if c >= 48 && c <= 57 { digitos = true; i += 1 }
                else if c == 46 && !punto { punto = true; i += 1 }
                else if (c == 101 || c == 69) && digitos {
                    i += 1
                    if i < b.count, b[i] == 43 || b[i] == 45 { i += 1 }
                } else { break }
            }
            guard digitos, let s = String(bytes: b[ini..<i], encoding: .ascii), let v = Double(s) else { i = ini; return nil }
            return CGFloat(v)
        }
    }
}
