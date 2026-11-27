import SwiftUI
import Observation

/// Lo único que leen las pantallas. Le pide todo a `datos` (una llamada detrás de otra, nada de `async let`),
/// guarda el último panel, el carrito y el pedido en curso, y avisa si algo no salió.
@Observable @MainActor
final class Estado {
    private(set) var datos: Datos
    var panel: Panel

    // Carga y conexión
    var cargando = false
    var conectado = true
    var ultimaCarga: Date?

    // Navegación
    var pestana: Pestana = .inicio
    var rutas: [Pestana: [Ruta]] = [:]
    var cubierta: Modal?
    var hoja: Modal?

    // Capas
    var aviso: Aviso?

    // Compra
    var carrito = Carrito()
    var propina: Centavos = 180_000
    var medio: MedioElegido = .zas
    /// El pedido en grupo que se está armando.
    var grupo: Grupo?
    var mensajes: [String: [Mensaje]] = [:]
    var receta: Receta?
    /// Un plato que espera el «sí» para vaciar el carrito de otro local.
    var pendiente: Pendiente?
    var filtrosBusqueda = FiltrosBusqueda()
    private var seguimiento: Task<Void, Never>?

    init(datos: Datos? = nil, panel: Panel? = nil) {
        let d = UserDefaults.standard
        let cuentaNueva = d.bool(forKey: "cuentaNueva")
        self.datos = datos ?? DatosDeMuestra(cuentaNueva: cuentaNueva)
        self.panel = panel ?? (cuentaNueva ? DatosDeMuestra.panelNuevo() : DatosDeMuestra.panelCompleto())
        if !self.panel.medios.zasConectada { medio = .efectivo }
    }

    // MARK: - Lecturas

    var usuario: Usuario { panel.usuario }
    var direccion: Direccion? { panel.direcciones.first { $0.id == panel.direccionID } ?? panel.direcciones.first }
    var medios: Medios { panel.medios }
    var favoritos: [Local] { panel.locales.filter(\.favorito) }
    var cercanos: [Local] { panel.locales.filter { $0.tipo == .comida }.sorted { ($0.abierto ? 0 : 1, $0.metros) < ($1.abierto ? 0 : 1, $1.metros) } }
    var pedidoActivo: Pedido? { panel.pedidos.first { $0.activo } }
    var historial: [Pedido] { panel.pedidos.filter { !$0.activo } }
    var ultimoPedido: Pedido? { historial.first }
    var localDelCarrito: Local? { carrito.localID.flatMap(local) }
    var cuentaNueva: Bool { panel.pedidos.isEmpty }

    func local(_ id: String) -> Local? { panel.locales.first { $0.id == id } }
    func pedido(_ id: String) -> Pedido? { panel.pedidos.first { $0.id == id } }
    func categoria(_ id: String) -> Categoria? { panel.categorias.first { $0.id == id } }
    func locales(de categoria: String) -> [Local] {
        panel.locales.filter { $0.categorias.contains(categoria) }.sorted { ($0.abierto ? 0 : 1, $0.metros) < ($1.abierto ? 0 : 1, $1.metros) }
    }
    func cantidadEnCarrito(_ productoID: String, local: String) -> Int {
        guard carrito.localID == local else { return 0 }
        return carrito.items.filter { $0.productoID == productoID }.reduce(0) { $0 + $1.cantidad }
    }

    /// El envío del carrito (el del local).
    var envio: Centavos { localDelCarrito?.envio ?? 0 }
    var totalCarrito: Centavos { carrito.subtotal + envio + propina }

    // MARK: - Carga

    func cargar() async {
        cargando = true
        defer { cargando = false }
        do {
            panel = try await datos.panel()
            conectado = true
            ultimaCarga = .now
            if pedidoActivo != nil { seguir() }
        } catch {
            conectado = false
        }
    }

    private func recargar() async {
        if let p = try? await datos.panel() { panel = p }
    }

    // MARK: - Navegación

    func ir(_ r: Ruta) {
        Haptico.tocar()
        rutas[pestana, default: []].append(r)
    }

    func ir(_ r: Ruta, en p: Pestana) {
        cerrarModales()
        pestana = p
        rutas[p] = [r]
    }

    func volverAlInicio(_ p: Pestana) { rutas[p] = [] }

