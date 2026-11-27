import SwiftUI

// MARK: - Botones

/// Escala un poco al apretar (todo lo tocable).
struct Presionable: ButtonStyle {
    var escala: CGFloat = 0.97
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? escala : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Botón del sistema (.btn): tomate (principal), papel con filo (secundario), mostaza, chocolate y de texto.
struct BotonZum: ButtonStyle {
    enum Tipo { case principal, secundario, mostaza, choco, texto }
    var tipo: Tipo = .principal
    var chico = false
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        let radio: CGFloat = chico ? 14 : 18
        configuration.label
            .font(.txt(chico ? 15 : 17, 800))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, chico ? 16 : 18)
            .frame(maxWidth: chico ? nil : .infinity)
            .frame(height: tipo == .texto ? 44 : (chico ? 44 : 56))
            .foregroundStyle(frente)
            .background(fondo(radio))
            .shadow(color: tipo == .principal && habilitado ? Color.tomateBoton.opacity(0.45) : .clear, radius: 12, y: 10)
            .opacity(habilitado ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
            .contentShape(Rectangle())
    }

    private var frente: Color {
        switch tipo {
        case .principal: return .white
        case .secundario: return .texto
        case .mostaza: return .choco
        case .choco: return .sobreTinta
        case .texto: return .tomateTexto
        }
    }

    @ViewBuilder private func fondo(_ r: CGFloat) -> some View {
        let forma = RoundedRectangle(cornerRadius: r, style: .continuous)
        switch tipo {
        case .principal:
            forma.fill(Color.tomateBoton)
                .overlay(alignment: .bottom) { forma.fill(Color.black.opacity(0.12)).mask(VStack { Spacer(); Rectangle().frame(height: 2) }) }
        case .secundario:
            forma.fill(Color.papel).overlay(forma.strokeBorder(Color.linea2, lineWidth: 1.5))
        case .mostaza: forma.fill(Color.mostaza)
        case .choco: forma.fill(Color.tinta)
        case .texto: Color.clear
        }
    }
}

extension ButtonStyle where Self == BotonZum {
    static var principal: BotonZum { BotonZum(tipo: .principal) }
    static var secundario: BotonZum { BotonZum(tipo: .secundario) }
    static var choco: BotonZum { BotonZum(tipo: .choco) }
    static var mostaza: BotonZum { BotonZum(tipo: .mostaza) }
    static var deTexto: BotonZum { BotonZum(tipo: .texto) }
    static func zum(_ t: BotonZum.Tipo, chico: Bool = false) -> BotonZum { BotonZum(tipo: t, chico: chico) }
}

/// Botón redondo (.redondo): 42, papel con sombra.
struct Redondo: View {
    let icono: String
    var etiqueta: String
    var tamano: CGFloat = 42
    var color: Color = .texto
    var lleno = false
    var plano = false
    let accion: () -> Void

    init(_ icono: String, etiqueta: String, tamano: CGFloat = 42, color: Color = .texto, lleno: Bool = false, plano: Bool = false,
         accion: @escaping () -> Void) {
        self.icono = icono; self.etiqueta = etiqueta; self.tamano = tamano; self.color = color; self.lleno = lleno
        self.plano = plano; self.accion = accion
    }

    var body: some View {
        Button(action: accion) {
            Icono(icono, tamano: tamano * 0.5, lleno: lleno)
                .foregroundStyle(color)
                .frame(width: tamano, height: tamano)
                .background(Circle().fill(plano ? Color.crema2 : Color.papel))
                .modifier(SombraSi(activa: !plano))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Circle())
        }
        .buttonStyle(Presionable(escala: 0.9))
        .accessibilityLabel(etiqueta)
    }
}

struct SombraSi: ViewModifier {
    var activa: Bool
    func body(content: Content) -> some View {
        if activa { content.sombra() } else { content }
    }
}

/// Cabecera (.cab): atrás redondo, título centrado de 18 y un lugar a la derecha.
struct Cabecera<Der: View>: View {
    let titulo: String
    var atras: (() -> Void)?
    @ViewBuilder var derecha: () -> Der
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        HStack(spacing: 10) {
            Redondo("atras", etiqueta: "Volver") { if let a = atras { a() } else { cerrar() } }
            Text(titulo)
                .font(.tit(18, 800))
                .foregroundStyle(Color.texto)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            derecha().frame(minWidth: 44)
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
    }
}

