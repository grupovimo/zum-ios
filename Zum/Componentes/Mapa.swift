import SwiftUI

/// Una calle con nombre sobre el mapa (en puntos del diseño de 390 de ancho).
struct CalleMapa: Hashable {
    var nombre: String
    var x: CGFloat
    var y: CGFloat
    var angulo: CGFloat
}

/// El mapa dibujado de Mar del Plata (app.js › mapa): cuadrícula girada como el damero de la ciudad, avenidas mostaza,
/// plazas, una diagonal como Luro y el mar al este con la costa en curva. Las coordenadas son del diseño (390 de ancho).
struct MapaMdP: View, Equatable {
    var angulo: CGFloat = -36
    var paso: CGFloat = 54
    var costa: CGFloat = 0.82
    var calles: [CalleMapa] = []

    var body: some View {
        Canvas { ctx, size in
            let W = size.width, H = size.height
            let e = W / 390
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.mapaTierra))
            let R = max(W, H) * 1.6
            let x0 = W / 2 - R, y0 = H / 2 - R
            let p = paso * e
            var grilla = ctx
            grilla.translateBy(x: W / 2, y: H / 2)
            grilla.rotate(by: .degrees(Double(angulo)))
            grilla.translateBy(x: -W / 2, y: -H / 2)
            let n = Int(ceil(2 * R / p))
            var plazas = Path()
            for i in 0..<n {
                for j in 0..<n where (i * 7 + j * 13) % 23 == 0 {
                    plazas.addRoundedRect(in: CGRect(x: x0 + CGFloat(i) * p + 5 * e, y: y0 + CGFloat(j) * p + 5 * e,
                                                     width: p - 10 * e, height: p - 10 * e), cornerSize: CGSize(width: 4 * e, height: 4 * e))
                }
            }
            grilla.fill(plazas, with: .color(.mapaPlaza))
            var calles = Path(), avenidas = Path()
            for k in 0..<n {
                let av = k % 5 == 2
                let w = (av ? 9 : 5) * e
                let r1 = CGRect(x: x0 + CGFloat(k) * p - w / 2, y: y0, width: w, height: 2 * R)
                let r2 = CGRect(x: x0, y: y0 + CGFloat(k) * p - w / 2, width: 2 * R, height: w)
                if av { avenidas.addRect(r1); avenidas.addRect(r2) } else { calles.addRect(r1); calles.addRect(r2) }
            }
            grilla.fill(calles, with: .color(.mapaCalle))
            grilla.fill(avenidas, with: .color(.mapaAvenida))
            // La diagonal (como Pedro Luro).
            var diag = grilla
            diag.translateBy(x: W / 2, y: H / 2)
            diag.rotate(by: .degrees(28))
            diag.translateBy(x: -W / 2, y: -H / 2)
            diag.fill(Path(CGRect(x: x0, y: H / 2 + 40 * e, width: 2 * R, height: 9 * e)), with: .color(.mapaAvenida))
            // El mar al este.
            let cx = W * costa
            var mar = Path()
            mar.move(to: CGPoint(x: cx + 40 * e, y: -10))
            mar.addCurve(to: CGPoint(x: cx - 10 * e, y: H * 0.6), control1: CGPoint(x: cx - 30 * e, y: H * 0.22),
                         control2: CGPoint(x: cx + 50 * e, y: H * 0.42))
            mar.addCurve(to: CGPoint(x: cx - 30 * e, y: H + 10), control1: CGPoint(x: cx - 70 * e, y: H * 0.78),
                         control2: CGPoint(x: cx + 30 * e, y: H * 0.85))
            var orilla = mar
            mar.addLine(to: CGPoint(x: W + 10, y: H + 10))
            mar.addLine(to: CGPoint(x: W + 10, y: -10))
            mar.closeSubpath()
            ctx.fill(mar, with: .color(.mapaMar))
            orilla = orilla.strokedPath(StrokeStyle(lineWidth: 10 * e))
            ctx.fill(orilla, with: .color(.mapaCosta))
            // Los nombres de las calles.
            for c in self.calles {
                var t = ctx
                t.translateBy(x: c.x * e, y: c.y * e)
                t.rotate(by: .degrees(Double(c.angulo)))
                t.draw(Text(c.nombre).font(.txtFijo(11 * e, 700)).tracking(0.2).foregroundColor(.mapaTexto), at: .zero, anchor: .bottomLeading)
            }
        }
        .accessibilityLabel("Mapa de Mar del Plata")
    }
}

/// La ruta del repartidor y la moto que la recorre. `avance` va de 0 a 1 y se anima: la moto se desliza por la calle,
/// lo recorrido queda punteado y lo que falta, en tomate.
struct RutaConMoto: View, Animatable {
    var puntos: [CGPoint]
    /// El tramo que ya hizo antes de salir (punteado).
    var previo: [CGPoint] = []
    var avance: Double
    var mostrarMoto = true

    var animatableData: Double {
        get { avance }
        set { avance = newValue }
    }