    /// Abre un flujo. Si ya hay uno arriba, lo cierra primero.
    func abrir(_ m: Modal) {
        Haptico.tocar()
        if cubierta != nil || hoja != nil {
            cubierta = nil
            hoja = nil
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(450))
                self.mostrar(m)
            }
        } else {
            mostrar(m)
        }
    }

    private func mostrar(_ m: Modal) {
        if m.esHoja { hoja = m } else { cubierta = m }
    }

    func cerrarModales() {
        cubierta = nil
        hoja = nil
    }

    func avisar(_ texto: String, tipo: Aviso.Tipo = .ok) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { aviso = Aviso(texto: texto, tipo: tipo) }
        if tipo == .error { Haptico.error() } else { Haptico.exito() }
        let id = aviso?.id
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.6))
            if self.aviso?.id == id { withAnimation(.easeOut(duration: 0.25)) { self.aviso = nil } }
        }
    }

    func mensaje(_ e: Error) -> String {
        (e as? ErrorZum)?.errorDescription ?? "Algo no salió. No te cobramos nada; probá de nuevo."
    }

    // MARK: - Carrito

    /// Agrega un plato. Si el carrito es de otro local, devuelve false (la pantalla pregunta antes de vaciarlo).
    @discardableResult
    func agregar(_ item: ItemCarrito, de localID: String, reemplazando: Bool = false) -> Bool {
        if let actual = carrito.localID, actual != localID, !carrito.vacio {
            guard reemplazando else { return false }
            carrito = Carrito()
        }
        carrito.localID = localID
        if let i = carrito.items.firstIndex(where: { $0.productoID == item.productoID && $0.detalle == item.detalle && $0.aclaracion == item.aclaracion }) {
            carrito.items[i].cantidad += item.cantidad
        } else {
            carrito.items.append(item)
        }
        Haptico.exito()
        return true
    }

    /// El «+» rápido de las listas: agrega la opción por defecto.
    @discardableResult
    func agregarRapido(_ p: Producto, de l: Local, reemplazando: Bool = false) -> Bool {
        let unica = p.grupos.first { $0.tipo == .unica }?.opciones.first
        let detalle = (p.grupos.count > 0 && unica?.enCarrito != nil) ? unica?.enCarrito : nil
        let item = ItemCarrito(id: UUID().uuidString, productoID: p.id, nombre: p.nombre, foto: p.foto, detalle: detalle,
                               unitario: unica?.precio ?? p.precio, cantidad: 1)
        return agregar(item, de: l.id, reemplazando: reemplazando)
    }

    /// Suma desde una pantalla: si el carrito es de otro local, pregunta antes (ver `confirmarCambioDeLocal`).
    func sumar(_ item: ItemCarrito, de localID: String, origen: String) -> Bool {
        if agregar(item, de: localID) { return true }
        Haptico.aviso()
        pendiente = Pendiente(item: item, localID: localID, origen: origen)
        return false
    }

    func sumarRapido(_ p: Producto, de l: Local, origen: String) {
        let unica = p.grupos.first { $0.tipo == .unica }?.opciones.first
        let item = ItemCarrito(id: UUID().uuidString, productoID: p.id, nombre: p.nombre, foto: p.foto,
                               detalle: p.grupos.isEmpty ? nil : unica?.enCarrito, unitario: unica?.precio ?? p.precio, cantidad: 1)
        _ = sumar(item, de: l.id, origen: origen)
    }

    func cambiar(_ itemID: String, en delta: Int) {
        guard let i = carrito.items.firstIndex(where: { $0.id == itemID }) else { return }
        Haptico.seleccion()
        let n = carrito.items[i].cantidad + delta
        if n <= 0 {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                _ = carrito.items.remove(at: i)
                if carrito.vacio { carrito.localID = nil }
            }
        } else {
            carrito.items[i].cantidad = n
        }
    }

    /// Saca una unidad del último que se agregó de ese producto (el «−» de las góndolas).
    func sacarUno(_ productoID: String) {
        guard let it = carrito.items.last(where: { $0.productoID == productoID }) else { return }
        cambiar(it.id, en: -1)
    }

    func vaciarCarrito() { carrito = Carrito() }

    /// Arma el carrito de un pedido viejo («Repetir»).
    func repetir(_ p: Pedido) {
        guard let l = local(p.localID) else { return }
        guard l.abierto else { avisar(l.nombre + " está cerrado. " + (l.horario ?? ""), tipo: .info); return }
        carrito = Carrito(localID: p.localID, items: p.items.map {
            ItemCarrito(id: UUID().uuidString, productoID: $0.productoID, nombre: $0.nombre, foto: $0.foto, detalle: $0.detalle,
                        aclaracion: $0.aclaracion, unitario: $0.unitario, cantidad: $0.cantidad)
        })
        Haptico.exito()
        abrir(.carrito)
    }

    // MARK: - Pagar

    func checkout(medio m: MedioElegido? = nil) -> Checkout? {
        guard let l = localDelCarrito, let d = direccion else { return nil }
        return Checkout(localID: l.id, items: carrito.items, direccionID: d.id, envio: l.envio, propina: propina, medio: m ?? medio)
    }

    func pagar(con m: MedioElegido? = nil) async throws -> Pedido {
        guard let c = checkout(medio: m) else { throw ErrorZum.localCerrado }
        let p = try await conRed { try await self.datos.pagar(c) }
        await recargar()
        carrito = Carrito()
        seguir()
        return p
    }

    func cargarZas(_ c: Centavos) async throws {
        let s = try await conRed { try await self.datos.cargarZas(c) }
        panel.medios.zasSaldo = s
    }

    func conectarZas() async throws {
        try await conRed { try await self.datos.conectarZas() }
        await recargar()
        medio = .zas
    }

    /// Pregunta por el pedido en curso cada segundo y medio mientras no se entregue (el servidor mandaría push).
    func seguir() {
        seguimiento?.cancel()
        seguimiento = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self, let id = self.pedidoActivo?.id else { return }
                if let p = try? await self.datos.pedido(id: id), let i = self.panel.pedidos.firstIndex(where: { $0.id == id }) {
                    let antes = self.panel.pedidos[i].estado
                    withAnimation(.linear(duration: 1.5)) { self.panel.pedidos[i].recorrido = p.recorrido }
                    if p.estado != antes {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { self.panel.pedidos[i].estado = p.estado }
                        if p.estado == .llego { Haptico.firme() } else { Haptico.exito() }
                    }
                    if p.estado == .entregado { return }
                }
                try? await Task.sleep(for: .milliseconds(1500))
            }
        }
    }

    // MARK: - Pedido

    func cargarMensajes(_ pedidoID: String) async {
        if let m = try? await datos.mensajes(pedidoID: pedidoID) {
            if m.count != mensajes[pedidoID]?.count {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { mensajes[pedidoID] = m }
            }
        }
    }

    func enviar(_ texto: String, pedidoID: String) async {
        let t = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        do {
            let m = try await conRed { try await self.datos.enviar(t, pedidoID: pedidoID) }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { mensajes[pedidoID, default: []].append(m) }
            Haptico.tocar()
        } catch {
            avisar(mensaje(error), tipo: .error)
        }
    }

    func calificar(_ pedidoID: String, comida: Int, reparto: Int, etiquetas: [String], propinaExtra: Centavos, comentario: String) async throws {
        try await conRed {
            try await self.datos.calificar(pedidoID: pedidoID, comida: comida, reparto: reparto, etiquetas: etiquetas,
                                           propinaExtra: propinaExtra, comentario: comentario)
        }
        await recargar()
    }

    func reclamar(_ pedidoID: String, motivo: String) async throws -> String {
        try await conRed { try await self.datos.reclamar(pedidoID: pedidoID, motivo: motivo) }
    }

    // MARK: - Grupo

    func crearGrupo(localID: String, envioCompartido: Bool) async throws {
        let g = try await conRed { try await self.datos.crearGrupo(localID: localID, envioCompartido: envioCompartido) }
        grupo = g
    }

    func actualizarGrupo() async {
        guard let id = grupo?.id, let g = try? await datos.grupo(id: id) else { return }
        if g != grupo { withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { grupo = g } }
    }

    func recordar(_ participanteID: String) async {
        guard let id = grupo?.id else { return }
        do {
            try await conRed { try await self.datos.recordar(participanteID: participanteID, grupoID: id) }
            await actualizarGrupo()
            avisar("Le mandamos un aviso.")
        } catch { avisar(mensaje(error), tipo: .error) }
    }

    /// Sale el pedido del grupo con los que ya pagaron (la parte de cada uno ya está cobrada).
    func pedirGrupo() async throws -> Pedido {
        guard let g = grupo, let l = local(g.localID), let d = direccion else { throw ErrorZum.localCerrado }
        let items = g.participantes.filter { $0.estado == .pago }.map {
            ItemCarrito(id: UUID().uuidString, productoID: $0.id, nombre: $0.nombre == "Vos" ? "Tu parte" : "Parte de " + $0.nombre,
                        foto: "plato-burger", detalle: $0.detalle, unitario: $0.monto ?? 0, cantidad: 1)
        }
        let envioTotal = g.envioCompartido ? l.envio : 0
        let c = Checkout(localID: l.id, items: items, direccionID: d.id, envio: envioTotal, propina: 0, medio: .efectivo, enGrupo: true)
        let p = try await conRed { try await self.datos.pagar(c) }
        await recargar()
        grupo = nil
        seguir()
        return p
    }

    // MARK: - Direcciones

    func probarCobertura(_ d: Direccion) async throws {
        try await conRed { try await self.datos.cobertura(d) }
    }

    func guardarDireccion(_ d: Direccion) async throws {
        _ = try await conRed { try await self.datos.guardarDireccion(d) }
        await recargar()
    }

    func elegirDireccion(_ id: String) async {
        let antes = panel.direccionID
        panel.direccionID = id
        Haptico.seleccion()
        do { try await conRed { try await self.datos.elegirDireccion(id: id) } } catch {
            panel.direccionID = antes
            avisar(mensaje(error), tipo: .error)
        }
    }

    func borrarDireccion(_ id: String) async {
        do {
            try await conRed { try await self.datos.borrarDireccion(id: id) }
            await recargar()
            avisar("Borramos la dirección.")
        } catch { avisar(mensaje(error), tipo: .error) }
    }

    func avisarCobertura(_ si: Bool) async {
        panel.avisarCobertura = si
        do { try await conRed { try await self.datos.avisarCobertura(si) } } catch {
            panel.avisarCobertura = !si
            avisar(mensaje(error), tipo: .error)
        }
    }

    // MARK: - Favoritos, medios, avisos

    func favorito(_ localID: String) async {
        guard let i = panel.locales.firstIndex(where: { $0.id == localID }) else { return }
        let nuevo = !panel.locales[i].favorito
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { panel.locales[i].favorito = nuevo }
        Haptico.firme()
        do { try await conRed { try await self.datos.favorito(localID: localID, nuevo) } } catch {
            panel.locales[i].favorito = !nuevo
            avisar(mensaje(error), tipo: .error)
        }
    }

    func agregarTarjeta(numero: String, vence: String, codigo: String) async throws {
        _ = try await conRed { try await self.datos.agregarTarjeta(numero: numero, vence: vence, codigo: codigo) }
        await recargar()
    }

    func guardarMedios(efectivo: Bool? = nil, principal: String? = nil) async {
        let antes = panel.medios
        if let e = efectivo { panel.medios.efectivo = e }
        if let p = principal { for i in panel.medios.tarjetas.indices { panel.medios.tarjetas[i].principal = panel.medios.tarjetas[i].id == p } }
        let m = panel.medios
        do { try await conRed { try await self.datos.guardarMedios(efectivo: m.efectivo, principalID: principal) } } catch {
            panel.medios = antes
            avisar(mensaje(error), tipo: .error)
        }
    }

    func guardarAvisos(estado e: Bool, promos: Bool) async {
        let antes = (panel.avisoEstado, panel.avisoPromos)
        panel.avisoEstado = e
        panel.avisoPromos = promos
        do { try await conRed { try await self.datos.guardarAvisos(estado: e, promos: promos) } } catch {
            panel.avisoEstado = antes.0
            panel.avisoPromos = antes.1
            avisar(mensaje(error), tipo: .error)
        }
    }

    // MARK: - Farmacia

    func subirReceta(localID: String) async throws {
        let r = try await conRed { try await self.datos.subirReceta(localID: localID) }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { receta = r }
    }

    func actualizarReceta() async {
        guard let id = receta?.id, let r = try? await datos.receta(id: id), r != receta else { return }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { receta = r }
        if r.estado == .lista { Haptico.exito() }
    }

    // MARK: - Modo de prueba (Cuenta › Probar estados)

    /// Vuelve a la cuenta de muestra completa o a la recién abierta (sólo con DatosDeMuestra).
    func reiniciar(cuentaNueva: Bool, poquitoSaldo: Bool = false, pedidoEnCurso: EstadoPedido? = nil) async {
        guard datos is DatosDeMuestra else { return }
        UserDefaults.standard.set(cuentaNueva, forKey: "cuentaNueva")
        seguimiento?.cancel()
        datos = DatosDeMuestra(cuentaNueva: cuentaNueva, poquitoSaldo: poquitoSaldo, pedidoEnCurso: pedidoEnCurso, avanza: true)
        panel = cuentaNueva ? DatosDeMuestra.panelNuevo() : DatosDeMuestra.panelCompleto()
        carrito = Carrito()
        grupo = nil
        receta = nil
        mensajes = [:]
        medio = cuentaNueva ? .efectivo : .zas
        rutas = [:]
        pestana = .inicio
        await cargar()
    }

    func simularSinConexion(_ v: Bool) async {
        if let d = datos as? DatosDeMuestra { await d.ponerSinConexion(v) }
        conectado = !v
    }

    func simularTarjetaRechazada(_ v: Bool) async {
        if let d = datos as? DatosDeMuestra { await d.ponerTarjetaRechazada(v) }
    }

    func simularSaldo(_ c: Centavos) async {
        if let d = datos as? DatosDeMuestra { await d.ponerSaldo(c) }
        panel.medios.zasSaldo = c
    }

    private func conRed<T>(_ f: @escaping () async throws -> T) async throws -> T {
        do {
            let r = try await f()
            conectado = true
            return r
        } catch ErrorZum.sinConexion {
            conectado = false
            throw ErrorZum.sinConexion
        }
    }
}

