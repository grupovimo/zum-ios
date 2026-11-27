import SwiftUI
import UIKit

/// Las cuatro pestañas del cliente (app.js › TABS.cliente).
enum Pestana: String, CaseIterable, Hashable {
    case inicio, buscar, pedidos, cuenta
    var nombre: String {
        switch self {
        case .inicio: return "Inicio"
        case .buscar: return "Buscar"
        case .pedidos: return "Pedidos"
        case .cuenta: return "Cuenta"
        }
    }
    var icono: String {
        switch self {
        case .inicio: return "inicio"
        case .buscar: return "buscar"
        case .pedidos: return "recibo"
        case .cuenta: return "usuario"
        }
    }
}

/// Pantallas que se apilan dentro de una pestaña.
enum Ruta: Hashable {
    case categoria(String)
    case local(String)
    case cercanos
    case favoritos
    case direcciones
    case medios
    case ayuda(String?)
    case avisos
    case tusDatos
    case probar
}

/// Flujos que tapan la app (o suben como hoja).
enum Modal: Identifiable, Hashable {
    case plato(local: String, producto: String)
    case carrito
    case seguimiento(String)
    case calificar(String)
    case grupo(String)
    case direccion
    case filtros
    case agregarTarjeta
    case detalle(String)
    case novedades
    case persona(String?)
    case camaraReceta(String)

    var id: String {
        switch self {
        case .plato(let l, let p): return "plato-\(l)-\(p)"
        case .carrito: return "carrito"
        case .seguimiento(let id): return "seguimiento-\(id)"
        case .calificar(let id): return "calificar-\(id)"
        case .grupo(let l): return "grupo-\(l)"
        case .direccion: return "direccion"
        case .filtros: return "filtros"
        case .agregarTarjeta: return "agregarTarjeta"
        case .detalle(let id): return "detalle-\(id)"
        case .novedades: return "novedades"
        case .persona(let id): return "persona-\(id ?? "")"
        case .camaraReceta(let l): return "camara-\(l)"
        }
    }

    /// Las chicas suben como hoja; los flujos con pasos tapan todo.
    var esHoja: Bool {
        switch self {
        case .plato, .filtros, .agregarTarjeta, .detalle, .novedades: return true
        default: return false
        }
    }
}

/// Qué vista corresponde a cada ruta.
struct DestinoRuta: View {
    let ruta: Ruta
    @Environment(Estado.self) private var estado

    var body: some View {
        Group {
            switch ruta {
            case .categoria(let id): CategoriaPantalla(categoriaID: id)
            case .local(let id):
                switch estado.local(id)?.tipo {
                case .almacen: SuperPantalla(localID: id)
                case .farmacia: FarmaciaPantalla(localID: id)
                default: LocalPantalla(localID: id)
                }
            case .cercanos: CercanosPantalla()
            case .favoritos: FavoritosPantalla()
            case .direcciones: DireccionesPantalla()
            case .medios: MediosPantalla()
            case .ayuda(let id): AyudaPantalla(pedidoID: id)
            case .avisos: AvisosPantalla()
            case .tusDatos: TusDatosPantalla()
            case .probar: ProbarEstadosPantalla()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

/// Qué vista corresponde a cada flujo.
struct DestinoModal: View {
    let modal: Modal
    var body: some View {
        Group {
            switch modal {
            case .plato(let l, let p): PlatoPantalla(localID: l, productoID: p)
            case .carrito: CarritoFlujo()
            case .seguimiento(let id): SeguimientoFlujo(pedidoID: id)
            case .calificar(let id): EntregadoPantalla(pedidoID: id)
            case .grupo(let l): GrupoFlujo(localID: l)
            case .direccion: UbicacionPantalla(primera: false) {}
            case .filtros: FiltrosHoja()
            case .agregarTarjeta: AgregarTarjetaHoja()
            case .detalle(let id): DetallePedidoHoja(pedidoID: id)
            case .novedades: NovedadesHoja()
            case .persona(let id): ChatPersonaPantalla(pedidoID: id)
            case .camaraReceta(let l): CamaraRecetaPantalla(localID: l)
            }
        }
        .defaultScrollAnchor(Arranque.alFinal ? .bottom : nil)
        .capas()
    }
}

/// Pila de una pestaña con su propia navegación.
struct PilaPestana<Raiz: View>: View {
    let pestana: Pestana
    @ViewBuilder let raiz: () -> Raiz
    @Environment(Estado.self) private var estado

    var body: some View {
        @Bindable var e = estado
        NavigationStack(path: Binding(get: { e.rutas[pestana] ?? [] }, set: { e.rutas[pestana] = $0 })) {
            raiz()
                // Lo que mide la raíz ya incluye el lugar reservado para la barra (lo lee el test de humo).
                .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { Medidas.margenInferior[pestana] = $0 }
                // La barra flota encima (overlay en AppPrincipal); el lugar se reserva acá, adentro de la pila:
                // un safeAreaInset puesto afuera de la NavigationStack no le llega al contenido.
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    Color.clear.frame(height: BarraPestanas.alto).allowsHitTesting(false)
                }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Ruta.self) { DestinoRuta(ruta: $0) }
        }
    }
}

/// La barra de pestañas del diseño (.tabs): papel translúcido, prendida en tomate, con el globito de Pedidos.
struct BarraPestanas: View {
    /// Alto de la barra sin el home indicator (su fondo sí lo cubre).
    static let alto: CGFloat = 58
    @Environment(Estado.self) private var estado

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Pestana.allCases, id: \.self) { boton($0) }
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .frame(height: Self.alto, alignment: .top)
        .background(alignment: .top) {
            Rectangle().fill(.ultraThinMaterial)
                .overlay(Color.papel.opacity(0.85))
                .overlay(alignment: .top) { Rectangle().fill(Color.linea).frame(height: 1) }
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func boton(_ p: Pestana) -> some View {
        let on = estado.pestana == p
        let globo = p == .pedidos && estado.pedidoActivo != nil
        return Button {
            if on { withAnimation { estado.volverAlInicio(p) } } else { Haptico.seleccion() }
            estado.pestana = p
        } label: {
            VStack(spacing: 3) {
                Icono(p.icono, tamano: 25, trazo: on ? 2.1 : 1.9)
                    .overlay(alignment: .topTrailing) {
                        if globo {
                            Text("1").font(.txtFijo(11, 800)).foregroundStyle(.white)
                                .frame(minWidth: 18, minHeight: 18)
                                .background(Circle().fill(Color.tomateBoton))
                                .overlay(Circle().strokeBorder(Color.papel, lineWidth: 2))
                                .offset(x: 10, y: -5)
                                .transition(.scale)
                        }
                    }
                Text(p.nombre).font(.txtFijo(11.5, 700)).lineLimit(1)
            }
            .foregroundStyle(on ? Color.tomateTexto : Color.ter)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(p.nombre + (globo ? ", un pedido en curso" : ""))
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Con la barra de navegación oculta, el gesto de volver deslizando desde el borde sigue andando.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}


/// Medidas que dejan las vistas para los tests de humo (dónde termina el contenido, quién presenta el recorrido).
@MainActor
enum Medidas {
    static var margenInferior: [Pestana: CGFloat] = [:]
    static var recorridoEnLaRaiz = false
}
