import SwiftUI

@main
struct ZumApp: App {
    @State private var estado: Estado
    @AppStorage("apariencia") private var apariencia = Apariencia.claro.rawValue

    init() {
        let d = UserDefaults.standard
        // Con `-pantalla x` (capturas y pruebas) se abre directo esa pantalla, con la cuenta de muestra.
        if let p = Arranque.pantalla {
            d.set(Arranque.fase(p).rawValue, forKey: "fase")
            d.set(Arranque.cuentaNueva || p == "vacio", forKey: "cuentaNueva")
            d.set(Arranque.oscuro ? Apariencia.oscuro.rawValue : Apariencia.claro.rawValue, forKey: "apariencia")
        }
        let nueva = d.bool(forKey: "cuentaNueva")
        let datos = DatosDeMuestra(cuentaNueva: nueva, poquitoSaldo: Arranque.pantalla == "error-pago",
                                   pedidoEnCurso: Arranque.pedidoEnCurso)
        var panel = nueva ? DatosDeMuestra.panelNuevo() : DatosDeMuestra.panelCompleto()
        if let e = Arranque.pedidoEnCurso { panel.pedidos.insert(DatosDeMuestra.pedidoEnCurso(e), at: 0) }
        if Arranque.pantalla == "error-pago" { panel.medios.zasSaldo = 3_620_000 }
        _estado = State(initialValue: Estado(datos: datos, panel: panel))
    }

    var body: some Scene {
        WindowGroup {
            Raiz()
                .environment(estado)
                .preferredColorScheme(Apariencia(rawValue: apariencia)?.esquema)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .tint(Color.tomateTexto)
                // Para revisar el final de cada pantalla en las capturas (`-alFinal YES`).
                .defaultScrollAnchor(Arranque.alFinal ? .bottom : nil)
                .task {
                    if Arranque.sinConexion || Arranque.pantalla == "sin-conexion" { await estado.simularSinConexion(true) }
                    await estado.cargar()
                }
        }
    }
}

/// Claro (crema, la cara de la marca), oscuro (chocolate) o lo que diga el teléfono.
enum Apariencia: String, CaseIterable, Identifiable {
    case sistema, claro, oscuro
    var id: String { rawValue }
    var titulo: String { self == .sistema ? "Automático" : self == .claro ? "Claro" : "Oscuro" }
    var esquema: ColorScheme? { self == .sistema ? nil : self == .claro ? .light : .dark }
}

/// En qué parte de la vida de la cuenta está la persona.
enum Fase: String { case bienvenida, direccion, lista }

struct Raiz: View {
    @Environment(Estado.self) private var estado
    @AppStorage("fase") private var faseGuardada = Fase.bienvenida.rawValue

    private var fase: Fase { Fase(rawValue: faseGuardada) ?? .bienvenida }

    var body: some View {
        ZStack {
            switch fase {
            case .bienvenida:
                BienvenidaPantalla(conNumero: Arranque.pantalla == "numero") {
                    withAnimation(.easeInOut(duration: 0.4)) { faseGuardada = Fase.direccion.rawValue }
                }
                .transition(.opacity)
            case .direccion:
                UbicacionPantalla(primera: true, sinCobertura: Arranque.pantalla == "sin-cobertura") {
                    withAnimation(.easeInOut(duration: 0.45)) { faseGuardada = Fase.lista.rawValue }
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            case .lista:
                AppPrincipal().transition(.opacity)
            }
        }
        .capas()
    }
}

/// La app con sus pestañas y los flujos.
struct AppPrincipal: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        @Bindable var e = estado
        ZStack {
            PilaPestana(pestana: .inicio) { InicioPantalla() }
                .opacity(estado.pestana == .inicio ? 1 : 0)
                .allowsHitTesting(estado.pestana == .inicio)
            PilaPestana(pestana: .buscar) { BuscarPantalla() }
                .opacity(estado.pestana == .buscar ? 1 : 0)
                .allowsHitTesting(estado.pestana == .buscar)
            PilaPestana(pestana: .pedidos) { PedidosPantalla() }
                .opacity(estado.pestana == .pedidos ? 1 : 0)
                .allowsHitTesting(estado.pestana == .pedidos)
            PilaPestana(pestana: .cuenta) { CuentaPantalla() }
                .opacity(estado.pestana == .cuenta ? 1 : 0)
                .allowsHitTesting(estado.pestana == .cuenta)
        }
        .overlay(alignment: .bottom) {
            if (estado.rutas[estado.pestana] ?? []).isEmpty {
                BarraPestanas().transition(.move(edge: .bottom))
            }
        }
        .animation(.easeInOut(duration: 0.22), value: (estado.rutas[estado.pestana] ?? []).isEmpty)
        // El recorrido va en la raíz, arriba de las pestañas y de la barra: el velo tapa todo.
        .overlay { CapaRecorrido() }
        .fullScreenCover(item: $e.cubierta) { DestinoModal(modal: $0).environment(estado) }
        .sheet(item: $e.hoja) { m in
            DestinoModal(modal: m)
                .environment(estado)
                .presentationDetents(m.altoHoja)
                .presentationDragIndicator(.hidden)
                .presentationCornerRadius(28)
                .presentationBackground(Color.fondo)
        }
        .task { Arranque.abrir(en: estado) }
    }
}