enum Haptico {
    static func tocar() { UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.7) }
    static func firme() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func exito() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
    static func aviso() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
    static func seleccion() { UISelectionFeedbackGenerator().selectionChanged() }
}

struct Pendiente: Identifiable {
    let id = UUID()
    var item: ItemCarrito
    var localID: String
    var origen: String
}

/// Los filtros de la búsqueda (c06).
struct FiltrosBusqueda: Hashable {
    var precioMaximo: Centavos? = 1_800_000
    var abierto = true
    var envioGratis = false
    var rapido = false
    enum Orden: String, CaseIterable { case relevancia = "Lo más pedido", cerca = "Más cerca", barato = "Más barato" }
    var orden: Orden = .relevancia

    var cuantos: Int { (precioMaximo != nil ? 1 : 0) + (abierto ? 1 : 0) + (envioGratis ? 1 : 0) + (rapido ? 1 : 0) }
}

extension View {
    /// Pregunta si vaciar el carrito de otro local para sumar este plato.
    func confirmarCambioDeLocal(_ origen: String, alSumar: @escaping () -> Void = {}) -> some View {
        modifier(ConfirmarCambio(origen: origen, alSumar: alSumar))
    }
}

struct ConfirmarCambio: ViewModifier {
    static func texto(_ otro: String, _ nuevo: String) -> String {
        let a: String = "Tu pedido es de " + otro
        let b: String = ". Si sumás algo de " + nuevo + ", se vacía."
        return a + b
    }
    let origen: String
    let alSumar: () -> Void
    @Environment(Estado.self) private var estado

    func body(content: Content) -> some View {
        let visible = Binding(get: { estado.pendiente?.origen == origen }, set: { if !$0 { estado.pendiente = nil } })
        let otro = estado.localDelCarrito?.nombre ?? "otro local"
        let nuevo = estado.pendiente.flatMap { estado.local($0.localID)?.nombre } ?? "este local"
        content.alert("¿Empezamos un pedido nuevo?", isPresented: visible) {
            Button("Vaciar y sumar") {
                if let p = estado.pendiente { estado.agregar(p.item, de: p.localID, reemplazando: true); alSumar() }
                estado.pendiente = nil
            }
            Button("Dejar como está", role: .cancel) { estado.pendiente = nil }
        } message: {
            Text(Self.texto(otro, nuevo))
        }
    }
}