extension Cabecera where Der == Color {
    init(titulo: String, atras: (() -> Void)? = nil) {
        self.titulo = titulo
        self.atras = atras
        self.derecha = { Color.clear }
    }
}

// MARK: - Superficies

extension View {
    /// La caja del sistema (.caja): papel, 20, sombra cálida.
    func caja(radio: CGFloat = 20) -> some View {
        self.background(RoundedRectangle(cornerRadius: radio, style: .continuous).fill(Color.papel).sombra())
    }
    /// Caja con filo en vez de sombra (.caja.borde).
    func cajaBorde(radio: CGFloat = 18, color: Color = .linea, ancho: CGFloat = 1.5, fondo: Color = .papel) -> some View {
        self.background(RoundedRectangle(cornerRadius: radio, style: .continuous).fill(fondo)
            .overlay(RoundedRectangle(cornerRadius: radio, style: .continuous).strokeBorder(color, lineWidth: ancho)))
    }
}

struct Separador: View {
    var body: some View { Rectangle().fill(Color.linea).frame(height: 1) }
}

/// El cuadrado del ícono de fila (.ico): 42, radio 14.
struct Ico: View {
    enum Tono { case neutro, rojo, mostaza, verde, choco }
    let icono: String
    var tono: Tono = .neutro
    var tamano: CGFloat = 42

    init(_ icono: String, tono: Tono = .neutro, tamano: CGFloat = 42) {
        self.icono = icono; self.tono = tono; self.tamano = tamano
    }

    var body: some View {
        Icono(icono, tamano: tamano / 2)
            .foregroundStyle(frente)
            .frame(width: tamano, height: tamano)
            .background(RoundedRectangle(cornerRadius: tamano / 3, style: .continuous).fill(fondo))
    }
    private var fondo: Color {
        switch tono {
        case .neutro: return .crema2
        case .rojo: return .tomateSuave
        case .mostaza: return .mostazaSuave
        case .verde: return .okSuave
        case .choco: return .tinta
        }
    }
    private var frente: Color {
        switch tono {
        case .neutro: return .texto
        case .rojo: return .tomateTexto
        case .mostaza: return .mostazaTinta
        case .verde: return .ok
        case .choco: return .sobreTinta
        }
    }
}

/// Fila del sistema (.fila): ícono, título de 15,5 y bajada, y un chevron.
struct FilaNav: View {
    let icono: String
    var tono: Ico.Tono = .neutro
    let titulo: String
    var bajada: String?
    var chevron = true
    var alto: CGFloat = 60

    var body: some View {
        HStack(spacing: 12) {
            Ico(icono, tono: tono)
            VStack(alignment: .leading, spacing: 1) {
                Text(titulo).font(.txt(15.5, 800)).foregroundStyle(Color.texto).lineLimit(1)
                if let b = bajada { Text(b).font(.txt(13.5)).foregroundStyle(Color.sec).lineLimit(1) }
            }
            Spacer(minLength: 0)
            if chevron { Icono("sig", tamano: 20).foregroundStyle(Color.sec) }
        }
        .frame(minHeight: alto)
        .contentShape(Rectangle())
    }
}

// MARK: - Chips y etiquetas

/// Chip (.chip): 38 de alto; prendido, chocolate.
struct Chip: View {
    let texto: String
    var icono: String?
    var prendido = false
    var numero: Int?
    var alto: CGFloat = 38
    let accion: () -> Void

