import Foundation

/// Datos de muestra en memoria (los de las pantallas del diseño: Ana, Alberti 2450, Horno Varese, Matías).
/// Simula la demora de la red, los errores (sin saldo en zas, tarjeta rechazada, sin cobertura, sin conexión)
/// y el avance del pedido: confirmado → en el horno → en camino (la moto recorre la ruta) → llegó → entregado.
actor DatosDeMuestra: Datos {
    private var p: Panel
    private var secuencia = 0
    /// Cuándo se pagó cada pedido que avanza solo (los congelados para capturas no están acá).
    private var inicios: [String: Date] = [:]
    private var chats: [String: [Mensaje]] = [:]
    private var respuestas: [String: [Mensaje]] = [:]
    private var grupos: [String: (grupo: Grupo, creado: Date)] = [:]
    private var recetasInicio: [String: Date] = [:]

    // Modo de prueba (Cuenta › Probar estados)
    var sinConexion = false
    var tarjetaRechazada = false
    /// Demora simulada de la red (los tests la ponen en 0).
    let demora: Double
    /// Cuánto dura cada etapa del pedido (los tests la aceleran).
    let ritmo: Double

    init(cuentaNueva: Bool = false, poquitoSaldo: Bool = false, demora: Double = 0.6, ritmo: Double = 1,
         pedidoEnCurso: EstadoPedido? = nil, avanza: Bool = false) {
        var panel = cuentaNueva ? Self.panelNuevo() : Self.panelCompleto()
        if poquitoSaldo { panel.medios.zasSaldo = 3_620_000 }
        if let e = pedidoEnCurso { panel.pedidos.insert(Self.pedidoEnCurso(e), at: 0) }
        p = panel
        self.demora = demora
        self.ritmo = ritmo
        // Desde «Probar estados» el pedido sigue avanzando solo; en capturas queda quieto.
        if avanza, let e = pedidoEnCurso, e < .entregado {
            let ya: Double = e == .enCamino ? 17 : e == .llego ? 47 : e == .preparando ? 7 : 0
            inicios["p-vivo"] = Date.now.addingTimeInterval(-ya * ritmo)
        }
    }

    func ponerSinConexion(_ v: Bool) { sinConexion = v }
    func ponerTarjetaRechazada(_ v: Bool) { tarjetaRechazada = v }
    func ponerSaldo(_ c: Centavos) { p.medios.zasSaldo = c }

    // MARK: - Panel

    func panel() async throws -> Panel {
        try await red(0.35)
        for id in inicios.keys { avanzar(id) }
        return p
    }

    func buscar(_ texto: String) async throws -> [Resultado] {
        try await red(0.45)
        let t = Self.normal(texto)
        guard t.count >= 2 else { return [] }
        var r: [Resultado] = []
        for l in p.locales where l.abierto {
            for pr in l.productos where !pr.sinStock && !pr.conReceta {
                let enNombre = Self.normal(pr.nombre).contains(t)
                let enDesc = Self.normal(pr.descripcion).contains(t)
                let enLocal = Self.normal(l.rubro).contains(t) || Self.normal(l.nombre).contains(t)
                if enNombre || enDesc || enLocal { r.append(Resultado(localID: l.id, producto: pr)) }
            }
        }
        return r
    }

    // MARK: - Direcciones

    func cobertura(_ d: Direccion) async throws {
        try await red(0.6)
        if !d.cobertura { throw ErrorZum.sinCobertura(barrio: d.barrio, km: 9) }
    }

    func guardarDireccion(_ d: Direccion) async throws -> Direccion {
        try await red(0.5)
        if !d.cobertura { throw ErrorZum.sinCobertura(barrio: d.barrio, km: 9) }
        if let i = p.direcciones.firstIndex(where: { $0.id == d.id }) {
            p.direcciones[i] = d
            return d
        }
        var n = d
        if n.id.isEmpty { n = Direccion(id: nuevoID("d"), nombre: d.nombre, calle: d.calle, piso: d.piso, barrio: d.barrio,
                                         indicaciones: d.indicaciones, icono: d.icono, cobertura: d.cobertura) }
        p.direcciones.append(n)
        p.direccionID = n.id
        return n
    }

    func borrarDireccion(id: String) async throws {
        try await red(0.4)
        p.direcciones.removeAll { $0.id == id }
        if p.direccionID == id { p.direccionID = p.direcciones.first?.id }
    }

    func elegirDireccion(id: String) async throws {
        try await red(0.2)
        p.direccionID = id
    }

    func avisarCobertura(_ si: Bool) async throws {
        try await red(0.3)
        p.avisarCobertura = si
    }

    func favorito(localID: String, _ si: Bool) async throws {
        try await red(0.3)
        if let i = p.locales.firstIndex(where: { $0.id == localID }) { p.locales[i].favorito = si }
    }

    // MARK: - Pagar

    func pagar(_ c: Checkout) async throws -> Pedido {
        try await red(1.1)
        guard let local = p.locales.first(where: { $0.id == c.localID }) else { throw ErrorZum.localCerrado }
        if !local.abierto { throw ErrorZum.localCerrado }
        switch c.medio {
        case .zas:
            if !p.medios.zasConectada { throw ErrorZum.zasDesconectada }
            if p.medios.zasSaldo < c.total { throw ErrorZum.sinSaldo(falta: c.total - p.medios.zasSaldo) }
            p.medios.zasSaldo -= c.total
        case .tarjeta:
            if tarjetaRechazada { throw ErrorZum.tarjetaRechazada }
        case .efectivo:
            break
        }
        let ahora = Date.now
        let numero = String(4821 + secuencia * 37)
        let ped = Pedido(id: nuevoID("p"), numero: numero, localID: c.localID, items: c.items, envio: c.envio, propina: c.propina,
                         medio: c.medio, fecha: ahora, llegaDesde: ahora.addingTimeInterval(31 * 60),
                         llegaHasta: ahora.addingTimeInterval(41 * 60), estado: .confirmado,
                         repartidor: Self.matias, direccion: direccionActual?.linea ?? "", enGrupo: c.enGrupo)
        p.pedidos.insert(ped, at: 0)
        inicios[ped.id] = ahora
        return ped
    }

    func cargarZas(_ c: Centavos) async throws -> Centavos {
        try await red(0.9)
        p.medios.zasSaldo += c
        return p.medios.zasSaldo
    }

    func conectarZas() async throws {
        try await red(0.9)
        p.medios.zasConectada = true
        if p.medios.zasSaldo == 0 { p.medios.zasSaldo = 4_820_000 }
    }

    // MARK: - Seguimiento

    func pedido(id: String) async throws -> Pedido {
        try await red(0.15)
        avanzar(id)
        guard let x = p.pedidos.first(where: { $0.id == id }) else { throw ErrorZum.localCerrado }
        return x
    }

    /// Etapas: 0–6 s confirmado, 6–16 en el horno, 16–46 en camino, 46–64 llegó, después entregado.
    private func avanzar(_ id: String) {
        guard let inicio = inicios[id], let i = p.pedidos.firstIndex(where: { $0.id == id }) else { return }
        let t = Date.now.timeIntervalSince(inicio) / ritmo
        let estado: EstadoPedido
        var recorrido = 0.0
        switch t {
        case ..<6: estado = .confirmado
        case ..<16: estado = .preparando
        case ..<46: estado = .enCamino; recorrido = (t - 16) / 30
        case ..<64: estado = .llego; recorrido = 1
        default: estado = .entregado; recorrido = 1
        }
        let antes = p.pedidos[i].estado
        p.pedidos[i].estado = estado
        p.pedidos[i].recorrido = min(1, max(0, recorrido))
        if estado >= .enCamino && antes < .enCamino { sembrarChat(id, retiro: inicio.addingTimeInterval(16 * ritmo)) }
        if estado == .entregado { inicios[id] = nil }
    }

    private func sembrarChat(_ id: String, retiro: Date) {
        guard chats[id] == nil else { return }
        chats[id] = Self.chatInicial(retiro: retiro)
    }

    func mensajes(pedidoID: String) async throws -> [Mensaje] {
        try await red(0.15)
        avanzar(pedidoID)
        if chats[pedidoID] == nil, let x = p.pedidos.first(where: { $0.id == pedidoID }), x.estado >= .enCamino {
            chats[pedidoID] = Self.chatInicial(retiro: Date.now.addingTimeInterval(-8 * 60))
        }
        let ahora = Date.now
        let listas = (respuestas[pedidoID] ?? []).filter { $0.hora <= ahora }
        if !listas.isEmpty {
            chats[pedidoID, default: []].append(contentsOf: listas)
            respuestas[pedidoID]?.removeAll { $0.hora <= ahora }
        }
        return chats[pedidoID] ?? []
    }

    func enviar(_ texto: String, pedidoID: String) async throws -> Mensaje {
        try await red(0.4)
        let m = Mensaje(id: nuevoID("m"), deMi: true, texto: texto, hora: .now)
        chats[pedidoID, default: []].append(m)
        let t = Self.normal(texto)
        let r: String
        if t.contains("gracias") { r = "¡De nada! Que lo disfruten." }
        else if t.contains("porteria") || t.contains("portería") { r = "Perfecto, se lo dejo al encargado." }
        else if t.contains("bajo") { r = "Dale, te espero abajo." }
        else { r = "Dale, ya estoy cerca." }
        let respuesta = Mensaje(id: nuevoID("m"), deMi: false, texto: r, hora: Date.now.addingTimeInterval(2.2 * max(ritmo, 0.01)))
        respuestas[pedidoID, default: []].append(respuesta)
        return m
    }

    func calificar(pedidoID: String, comida: Int, reparto: Int, etiquetas: [String], propinaExtra: Centavos, comentario: String) async throws {
        try await red(0.8)
        guard comida > 0 || reparto > 0 else { return }
        if let i = p.pedidos.firstIndex(where: { $0.id == pedidoID }) {
            p.pedidos[i].calificado = true
            p.pedidos[i].propina += propinaExtra
            if propinaExtra > 0, p.pedidos[i].medio == .zas { p.medios.zasSaldo -= propinaExtra }
        }
    }

    func reclamar(pedidoID: String, motivo: String) async throws -> String {
        try await red(0.9)
        secuencia += 1
        return "Z-" + String(30_412 + secuencia)
    }

    // MARK: - Pedir en grupo

    func crearGrupo(localID: String, envioCompartido: Bool) async throws -> Grupo {
        try await red(0.7)
        let id = nuevoID("g")
        let cod = ["7KQ2", "M4XD", "R8TP", "B2NV"][secuencia % 4]
        let corto = p.locales.first { $0.id == localID }?.corto.lowercased().replacingOccurrences(of: " ", with: "") ?? "zum"
        let g = Grupo(id: id, localID: localID, link: "zum.ar/g/" + corto + "-" + cod, cierra: Date.now.addingTimeInterval(16 * 60),
                      envioCompartido: envioCompartido, participantes: Self.participantes)
        grupos[id] = (g, .now)
        return g
    }

    func grupo(id: String) async throws -> Grupo {
        try await red(0.15)
        guard var x = grupos[id] else { throw ErrorZum.localCerrado }
        let t = Date.now.timeIntervalSince(x.creado) / ritmo
        if t > 9, let i = x.grupo.participantes.firstIndex(where: { $0.nombre == "Sofi" }) {
            x.grupo.participantes[i].estado = .pago
            x.grupo.participantes[i].detalle = "Veggie con papas"
        }
        if t > 16, let i = x.grupo.participantes.firstIndex(where: { $0.nombre == "Juli" }), x.grupo.participantes[i].estado == .sinAbrir {
            x.grupo.participantes[i].estado = .eligiendo
            x.grupo.participantes[i].detalle = "Está eligiendo…"
        }
        grupos[id] = x
        return x.grupo
    }

    func recordar(participanteID: String, grupoID: String) async throws {
        try await red(0.5)
        if let i = grupos[grupoID]?.grupo.participantes.firstIndex(where: { $0.id == participanteID }) {
            grupos[grupoID]?.grupo.participantes[i].recordado = true
        }
    }

    // MARK: - Farmacia

    func subirReceta(localID: String) async throws -> Receta {
        try await red(1.2)
        let r = Receta(id: nuevoID("r"), fecha: .now, estado: .revision, farmaceutica: "Laura")
        p.recetas.insert(r, at: 0)
        recetasInicio[r.id] = .now
        return r
    }

    func receta(id: String) async throws -> Receta {
        try await red(0.15)
        guard let i = p.recetas.firstIndex(where: { $0.id == id }) else { throw ErrorZum.localCerrado }
        if let ini = recetasInicio[id], Date.now.timeIntervalSince(ini) / ritmo > 9 {
            p.recetas[i].estado = .lista
            p.recetas[i].precio = 1_260_000
            p.recetas[i].remedio = "Amoxicilina 500 mg · 16 comprimidos"
            recetasInicio[id] = nil
        }
        return p.recetas[i]
    }

    // MARK: - Medios y avisos

    func agregarTarjeta(numero: String, vence: String, codigo: String) async throws -> Tarjeta {
        try await red(1)
        let d = Formato.digitos(numero)
        let v = Formato.digitos(vence)
        guard d.count == 16, v.count == 4, (3...4).contains(codigo.count), !d.hasPrefix("0000") else { throw ErrorZum.tarjetaInvalida }
        let marca: Tarjeta.Marca = d.hasPrefix("4") ? .visa : d.hasPrefix("5") ? .master : .debito
        let t = Tarjeta(id: nuevoID("t"), marca: marca, ultimos: String(d.suffix(4)),
                        vence: String(v.prefix(2)) + "/" + String(v.suffix(2)), principal: p.medios.tarjetas.isEmpty)
        p.medios.tarjetas.append(t)
        return t
    }

    func guardarMedios(efectivo: Bool, principalID: String?) async throws {
        try await red(0.4)
        p.medios.efectivo = efectivo
        if let id = principalID {
            for i in p.medios.tarjetas.indices { p.medios.tarjetas[i].principal = p.medios.tarjetas[i].id == id }
        }
    }

    func guardarAvisos(estado: Bool, promos: Bool) async throws {
        try await red(0.3)
        p.avisoEstado = estado
        p.avisoPromos = promos
    }

    // MARK: - Ayudas

    private var direccionActual: Direccion? { p.direcciones.first { $0.id == p.direccionID } }

    private func red(_ s: Double) async throws {
        if demora > 0 { try? await Task.sleep(for: .seconds(s * demora)) }
        if sinConexion { throw ErrorZum.sinConexion }
    }

    private func nuevoID(_ prefijo: String) -> String {
        secuencia += 1
        return prefijo + "-" + String(secuencia)
    }

    static func normal(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_AR"))
            .trimmingCharacters(in: .whitespaces)
    }
}
