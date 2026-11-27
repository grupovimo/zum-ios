import SwiftUI
import XCTest
@testable import Zum

/// Humo: monta cada pantalla con DatosDeMuestra en una ventana de verdad y la dibuja, en claro y en oscuro.
/// Si algo se cae al abrirla (como el `async let` que cerraba Tu Local Web en Release), salta acá.
/// Corre también en Release: `xcodebuild test -configuration Release ENABLE_TESTABILITY=YES …`.
@MainActor
final class PantallasTests: XCTestCase {
    private var ventana: UIWindow?

    override func tearDown() {
        ventana?.isHidden = true
        ventana = nil
    }

    private func estadoDeMuestra(nueva: Bool = false, enCurso: EstadoPedido? = nil, carrito: Bool = false) -> Estado {
        var panel = nueva ? DatosDeMuestra.panelNuevo() : DatosDeMuestra.panelCompleto()
        if let e = enCurso { panel.pedidos.insert(DatosDeMuestra.pedidoEnCurso(e), at: 0) }
        let e = Estado(datos: DatosDeMuestra(cuentaNueva: nueva, demora: 0, pedidoEnCurso: enCurso), panel: panel)
        if carrito { e.carrito = Carrito(localID: "varese", items: DatosDeMuestra.itemsVarese) }
        return e
    }

