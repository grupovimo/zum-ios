import Foundation

enum Formato {
    static let nbsp = "\u{00A0}"

    /// «18.400» (miles con punto, es-AR).
    static func miles(_ n: Int) -> String {
        let s = String(abs(n))
        var out = ""
        for (i, c) in s.reversed().enumerated() {
            if i > 0 && i % 3 == 0 { out.append(".") }
            out.append(c)
        }
        return (n < 0 ? "-" : "") + String(out.reversed())
    }

    /// «$ 38.500» (con espacio duro). Los centavos se muestran sólo si hay («$ 1.590,50»).
    static func plata(_ c: Centavos) -> String {
        let a = abs(c)
        let cent = a % 100
        return (c < 0 ? "−" : "") + "$" + nbsp + miles(a / 100) + (cent == 0 ? "" : "," + String(format: "%02d", cent))
    }

    /// «+ $ 2.400» (extras de un plato).
    static func suma(_ c: Centavos) -> String { "+" + nbsp + plata(c) }

    /// «900 m», «1,2 km».
    static func distancia(_ metros: Int) -> String {
        if metros < 1000 { return String(metros) + nbsp + "m" }
        let km = Double(metros) / 1000
        return String(format: "%.1f", km).replacingOccurrences(of: ".", with: ",") + nbsp + "km"
    }

    /// «4,8».
    static func estrellas(_ e: Double) -> String {
        String(format: "%.1f", e).replacingOccurrences(of: ".", with: ",")
    }

    /// «Ana Pérez» → «AP», «Ana» → «AN».
    static func iniciales(_ nombre: String) -> String {
        let p = nombre.split(separator: " ").filter { $0.first?.isLetter == true }
        guard let primera = p.first else { return "" }
        if p.count == 1 { return String(primera.prefix(2)).uppercased() }
        return (String(primera.prefix(1)) + String(p.last?.prefix(1) ?? "")).uppercased()
    }

    static func digitos(_ s: String) -> String { s.filter(\.isNumber) }

    /// «4821 1234 5678 9012» mientras se escribe.
    static func numeroTarjeta(_ s: String) -> String {
        let d = String(digitos(s).prefix(16))
        var out = ""
        for (i, c) in d.enumerated() {
            if i > 0 && i % 4 == 0 { out.append(" ") }
            out.append(c)
        }
        return out
    }
}

enum Fecha {
    static var calendario: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "es_AR")
        c.timeZone = TimeZone(identifier: "America/Argentina/Buenos_Aires") ?? .current
        return c
    }()

    private static func formato(_ f: String) -> DateFormatter {
        let d = DateFormatter()
        d.locale = Locale(identifier: "es_AR")
        d.timeZone = calendario.timeZone
        d.dateFormat = f
        return d
    }
    private static let fHora = formato("HH:mm")
    private static let fDia = formato("EEE d")
    private static let fMes = formato("LLLL")
    private static let fCorta = formato("dd/MM")

    /// «21:48».
    static func hora(_ d: Date) -> String { fHora.string(from: d) }
    /// «Jue 21».
    static func dia(_ d: Date) -> String {
        let s = fDia.string(from: d).replacingOccurrences(of: ".", with: "")
        return s.prefix(1).uppercased() + s.dropFirst()
    }
    /// «Noviembre».
    static func mes(_ d: Date) -> String {
        let s = fMes.string(from: d)
        return s.prefix(1).uppercased() + s.dropFirst()
    }
    /// «25/11».
    static func corta(_ d: Date) -> String { fCorta.string(from: d) }

    /// «hoy», «ayer», «hace 6 días».
    static func hace(_ d: Date, hoy: Date = .now) -> String {
        let a = calendario.startOfDay(for: d), b = calendario.startOfDay(for: hoy)
        let n = calendario.dateComponents([.day], from: a, to: b).day ?? 0
        switch n {
        case ...0: return "hoy"
        case 1: return "ayer"
        default: return "hace \(n) días"
        }
    }

    /// Un momento de hace `dias` días a las `h:m`.
    static func hace(dias: Int, _ h: Int, _ m: Int, hoy: Date = .now) -> Date {
        let base = calendario.date(byAdding: .day, value: -dias, to: hoy) ?? hoy
        return calendario.date(bySettingHour: h, minute: m, second: 0, of: base) ?? base
    }

    static func mismoMes(_ a: Date, _ b: Date) -> Bool {
        calendario.isDate(a, equalTo: b, toGranularity: .month)
    }
}

extension String {
    var capitalizandoPrimera: String { prefix(1).uppercased() + dropFirst() }
}