    var body: some View {
        Button {
            Haptico.seleccion()
            accion()
        } label: {
            HStack(spacing: 6) {
                if let i = icono { Icono(i, tamano: 16) }
                Text(texto).font(.txt(alto < 38 ? 13.5 : 14, 700)).lineLimit(1)
                if let n = numero, n > 0 {
                    Text("\(n)").font(.txtFijo(11.5, 800)).foregroundStyle(.white)
                        .padding(.horizontal, 5).frame(minWidth: 18, minHeight: 18)
                        .background(Capsule().fill(Color.tomateBoton))
                }
            }
            .foregroundStyle(prendido ? Color.sobreTinta : Color.texto)
            .padding(.horizontal, 14)
            .frame(height: alto)
            .background(Capsule().fill(prendido ? Color.tinta : Color.papel))
            .overlay(Capsule().strokeBorder(prendido ? Color.clear : Color.linea, lineWidth: 1.5))
            .animation(.easeOut(duration: 0.18), value: prendido)
        }
        .buttonStyle(Presionable(escala: 0.95))
        .accessibilityAddTraits(prendido ? .isSelected : [])
    }
}

/// Etiqueta (.etq): mostaza por defecto; roja, verde, neutra o chocolate.
struct Etiqueta: View {
    enum Tono { case mostaza, roja, verde, neutra, choco }
    let texto: String
    var tono: Tono = .mostaza
    var icono: String?

    init(_ texto: String, tono: Tono = .mostaza, icono: String? = nil) {
        self.texto = texto; self.tono = tono; self.icono = icono
    }

    var body: some View {
        HStack(spacing: 4) {
            if let i = icono { Icono(i, tamano: 13, trazo: 2.2) }
            Text(texto).font(.txtFijo(12, 800)).lineLimit(1)
        }
        .foregroundStyle(frente)
        .padding(.horizontal, 8)
        .frame(height: 24)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(fondo))
    }
    private var fondo: Color {
        switch tono {
        case .mostaza: return .mostaza
        case .roja: return .tomateSuave
        case .verde: return .okSuave
        case .neutra: return .crema2
        case .choco: return .tinta
        }
    }
    private var frente: Color {
        switch tono {
        case .mostaza: return .choco
        case .roja: return .tomateTinta
        case .verde: return .okTinta
        case .neutra: return .sec
        case .choco: return .sobreTinta
        }
    }
}

/// Título de sección (.secc): 19 negro y un enlace tomate a la derecha.
struct EncabezadoSeccion: View {
    let titulo: String
    var accion: String?
    var alTocar: () -> Void = {}

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(titulo).font(.tit(19)).foregroundStyle(Color.texto).accessibilityAddTraits(.isHeader)
            Spacer()
            if let a = accion {
                Button(a, action: alTocar).font(.txt(14, 800)).foregroundStyle(Color.tomateTexto)
                    .frame(minHeight: 44).buttonStyle(Presionable())
            }
        }
        .padding(.top, 22)
        .padding(.bottom, 2)
    }
}

// MARK: - Controles

/// Radio (.radio): 24, anillo tomate de 7 cuando está elegido.
struct Radio: View {
    var on: Bool
    var body: some View {
        ZStack {
            Circle().fill(Color.papel)
            Circle().strokeBorder(on ? Color.tomateBoton : Color.linea2, lineWidth: on ? 7 : 2)
        }
        .frame(width: 24, height: 24)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: on)
        .accessibilityHidden(true)
    }
}

/// Check (.check): 24, radio 8, tomate con tilde blanco.
struct Check: View {
    var on: Bool
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(on ? Color.tomateBoton : Color.papel)
            RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(on ? Color.clear : Color.linea2, lineWidth: 2)
            if on { Icono("tilde", tamano: 16, trazo: 2.6).foregroundStyle(.white).transition(.scale.combined(with: .opacity)) }
        }
        .frame(width: 24, height: 24)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: on)
        .accessibilityHidden(true)
    }
}

/// Cantidad (.cant): menos (o tacho si queda uno), número y más.
struct Cantidad: View {
    let valor: Int
    var chico = false
    var tachoEnUno = true
    var minimo = 0
    let cambiar: (Int) -> Void

    var body: some View {
        let lado: CGFloat = chico ? 30 : 34
        HStack(spacing: 4) {
            Button { cambiar(-1) } label: {
                Icono(valor <= 1 && tachoEnUno ? "basura" : "menos", tamano: 18)
                    .frame(width: lado, height: lado)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.papel))
            }
            .disabled(valor <= minimo)
            .accessibilityLabel(valor <= 1 && tachoEnUno ? "Sacar" : "Uno menos")
            Text("\(valor)")
                .font(.tit(16)).monospacedDigit()
                .frame(minWidth: 26)
                .contentTransition(.numericText(value: Double(valor)))
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: valor)
            Button { cambiar(1) } label: {
                Icono("mas", tamano: 18)
                    .frame(width: lado, height: lado)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.papel))
            }
            .accessibilityLabel("Uno más")
        }
        .buttonStyle(Presionable(escala: 0.9))
        .foregroundStyle(Color.texto)
        .padding(chico ? 3 : 4)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.crema2))
        .accessibilityElement(children: .contain)
        .accessibilityValue("\(valor)")
    }
}