    func montar<V: View>(_ vista: V, nueva: Bool = false, enCurso: EstadoPedido? = nil, carrito: Bool = false, segundos: Double = 0.35,
                         file: StaticString = #filePath, line: UInt = #line) {
        for oscuro in [false, true] {
            let raiz = vista.environment(estadoDeMuestra(nueva: nueva, enCurso: enCurso, carrito: carrito)).preferredColorScheme(oscuro ? .dark : .light)
            let escena = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
            let v = escena.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: CGRect(x: 0, y: 0, width: 375, height: 812))
            let host = UIHostingController(rootView: raiz)
            v.rootViewController = host
            v.makeKeyAndVisible()
            ventana = v
            RunLoop.main.run(until: Date().addingTimeInterval(segundos))
            host.view.layoutIfNeeded()
            XCTAssertGreaterThan(host.view.bounds.width, 0, file: file, line: line)
            XCTAssertNotNil(ImageRenderer(content: raiz.frame(width: 375, height: 812)).uiImage, file: file, line: line)
            v.isHidden = true
        }
    }

    // MARK: - Base

    func testFuentes() {
        XCTAssertNotNil(UIFont(name: "Nunito-ExtraLight", size: 15), "Nunito")
        XCTAssertNotNil(UIFont(name: "NunitoSans-12ptExtraLight", size: 15), "Nunito Sans")
        let negra = Fuentes.ui(.titulo, 20, 900)
        XCTAssertEqual(negra.familyName, "Nunito")
    }

    func testImagenes() {
        var faltan: [String] = []
        for n in ["logo", "logo-crema", "simbolo", "zas", "Lanzamiento", "zum-foto-puerta", "zum-foto-amigos", "zum-foto-cocina",
                  "persona-repartidor", "zum-cat-pizza", "zum-cat-milanesas"] where UIImage(named: n) == nil { faltan.append(n) }
        let l = DatosDeMuestra.locales()
        for x in l where UIImage(named: x.foto) == nil { faltan.append(x.foto) }
        for p in l.flatMap(\.productos) where UIImage(named: p.foto) == nil { faltan.append(p.foto) }
        for c in DatosDeMuestra.categorias where UIImage(named: c.foto) == nil { faltan.append(c.foto) }
        XCTAssertEqual(faltan, [])
    }

    func testIconos() {
        for (n, _) in Iconos.svg {
            XCTAssertFalse(FormaIcono.cache(n).isEmpty, n)
        }
    }

    func testFormato() {
        XCTAssertEqual(Formato.plata(3_850_000), "$\u{00A0}38.500")
        XCTAssertEqual(Formato.plata(159_050), "$\u{00A0}1.590,50")
        XCTAssertEqual(Formato.distancia(900), "900\u{00A0}m")
        XCTAssertEqual(Formato.distancia(1400), "1,4\u{00A0}km")
        XCTAssertEqual(Formato.estrellas(4.8), "4,8")
        XCTAssertEqual(Formato.numeroTarjeta("4821123456789012"), "4821 1234 5678 9012")
        XCTAssertEqual(CategoriaPantalla.abiertos(3, "pizzerías"), "3 pizzerías abiertas cerca")
        XCTAssertEqual(CategoriaPantalla.abiertos(1, "kioscos"), "Uno abierto cerca")
    }

    // MARK: - La historia y los errores

    /// Muzza $ 14.500 + fugazzeta grande con fainá $ 20.300 + envío $ 1.900 + propina $ 1.800 = $ 38.500; con zas quedan $ 9.700.
    func testLaHistoriaCierra() async throws {
        let e = estadoDeMuestra(carrito: true)
        XCTAssertEqual(e.carrito.subtotal, 3_480_000)
        XCTAssertEqual(e.envio, 190_000)
        XCTAssertEqual(e.totalCarrito, 3_850_000)
        let p = try await e.pagar()
        XCTAssertEqual(p.total, 3_850_000)
        XCTAssertEqual(e.medios.zasSaldo, 970_000)
        XCTAssertTrue(e.carrito.vacio)
        XCTAssertEqual(e.pedidoActivo?.id, p.id)
    }

    func testOpcionesDelPlato() throws {
        let l = DatosDeMuestra.varese()
        let f = try XCTUnwrap(l.producto("fugazzeta"))
        let tam = try XCTUnwrap(f.grupos.first { $0.tipo == .unica })
        let suma = try XCTUnwrap(f.grupos.first { $0.tipo == .extras })
        XCTAssertEqual(tam.opciones[0].precio + suma.opciones[0].precio, 2_030_000)
    }

    func testCobroRechazado() async throws {
        let d = DatosDeMuestra(poquitoSaldo: true, demora: 0)
        let c = Checkout(localID: "varese", items: DatosDeMuestra.itemsVarese, direccionID: "casa", envio: 190_000, propina: 180_000, medio: .zas)
        do {
            _ = try await d.pagar(c)
            XCTFail("tenía que faltar saldo")
        } catch let e as ErrorZum { XCTAssertEqual(e, .sinSaldo(falta: 230_000)) }
        _ = try await d.cargarZas(230_000)
        let p = try await d.pagar(c)
        XCTAssertEqual(p.total, 3_850_000)

        await d.ponerTarjetaRechazada(true)
        var t = c
        t.medio = .tarjeta("visa")
        do {
            _ = try await d.pagar(t)
            XCTFail("la tarjeta tenía que rebotar")
        } catch let e as ErrorZum { XCTAssertEqual(e, .tarjetaRechazada) }
        t.medio = .efectivo
        _ = try await d.pagar(t)
    }

    func testLocalCerradoYCobertura() async throws {
        let d = DatosDeMuestra(demora: 0)
        let c = Checkout(localID: "medialuna", items: [], direccionID: "casa", envio: 0, propina: 0, medio: .efectivo)
        do { _ = try await d.pagar(c); XCTFail("está cerrado") } catch let e as ErrorZum { XCTAssertEqual(e, .localCerrado) }
        do {
            try await d.cobertura(DatosDeMuestra.sugerencias[4])
            XCTFail("Sierra de los Padres está fuera")
        } catch let e as ErrorZum { XCTAssertEqual(e, .sinCobertura(barrio: "Sierra de los Padres", km: 9)) }
        try await d.cobertura(DatosDeMuestra.sugerencias[1])
    }

    func testSinConexion() async throws {
        let d = DatosDeMuestra(demora: 0)
        await d.ponerSinConexion(true)
        do { _ = try await d.panel(); XCTFail("sin conexión tenía que fallar") } catch let e as ErrorZum { XCTAssertEqual(e, .sinConexion) }
        let e = Estado(datos: d, panel: DatosDeMuestra.panelCompleto())
        await e.cargar()
        XCTAssertFalse(e.conectado)
    }

    func testElPedidoAvanza() async throws {
        let d = DatosDeMuestra(demora: 0, ritmo: 0.01)
        let c = Checkout(localID: "varese", items: DatosDeMuestra.itemsVarese, direccionID: "casa", envio: 190_000, propina: 180_000, medio: .zas)
        let p = try await d.pagar(c)
        XCTAssertEqual(p.estado, .confirmado)
        try await Task.sleep(for: .milliseconds(300))
        let q = try await d.pedido(id: p.id)
        XCTAssertEqual(q.estado, .enCamino)
        XCTAssertGreaterThan(q.recorrido, 0)
        let m = try await d.mensajes(pedidoID: p.id)
        XCTAssertFalse(m.isEmpty)
        try await Task.sleep(for: .milliseconds(500))
        let r = try await d.pedido(id: p.id)
        XCTAssertEqual(r.estado, .entregado)
    }

    func testBuscarYGrupo() async throws {
        let d = DatosDeMuestra(demora: 0, ritmo: 0.01)
        let r = try await d.buscar("milanesa")
        XCTAssertGreaterThanOrEqual(r.count, 3)
        let nada = try await d.buscar("zzzz")
        XCTAssertTrue(nada.isEmpty)
        let g = try await d.crearGrupo(localID: "lobo", envioCompartido: true)
        XCTAssertEqual(g.pagaron, 2)
        try await Task.sleep(for: .milliseconds(200))
        let h = try await d.grupo(id: g.id)
        XCTAssertEqual(h.pagaron, 3)
        XCTAssertTrue(h.link.hasPrefix("zum.ar/g/lobo-"))
    }

    func testCarritoDeOtroLocal() {
        let e = estadoDeMuestra(carrito: true)
        let lobo = DatosDeMuestra.lobo()
        e.sumarRapido(lobo.productos[0], de: lobo, origen: "x")
        XCTAssertEqual(e.pendiente?.localID, "lobo")
        XCTAssertEqual(e.carrito.localID, "varese")
        e.agregar(e.pendiente!.item, de: "lobo", reemplazando: true)
        XCTAssertEqual(e.carrito.localID, "lobo")
        XCTAssertEqual(e.carrito.cantidad, 1)
    }

    func testTarjeta() async throws {
        let d = DatosDeMuestra(demora: 0)
        do { _ = try await d.agregarTarjeta(numero: "0000 0000 0000 0000", vence: "12/29", codigo: "123"); XCTFail() }
        catch let e as ErrorZum { XCTAssertEqual(e, .tarjetaInvalida) }
        let t = try await d.agregarTarjeta(numero: "5123 4567 8901 2345", vence: "12/29", codigo: "123")
        XCTAssertEqual(t.marca, .master)
        XCTAssertEqual(t.ultimos, "2345")
    }

    // MARK: - Pantallas

    func testApp() { montar(AppPrincipal()) }
    func testAppCuentaNueva() { montar(AppPrincipal(), nueva: true) }
    func testBienvenida() { montar(BienvenidaPantalla {}) }
    func testNumero() { montar(EntrarConNumero {}) }
    func testUbicacion() { montar(UbicacionPantalla(primera: true) {}) }
    func testSinCobertura() { montar(UbicacionPantalla(primera: true, sinCobertura: true) {}) }
    func testInicio() { montar(InicioPantalla()) }
    func testInicioConPedido() { montar(InicioPantalla(), enCurso: .enCamino) }
    func testInicioNuevo() { montar(InicioPantalla(), nueva: true) }
    func testTour() { montar(TourVista {}) }
    func testTourLetraGrande() { montar(TourVista {}.dynamicTypeSize(.xxLarge)) }

    /// El recorrido se presenta en la raíz (arriba de la barra de pestañas), no adentro de Inicio.
    func testRecorridoEnLaRaiz() {
        let d = UserDefaults.standard
        let antes = d.bool(forKey: "tourVisto")
        defer { d.set(antes, forKey: "tourVisto") }
        d.set(false, forKey: "tourVisto")
        Medidas.recorridoEnLaRaiz = false
        montar(InicioPantalla(), segundos: 1.2)
        XCTAssertFalse(Medidas.recorridoEnLaRaiz, "Inicio no tiene que presentar el recorrido")
        d.set(false, forKey: "tourVisto")
        montar(AppPrincipal(), segundos: 1.2)
        XCTAssertTrue(Medidas.recorridoEnLaRaiz, "AppPrincipal presenta el recorrido sobre las pestañas")
    }

    /// El contenido de cada pestaña termina arriba de la barra: el final del scroll no queda tapado.
    func testContenidoArribaDeLaBarra() {
        Medidas.margenInferior = [:]
        montar(AppPrincipal())
        for p in Pestana.allCases {
            let m = Medidas.margenInferior[p] ?? 0
            XCTAssertGreaterThanOrEqual(m, BarraPestanas.alto, "\(p.nombre): el contenido queda debajo de la barra")
        }
    }
    func testCategoria() { montar(CategoriaPantalla(categoriaID: "pizza")) }
    func testCercanos() { montar(CercanosPantalla()) }
    func testFavoritos() { montar(FavoritosPantalla()) }
    func testFavoritosVacio() { montar(FavoritosPantalla(), nueva: true) }
    func testBuscar() { montar(BuscarPantalla()) }
    func testFiltros() { montar(FiltrosHoja()) }
    func testLocal() { montar(LocalPantalla(localID: "varese"), carrito: true) }
    func testLocalCerrado() { montar(LocalPantalla(localID: "medialuna")) }
    func testPlato() { montar(PlatoPantalla(localID: "varese", productoID: "fugazzeta")) }
    func testPlatoHelado() { montar(PlatoPantalla(localID: "bahia", productoID: "kilo")) }
    func testSuper() { montar(SuperPantalla(localID: "troncos")) }
    func testFarmacia() { montar(FarmaciaPantalla(localID: "mitre")) }
    func testCamara() { montar(CamaraRecetaPantalla(localID: "mitre")) }
    func testRecetaDigital() { montar(RecetaDigitalHoja(localID: "mitre")) }
    func testCarrito() { montar(CarritoFlujo(), carrito: true) }
    func testCarritoVacio() { montar(CarritoFlujo()) }
    func testCobroRechazadoVista() {
        montar(CobroRechazado(error: .sinSaldo(falta: 230_000), total: 3_850_000, alElegir: { _ in }, alCerrar: {}))
        montar(CobroRechazado(error: .tarjetaRechazada, total: 3_850_000, alElegir: { _ in }, alCerrar: {}))
    }
    func testConfirmado() { montar(ConfirmadoVista(pedido: DatosDeMuestra.pedidoEnCurso(.confirmado)), enCurso: .confirmado) }
    func testPreparando() { montar(SeguimientoFlujo(pedidoID: "p-vivo"), enCurso: .preparando) }
    func testEnCamino() { montar(SeguimientoFlujo(pedidoID: "p-vivo"), enCurso: .enCamino) }
    func testLlego() { montar(SeguimientoFlujo(pedidoID: "p-vivo"), enCurso: .llego) }
    func testChat() { montar(ChatPantalla(pedidoID: "p-vivo"), enCurso: .enCamino) }
    func testEntregado() { montar(EntregadoPantalla(pedidoID: "p-vivo"), enCurso: .entregado) }
    func testDetalle() { montar(DetallePedidoHoja(pedidoID: "h-varese")) }
    func testGrupo() { montar(GrupoFlujo(localID: "lobo"), segundos: 0.5) }
    func testPedidos() { montar(PedidosPantalla(), enCurso: .enCamino) }
    func testPedidosVacio() { montar(PedidosPantalla(), nueva: true) }
    func testCuenta() { montar(CuentaPantalla()) }
    func testDirecciones() { montar(DireccionesPantalla()) }
    func testMedios() { montar(MediosPantalla()) }
    func testAgregarTarjeta() { montar(AgregarTarjetaHoja()) }
    func testAyuda() { montar(AyudaPantalla(pedidoID: "h-varese")) }
    func testPersona() { montar(ChatPersonaPantalla(pedidoID: "h-varese")) }
    func testAvisos() { montar(AvisosPantalla()) }
    func testTusDatos() { montar(TusDatosPantalla()) }
    func testProbar() { montar(ProbarEstadosPantalla()) }
    func testNovedades() { montar(NovedadesHoja()) }
    func testLegal() { montar(LegalHoja(titulo: "Privacidad")) }
    func testMapa() {
        montar(ZStack { MapaMdP(); RutaConMoto(puntos: SeguimientoPantalla.ruta, avance: 0.4); PinCasa(); PinMoto(); PinYo(); Burbuja(texto: "Hola") })
    }
}