    var body: some View {
        GeometryReader { g in
            let e = g.size.width / 390
            let pts = puntos.map { CGPoint(x: $0.x * e, y: $0.y * e) }
            let pre = previo.map { CGPoint(x: $0.x * e, y: $0.y * e) }
            let (hecho, falta, aqui, rumbo) = Self.partir(pts, en: avance)
            ZStack(alignment: .topLeading) {
                Self.linea(falta).stroke(Color.white.opacity(0.5), style: StrokeStyle(lineWidth: 11 * e, lineCap: .round, lineJoin: .round))
                Self.linea(falta).stroke(Color.mapaRuta, style: StrokeStyle(lineWidth: 6 * e, lineCap: .round, lineJoin: .round))
                Self.linea(pre + hecho).stroke(Color.mapaHecho, style: StrokeStyle(lineWidth: 6 * e, lineCap: .round, lineJoin: .round, dash: [1, 10 * e]))
                if mostrarMoto {
                    PinMoto(rumbo: rumbo).position(aqui)
                }
            }
        }
    }

    static func linea(_ p: [CGPoint]) -> Path {
        var r = Path()
        guard let f = p.first else { return r }
        r.move(to: f)
        for q in p.dropFirst() { r.addLine(to: q) }
        return r
    }

    /// Divide la ruta en lo hecho y lo que falta, y devuelve dónde está la moto y hacia dónde va (para inclinarla).
    static func partir(_ p: [CGPoint], en t: Double) -> ([CGPoint], [CGPoint], CGPoint, CGFloat) {
        guard p.count > 1 else { return ([], p, p.first ?? .zero, 0) }
        var largos: [CGFloat] = []
        for i in 1..<p.count { largos.append(hypot(p[i].x - p[i - 1].x, p[i].y - p[i - 1].y)) }
        let total = largos.reduce(0, +)
        var resta = total * CGFloat(min(1, max(0, t)))
        for i in 1..<p.count {
            let l = largos[i - 1]
            if resta <= l || i == p.count - 1 {
                let f = l == 0 ? 0 : min(1, resta / l)
                let q = CGPoint(x: p[i - 1].x + (p[i].x - p[i - 1].x) * f, y: p[i - 1].y + (p[i].y - p[i - 1].y) * f)
                let rumbo = p[i].x >= p[i - 1].x ? 1 : -1
                return (Array(p[..<i]) + [q], [q] + Array(p[i...]), q, CGFloat(rumbo))
            }
            resta -= l
        }
        return (p, [], p.last ?? .zero, 1)
    }
}

// MARK: - Pines

/// La casa (.pin.casa): gota chocolate girada con la casita crema.
struct PinCasa: View {
    var body: some View {
        Icono("casa", tamano: 22)
            .foregroundStyle(Color.sobreTinta)
            .rotationEffect(.degrees(45))
            .frame(width: 44, height: 44)
            .background(UnevenRoundedRectangle(topLeadingRadius: 22, bottomLeadingRadius: 6, bottomTrailingRadius: 22,
                                                topTrailingRadius: 22, style: .continuous).fill(Color.tinta))
            .rotationEffect(.degrees(-45))
            .sombraAlta()
            .accessibilityLabel("Tu casa")
    }
}

/// El local (.pin.local): cuadrado papel con el logo.
struct PinLocal: View {
    let logo: LogoLocal
    var body: some View {
        LogoVista(logo: logo, tamano: 34, aro: 0, conSombra: false)
            .frame(width: 44, height: 44)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.papel))
            .sombraAlta()
    }
}

/// La moto (.pin.moto): círculo tomate con dos aros que laten.
struct PinMoto: View {
    var rumbo: CGFloat = 1
    @State private var late = false

    var body: some View {
        ZStack {
            Circle().fill(Color.tomate.opacity(0.1)).frame(width: 80, height: 80).scaleEffect(late ? 1.08 : 0.9)
            Circle().fill(Color.tomate.opacity(0.22)).frame(width: 64, height: 64)
            Circle().fill(Color.tomate).frame(width: 52, height: 52).sombraAlta()
            Icono("moto", tamano: 28, trazo: 2).foregroundStyle(.white)
                .scaleEffect(x: rumbo < 0 ? -1 : 1, y: 1)
                .offset(y: late ? -0.8 : 0.8)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { late = true }
        }
        .accessibilityLabel("El repartidor")
    }
}

/// Vos (.pin.yo): el punto azul.
struct PinYo: View {
    var body: some View {
        Circle().fill(Color.azulYo).frame(width: 22, height: 22)
            .overlay(Circle().strokeBorder(.white, lineWidth: 4))
            .background(Circle().fill(Color.azulYo.opacity(0.16)).frame(width: 58, height: 58))
    }
}

/// Burbuja chocolate con piquito (.burbuja).
struct Burbuja: View {
    let texto: String
    var body: some View {
        VStack(spacing: 0) {
            Text(texto).font(.txtFijo(13, 800)).foregroundStyle(Color.sobreTinta)
                .padding(.horizontal, 10).frame(height: 30)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.tinta))
            Triangulo().fill(Color.tinta).frame(width: 10, height: 5)
        }
    }
}

struct Triangulo: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}