/// Interruptor (.sw): 51 × 31, verde prendido.
struct Interruptor: View {
    @Binding var activo: Bool
    var etiqueta: String

    var body: some View {
        Button {
            Haptico.seleccion()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) { activo.toggle() }
        } label: {
            ZStack(alignment: activo ? .trailing : .leading) {
                Capsule().fill(activo ? Color.ok : Color.crema3)
                Circle().fill(.white)
                    .shadow(color: Color.sombra.opacity(0.2), radius: 2, y: 2)
                    .padding(2)
            }
            .frame(width: 51, height: 31)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(etiqueta)
        .accessibilityValue(activo ? "Prendido" : "Apagado")
        .accessibilityAddTraits(.isButton)
    }
}

/// Las cuatro etapas del pedido (.pasos): la actual se llena a medias.
struct Pasos: View {
    let estado: EstadoPedido
    var avance: Double = 0.55
    var lleno: Color = .tomate
    var vacio: Color = .crema3

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<4, id: \.self) { i in
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(vacio)
                        Capsule().fill(lleno).frame(width: g.size.width * fraccion(i))
                    }
                }
                .frame(height: 6)
            }
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.85), value: estado)
        .accessibilityElement()
        .accessibilityLabel("Etapa: " + estado.titulo)
    }

    private func fraccion(_ i: Int) -> CGFloat {
        let actual: Int
        switch estado {
        case .confirmado: actual = 0
        case .preparando: actual = 1
        case .enCamino: actual = 2
        case .llego: actual = 3
        case .entregado: return 1
        }
        if i < actual { return 1 }
        if i == actual { return estado == .llego ? 1 : avance }
        return 0
    }
}

/// Puntos de página (.puntos).
struct Puntos: View {
    let total: Int
    let actual: Int
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<total, id: \.self) { i in
                Capsule().fill(i == actual ? Color.tomate : Color.crema3).frame(width: i == actual ? 24 : 7, height: 7)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: actual)
        .accessibilityHidden(true)
    }
}

// MARK: - Personas y locales

/// El logo tipográfico de un local (.logo): círculo con iniciales y aro papel.
struct LogoVista: View {
    let logo: LogoLocal
    var tamano: CGFloat = 44
    var aro: CGFloat = 2.5
    var conSombra = true

    var body: some View {
        ZStack {
            Circle().fill(Color(UIColor(hex: logo.fondo)))
            if logo.cruz {
                Icono("cruz", tamano: tamano * 0.58, trazo: 0, lleno: true)
            } else {
                Text(logo.iniciales)
                    .font(.tit(tamano * (logo.iniciales.count > 2 ? 0.28 : 0.34), 1000))
                    .tracking(-tamano * 0.01)
                    .minimumScaleFactor(0.5)
            }
        }
        .foregroundStyle(Color(UIColor(hex: logo.frente)))
        .frame(width: tamano, height: tamano)
        .overlay(Circle().strokeBorder(Color.papel, lineWidth: aro).padding(-aro))
        .modifier(SombraSi(activa: conSombra))
        .accessibilityHidden(true)
    }
}

/// Avatar (.av): iniciales sobre un tono, o una foto.
struct Avatar: View {
    let iniciales: String
    var tono: Int = 0
    var foto: String?
    var tamano: CGFloat = 44