extension Modal {
    var altoHoja: Set<PresentationDetent> {
        switch self {
        case .plato: return [.large]
        case .filtros, .agregarTarjeta: return [.medium, .large]
        default: return [.medium, .large]
        }
    }
}

/// Qué pantalla abrir al arrancar (`-pantalla carrito`, `-pantalla en-camino -oscuro YES`, `-cuentaNueva YES`,
/// `-sinConexion YES`). Sólo para capturas y pruebas; ver pantallas.txt.
enum Arranque {
    static var pantalla: String? {
        let p = UserDefaults.standard.string(forKey: "pantalla")
        return p?.isEmpty == true ? nil : p
    }
    static var oscuro: Bool { argumento("oscuro") ?? false }
    static var cuentaNueva: Bool { argumento("cuentaNueva") ?? false }
    static var sinConexion: Bool { argumento("sinConexion") ?? false }
    static var alFinal: Bool { argumento("alFinal") ?? false }

    private static func argumento(_ n: String) -> Bool? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-" + n), i + 1 < a.count else { return nil }
        return ["YES", "1", "true"].contains(a[i + 1])
    }

    static func fase(_ p: String) -> Fase {
        switch p {
        case "bienvenida", "numero": return .bienvenida
        case "ubicacion", "sin-cobertura": return .direccion
        default: return .lista
        }
    }

    /// Las pantallas del pedido arrancan con uno detenido en esa etapa.
    static var pedidoEnCurso: EstadoPedido? {
        switch pantalla {
        case "confirmado": return .confirmado
        case "preparando": return .preparando
        case "en-camino", "chat", "pedidos-vivo": return .enCamino
        case "llego": return .llego
        case "entregado": return .entregado
        default: return nil
        }
    }

    /// Lo que se escribe en el buscador al abrir «busqueda».
    static var textoBusqueda: String? { pantalla == "busqueda" ? "milanesa" : nil }
    static var pasoGrupo: Int { pantalla == "grupo-carrito" ? 1 : 0 }

    @MainActor
    static func abrir(en e: Estado) {
        guard let p = pantalla else { return }
        let rutasInicio: [String: [Ruta]] = [
            "categoria": [.categoria("pizza")], "local": [.local("varese")], "plato": [.local("varese")],
            "super": [.local("troncos")], "farmacia": [.local("mitre")], "cercanos": [.cercanos],
        ]
        let rutasCuenta: [String: Ruta] = [
            "direcciones": .direcciones, "medios": .medios, "ayuda": .ayuda("h-varese"), "favoritos": .favoritos,
            "avisos": .avisos, "tus-datos": .tusDatos, "probar": .probar,
        ]
        let modales: [String: Modal] = [
            "carrito": .carrito, "error-pago": .carrito, "confirmado": .carrito,
            "preparando": .seguimiento("p-vivo"), "en-camino": .seguimiento("p-vivo"), "chat": .seguimiento("p-vivo"),
            "llego": .seguimiento("p-vivo"), "entregado": .calificar("p-vivo"),
            "grupo": .grupo("lobo"), "grupo-carrito": .grupo("lobo"),
            "agregar-tarjeta": .agregarTarjeta, "filtros": .filtros, "novedades": .novedades, "detalle": .detalle("h-varese"),
            "persona": .persona("h-varese"),
        ]
        // Carritos de la historia.
        if ["local", "carrito", "error-pago", "plato"].contains(p) {
            e.carrito = Carrito(localID: "varese", items: p == "local" || p == "plato" ? [DatosDeMuestra.itemsVarese[0]] : DatosDeMuestra.itemsVarese)
        }
        if p == "super", let l = e.local("troncos") {
            for id in ["yerba", "yerba", "leche"] { if let x = l.producto(id) { e.agregarRapido(x, de: l) } }
        }
        if p == "farmacia" { e.receta = Receta(id: "r-0", fecha: .now, estado: .revision, farmaceutica: "Laura") }
        if p == "vacio" || p == "pedidos" || p == "pedidos-vivo" { e.pestana = .pedidos; return }
        if let pe = Pestana(rawValue: p) { e.pestana = pe }
        if let r = rutasInicio[p] { e.pestana = .inicio; e.rutas[.inicio] = r }
        if let r = rutasCuenta[p] { e.pestana = .cuenta; e.rutas[.cuenta] = [r] }
        if p == "busqueda" { e.pestana = .buscar }
        if p == "plato" {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(500))
                e.abrir(.plato(local: "varese", producto: "fugazzeta"))
            }
        }
        if let m = modales[p] { e.abrir(m) }
    }
}