    var body: some View {
        ZStack {
            Circle().fill(fondo)
            if let f = foto, UIImage(named: f) != nil {
                Image(f).resizable().scaledToFill()
            } else {
                Text(iniciales).font(.tit(tamano * 0.34)).foregroundStyle(frente)
            }
        }
        .frame(width: tamano, height: tamano)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
    private var fondo: Color { [Color.tomateSuave, .mostazaSuave, .okSuave, .crema2][tono % 4] }
    private var frente: Color { [Color.tomateTinta, .mostazaTinta, .okTinta, .texto][tono % 4] }
}

/// Foto con respaldo crema (.foto): si falta la imagen, queda el tono.
struct Foto: View {
    let nombre: String
    var espejo = false
    var ajustar = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [.crema2, .crema3], startPoint: .topLeading, endPoint: .bottomTrailing)
            if UIImage(named: nombre) != nil {
                if ajustar {
                    Image(nombre).resizable().scaledToFit()
                } else {
                    Color.clear.overlay(Image(nombre).resizable().scaledToFill())
                }
            }
        }
        .scaleEffect(x: espejo ? -1 : 1, y: 1)
        .clipped()
        .accessibilityHidden(true)
    }
}

/// «★ 4,8 (2.310) · Pizza a la piedra · 900 m»
struct Meta: View {
    var estrellas: Double?
    var opiniones: Int?
    var partes: [String]

    var body: some View {
        HStack(spacing: 6) {
            if let e = estrellas {
                HStack(spacing: 3) {
                    Icono("estrella", tamano: 15, trazo: 1.4, lleno: true).foregroundStyle(Color.estrella)
                    Text(Formato.estrellas(e)).font(.txt(13.5, 800)).foregroundStyle(Color.texto)
                }
                if let o = opiniones { Text("(" + Formato.miles(o) + ")") }
            }
            ForEach(Array(partes.enumerated()), id: \.offset) { i, p in
                if i > 0 || estrellas != nil { Circle().fill(Color.linea2).frame(width: 3, height: 3) }
                Text(p)
            }
        }
        .font(.txt(13.5, 600))
        .foregroundStyle(Color.sec)
        .lineLimit(1)
        .minimumScaleFactor(0.85)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Estados

/// Vacío con una acción clara.
struct Vacio: View {
    let titulo: String
    let texto: String
    var icono: String? = nil
    var accion: String? = nil
    var alTocar: () -> Void = {}

    var body: some View {
        VStack(spacing: 6) {
            if let i = icono { Ico(i, tono: .mostaza, tamano: 56).padding(.bottom, 8) }
            Text(titulo).font(.tit(19)).foregroundStyle(Color.texto).multilineTextAlignment(.center)
            Text(texto).font(.txt(14.5)).foregroundStyle(Color.sec).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let a = accion {
                Button(a, action: alTocar).buttonStyle(.zum(.secundario, chico: true)).padding(.top, 12)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20).padding(.vertical, 22)
    }
}

/// Franja de «sin conexión».
struct FranjaSinConexion: View {
    var reintentar: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Icono("sinwifi", tamano: 18).foregroundStyle(Color.tomateTexto)
            VStack(alignment: .leading, spacing: 0) {
                Text("Sin conexión").font(.txt(14, 800)).foregroundStyle(Color.texto)
                Text("Te mostramos lo último que cargamos.").font(.txt(12.5)).foregroundStyle(Color.sec)
            }
            Spacer(minLength: 6)
            Button("Reintentar", action: reintentar).font(.txt(13.5, 800)).foregroundStyle(Color.tomateTexto)
                .frame(minHeight: 44).buttonStyle(Presionable())
        }
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.tomateSuave))
        .accessibilityElement(children: .combine)
    }
}

/// Esqueleto que late mientras carga.
struct Esqueleto: View {
    var alto: CGFloat = 16
    var radio: CGFloat = 8
    @State private var late = false
    var body: some View {
        RoundedRectangle(cornerRadius: radio, style: .continuous)
            .fill(Color.crema2)
            .frame(height: alto)
            .opacity(late ? 0.55 : 1)
            .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: late)
            .onAppear { late = true }
            .accessibilityHidden(true)
    }
}

/// Funde la foto de producto con el crema (mix-blend-mode: multiply) sólo en claro: en oscuro la dejaría negra.
struct Multiplicar: ViewModifier {
    @Environment(\.colorScheme) private var esquema
    func body(content: Content) -> some View {
        content.blendMode(esquema == .dark ? .normal : .multiply)
    }
}
