import SwiftUI

/// c09 → c10 · El carrito (con «Hoy pagás», propina y zas / tarjeta / efectivo), el cobro rechazado (c26) y el confirmado.
struct CarritoFlujo: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var confirmado: Pedido?
    @State private var pagando = false
    @State private var rechazo: ErrorZum?
    @State private var otraPropina = false
    @State private var textoPropina = ""
    @State private var elegirDireccion = false

    var body: some View {
        ZStack {
            if let p = confirmado {
                ConfirmadoVista(pedido: p).transition(.opacity.combined(with: .scale(scale: 1.02)))
            } else {
                carrito.transition(.opacity)
            }
            if let r = rechazo {
                Color.choco.opacity(0.42).ignoresSafeArea().onTapGesture { withAnimation { rechazo = nil } }.transition(.opacity)
                VStack { Spacer(); CobroRechazado(error: r, total: estado.totalCarrito, alElegir: reintentar) { withAnimation { rechazo = nil } } }
                    .transition(.move(edge: .bottom))
                    .zIndex(2)
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.88), value: rechazo)
        .animation(.easeInOut(duration: 0.4), value: confirmado?.id)
        .background(Color.fondo)
        .sheet(isPresented: $elegirDireccion) {
            ElegirDireccionHoja().presentationDetents([.medium]).presentationCornerRadius(28).presentationBackground(Color.fondo)
        }
        .alert("¿Cuánta propina?", isPresented: $otraPropina) {
            TextField("Ej.: 2500", text: $textoPropina).keyboardType(.numberPad)
            Button("Listo") {
                if let n = Int(Formato.digitos(textoPropina)) { withAnimation { estado.propina = min(n, 50_000) * 100 } }
            }
            Button("Cancelar", role: .cancel) {}
        } message: { Text("Va entera para quien reparte.") }
        .task {
            if Arranque.pantalla == "confirmado", let p = estado.pedido("p-vivo") { confirmado = p }
            if Arranque.pantalla == "error-pago" {
                try? await Task.sleep(for: .milliseconds(500))
                pagar()
            }
        }
    }

    // MARK: - Carrito

    @ViewBuilder private var carrito: some View {
        if let l = estado.localDelCarrito, !estado.carrito.vacio {
            VStack(spacing: 0) {
                Cabecera(titulo: "Tu pedido · " + l.nombre, atras: { cerrar() }) {
                    Redondo("grupo", etiqueta: "Pedir en grupo") { estado.abrir(.grupo(l.id)) }
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        items(l)
                        entrega.padding(.top, 4)
                        propina.padding(.top, 14)
                        medios.padding(.top, 14)
                        ticket(l).padding(.top, 14)
                    }
                    .padding(.horizontal, 20).padding(.bottom, 20)
                }
                // El pie reserva su lugar: el scroll llega hasta el final del resumen por encima de «Hoy pagás».
                .safeAreaInset(edge: .bottom, spacing: 0) { pie }
            }
        } else {
            VStack(spacing: 0) {
                Cabecera(titulo: "Tu pedido", atras: { cerrar() })
                Spacer()
                Vacio(titulo: "Tu pedido está vacío", texto: "Sumá algo de un local y aparece acá.", icono: "bolsa", accion: "Ver locales cerca") {
                    cerrar()
                    estado.ir(.cercanos, en: .inicio)
                }
                Spacer()
            }
        }
    }

    private func items(_ l: Local) -> some View {
        VStack(spacing: 0) {
            ForEach(estado.carrito.items) { it in
                HStack(spacing: 12) {
                    Foto(nombre: it.foto).frame(width: 52, height: 52).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(it.nombre).font(.txt(15, 800)).foregroundStyle(Color.texto).lineLimit(1)
                        Text([it.detalle, it.aclaracion.map { "«" + $0 + "»" }, Formato.plata(it.unitario)].compactMap { $0 }.joined(separator: " · "))
                            .font(.txt(13)).foregroundStyle(Color.sec).lineLimit(2)
                    }
                    Spacer(minLength: 4)
                    Cantidad(valor: it.cantidad, chico: true) { estado.cambiar(it.id, en: $0) }
                }
                .padding(.vertical, 10)
                .transition(.asymmetric(insertion: .opacity, removal: .move(edge: .leading).combined(with: .opacity)))
                Separador()
            }
            Button {
                cerrar()
                if estado.rutas[estado.pestana]?.last != .local(l.id) { estado.ir(.local(l.id)) }
            } label: {
                HStack(spacing: 8) {
                    Icono("mas", tamano: 18, trazo: 2.2)
                    Text("Sumar algo más de " + l.corto).font(.txt(14.5, 800))
                    Spacer()
                }
                .foregroundStyle(Color.tomateTexto).frame(minHeight: 48)
            }
            .buttonStyle(Presionable(escala: 0.99))
        }
    }

    private var entrega: some View {
        Button { elegirDireccion = true } label: {
            HStack(spacing: 12) {
                Ico("casa", tono: .rojo)
                VStack(alignment: .leading, spacing: 1) {
                    Text(estado.direccion?.linea ?? "Elegí una dirección").font(.txt(15, 800)).foregroundStyle(Color.texto)
                    Text("Llega entre las " + Fecha.hora(.now.addingTimeInterval(31 * 60)) + " y las " + Fecha.hora(.now.addingTimeInterval(41 * 60)))
                        .font(.txt(13)).foregroundStyle(Color.sec)
                }
                Spacer()
                Icono("sig", tamano: 20).foregroundStyle(Color.sec)
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .caja()
        }
        .buttonStyle(Presionable(escala: 0.99))
        .accessibilityLabel("Entrega en \(estado.direccion?.linea ?? ""). Cambiar")
    }

    private var propina: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Propina para quien reparte").font(.tit(16)).foregroundStyle(Color.texto)
                Spacer()
                Text("Va entera, siempre").font(.txt(12.5, 700)).foregroundStyle(Color.ok)
            }
            HStack(spacing: 8) {
                opcionPropina("Nada", 0)
                opcionPropina(Formato.plata(100_000), 100_000)
                opcionPropina(Formato.plata(180_000), 180_000)
                let otra = ![0, 100_000, 180_000].contains(estado.propina)
                Button { textoPropina = ""; otraPropina = true } label: {
                    VStack(spacing: 0) {
                        Text(otra ? Formato.plata(estado.propina) : "Otra").font(.txt(15, 800))
                        if otra { Text("editar").font(.txtFijo(11, 700)).opacity(0.8) }
                    }
                }
                .buttonStyle(BotonOpcion(on: otra))
            }
        }
    }

    private func opcionPropina(_ t: String, _ c: Centavos) -> some View {
        Button {
            Haptico.seleccion()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { estado.propina = c }
        } label: { Text(t).font(.txt(15, 800)).lineLimit(1).minimumScaleFactor(0.8) }
        .buttonStyle(BotonOpcion(on: estado.propina == c))
    }

    private var medios: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Pagás con").font(.tit(16)).foregroundStyle(Color.texto)
            // Tres tarjetas iguales si entran enteras; si no (iPhone chico, letra grande), una lista de filas.
            ViewThatFits(in: .horizontal) {
                FilaIgual(espacio: 8) { opcionesMedio(fila: false) }
                VStack(spacing: 8) { opcionesMedio(fila: true) }
            }
        }
    }

    @ViewBuilder private func opcionesMedio(fila: Bool) -> some View {
        OpcionMedio(titulo: "zas", bajada: estado.medios.zasConectada ? "Saldo " + Formato.plata(estado.medios.zasSaldo) : "Conectar",
                    on: esMedio(.zas), fila: fila) { elegir(.zas) } icono: { LogoZas(tamano: 22) }
        OpcionMedio(titulo: "Tarjeta", bajada: estado.medios.principal?.corto ?? "Agregar",
                    on: esMedio(.tarjeta("")), fila: fila) { elegir(.tarjeta(estado.medios.principal?.id ?? "")) } icono: { Icono("tarjeta", tamano: 22) }
        OpcionMedio(titulo: "Efectivo", bajada: "Al recibir", on: esMedio(.efectivo), fila: fila) { elegir(.efectivo) } icono: { Icono("billete", tamano: 22) }
    }

    private func esMedio(_ m: MedioElegido) -> Bool {
        switch (m, estado.medio) {
        case (.zas, .zas), (.efectivo, .efectivo), (.tarjeta, .tarjeta): return true
        default: return false
        }
    }

    private func elegir(_ m: MedioElegido) {
        Haptico.seleccion()
        if case .zas = m, !estado.medios.zasConectada {
            Task { @MainActor in
                do { try await estado.conectarZas(); estado.avisar("Listo, zas quedó conectada.") } catch { estado.avisar(estado.mensaje(error), tipo: .error) }
            }
            return
        }
        if case .tarjeta = m, estado.medios.tarjetas.isEmpty { estado.abrir(.agregarTarjeta); return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { estado.medio = m }
    }

    private func ticket(_ l: Local) -> some View {
        Ticket(lineas: [
            ("Productos, a precio de mostrador", Formato.plata(estado.carrito.subtotal), false),
            ("Envío", l.envioGratis ? "Gratis" : Formato.plata(l.envio), l.envioGratis),
            ("Propina", Formato.plata(estado.propina), false),
            ("Cargo de servicio", Formato.plata(0), true),
        ])
    }

    private var textoBoton: String {
        let t = Formato.plata(estado.totalCarrito)
        switch estado.medio {
        case .zas: return "Pagar " + t + " con zas"
        case .tarjeta: return "Pagar " + t + " con tarjeta"
        case .efectivo: return "Pedir y pagar " + t + " al recibir"
        }
    }

    private var pie: some View {
        VStack(spacing: 12) {
            HoyPagas(aclaracion: estado.medio == .efectivo ? "En efectivo, cuando te lo entregan" : "Se cobra cuando el local lo acepta",
                     total: estado.totalCarrito)
            Button { pagar() } label: {
                if pagando {
                    HStack(spacing: 10) { ProgressView().tint(.white); Text("Cobrando…") }
                } else { Text(textoBoton) }
            }
            .buttonStyle(.principal)
            .disabled(pagando || estado.direccion == nil)
        }
        .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 10)
        .background(Color.papel.ignoresSafeArea(edges: .bottom).shadow(color: Color.sombra.opacity(0.12), radius: 14, y: -8))
        .overlay(alignment: .top) { Separador() }
    }

    // MARK: - Pagar

    private func pagar(con m: MedioElegido? = nil) {
        guard !pagando else { return }
        pagando = true
        Haptico.firme()
        Task { @MainActor in
            defer { pagando = false }
            do {
                let p = try await estado.pagar(con: m)
                Haptico.exito()
                withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { rechazo = nil; confirmado = p }
            } catch let e as ErrorZum {
                switch e {
                case .sinSaldo, .tarjetaRechazada:
                    Haptico.error()
                    withAnimation { rechazo = e }
                default:
                    estado.avisar(estado.mensaje(e), tipo: .error)
                }
            } catch {
                estado.avisar(estado.mensaje(error), tipo: .error)
            }
        }
    }

    private func reintentar(_ opcion: CobroRechazado.Opcion) {
        switch opcion {
        case .cargar(let c):
            pagando = true
            Task { @MainActor in
                do {
                    try await estado.cargarZas(c)
                    pagando = false
                    estado.medio = .zas
                    pagar(con: .zas)
                } catch {
                    pagando = false
                    estado.avisar(estado.mensaje(error), tipo: .error)
                }
            }
        case .medio(let m):
            estado.medio = m
            pagar(con: m)
        }
    }
}

/// Botón de opción (.prop span): papel con filo; elegido, chocolate.
struct BotonOpcion: ButtonStyle {
    var on: Bool
    var alto: CGFloat = 46
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(on ? Color.sobreTinta : Color.texto)
            .frame(maxWidth: .infinity).frame(height: alto)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(on ? Color.tinta : Color.papel))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(on ? Color.clear : Color.linea, lineWidth: 1.5))
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
            .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// c26 · zas no pudo cobrar: qué faltó, la calma («no te cobramos nada») y tres maneras de seguir.
struct CobroRechazado: View {
    enum Opcion: Equatable { case cargar(Centavos), medio(MedioElegido) }
    let error: ErrorZum
    let total: Centavos
    let alElegir: (Opcion) -> Void
    let alCerrar: () -> Void
    @Environment(Estado.self) private var estado
    @State private var elegida = 0

    private var opciones: [(Opcion, String, String, String?)] {
        let visa = estado.medios.principal
        switch error {
        case .sinSaldo(let falta):
            var o: [(Opcion, String, String, String?)] = [(.cargar(falta), "Cargar " + Formato.plata(falta) + " en zas", "Por transferencia, al instante", nil)]
            if let v = visa { o.append((.medio(.tarjeta(v.id)), "Pagar con " + v.corto, "Mismo total, " + Formato.plata(total), "tarjeta")) }
            o.append((.medio(.efectivo), "Pagar en efectivo", "Al recibirlo", "billete"))
            return o
        default:
            var o: [(Opcion, String, String, String?)] = []
            if estado.medios.zasConectada { o.append((.medio(.zas), "Pagar con zas", "Saldo " + Formato.plata(estado.medios.zasSaldo), nil)) }
            if let otra = estado.medios.tarjetas.first(where: { $0.id != visa?.id }) {
                o.append((.medio(.tarjeta(otra.id)), "Pagar con " + otra.corto, "Mismo total, " + Formato.plata(total), "tarjeta"))
            }
            o.append((.medio(.efectivo), "Pagar en efectivo", "Al recibirlo", "billete"))
            return o
        }
    }

    private var titulo: String {
        if case .sinSaldo = error { return "zas no pudo cobrar " + Formato.plata(total) }
        return "El banco rechazó la " + (estado.medios.principal?.corto ?? "tarjeta")
    }
    private var bajada: String {
        if case .sinSaldo(let f) = error { return "Te faltan " + Formato.plata(f) + " de saldo. Elegí cómo seguir." }
        return "Pasa a veces con compras nuevas. Elegí cómo seguir."
    }
    private var boton: String {
        guard opciones.indices.contains(elegida) else { return "Seguir" }
        switch opciones[elegida].0 {
        case .cargar: return "Cargar y pagar"
        case .medio(.efectivo): return "Pedir y pagar al recibir"
        case .medio(.zas): return "Pagar con zas"
        case .medio: return "Pagar con tarjeta"
        }
    }

    var body: some View {
        HojaInferior {
            VStack(alignment: .leading, spacing: 0) {
                Icono("alerta", tamano: 32).foregroundStyle(Color.tomateTexto)
                    .frame(width: 64, height: 64).background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.tomateSuave))
                Titulo(titulo, tamano: 25).padding(.top, 14)
                Text(bajada).parrafo().padding(.top, 6)
                HStack(spacing: 8) {
                    Icono("escudo", tamano: 18)
                    Text("No te cobramos nada y el pedido sigue guardado.").font(.txt(13.5, 700))
                }
                .foregroundStyle(Color.okTinta).padding(.top, 12)
                VStack(spacing: 10) {
                    ForEach(Array(opciones.enumerated()), id: \.offset) { i, o in
                        Button { Haptico.seleccion(); withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { elegida = i } } label: {
                            HStack(spacing: 12) {
                                if let ic = o.3 { Ico(ic) } else { LogoZas(tamano: 42) }
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(o.1).font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                                    Text(o.2).font(.txt(13)).foregroundStyle(Color.sec)
                                }
                                Spacer()
                                Radio(on: elegida == i)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(elegida == i ? Color.tomateSeleccion : Color.fondo))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(elegida == i ? Color.tomateBoton : Color.linea, lineWidth: elegida == i ? 2.5 : 1.5))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 16)
                Button(boton) {
                    guard opciones.indices.contains(elegida) else { return }
                    alElegir(opciones[elegida].0)
                }
                .buttonStyle(.principal)
                .padding(.top, 16)
                Button("Volver al pedido", action: alCerrar).buttonStyle(.deTexto).frame(maxWidth: .infinity).padding(.bottom, 4)
            }
        }
    }
}

/// c10 · Confirmado: el tilde que late, «Listo. Horno Varese ya tiene tu pedido.», cuándo llega y cómo se pagó.
struct ConfirmadoVista: View {
    let pedido: Pedido
    @Environment(Estado.self) private var estado
    @State private var visto = false

    var body: some View {
        let l = estado.local(pedido.localID)
        ZStack(alignment: .bottom) {
            CurvaTomate()
                .fill(Color.tomateBoton)
                .frame(height: 300)
                .offset(y: visto ? 0 : 120)
                .ignoresSafeArea(edges: .bottom)
            VStack(spacing: 0) {
                ZStack {
                    Circle().fill(Color.tomate.opacity(0.06)).frame(width: 148, height: 148).scaleEffect(visto ? 1 : 0.4)
                    Circle().fill(Color.tomate.opacity(0.12)).frame(width: 120, height: 120).scaleEffect(visto ? 1 : 0.5)
                    Circle().fill(Color.tomate).frame(width: 96, height: 96)
                    Icono("tilde", tamano: 50, trazo: 3).foregroundStyle(.white)
                        .mask(Rectangle().scaleEffect(x: visto ? 1 : 0, anchor: .leading))
                }
                .scaleEffect(visto ? 1 : 0.6)
                .padding(.top, 34)
                Titulo("Listo. " + (l?.nombre ?? "El local") + (pedido.enGrupo ? " ya tiene el pedido del grupo." : " ya tiene tu pedido."), tamano: 31, centrado: true)
                    .padding(.top, 30)
                Text(pedido.enGrupo ? "Cada uno ya pagó su parte. Te avisamos cuando salga."
                     : (l?.repartePropio == true ? "Lo reparte el mismo local. Te avisamos cuando salga." : "Lo lleva un repartidor de zum. Te avisamos cuando salga."))
                    .parrafo().multilineTextAlignment(.center).frame(maxWidth: 300).padding(.top, 10)
                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        Ico("reloj")
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Llega entre " + Fecha.hora(pedido.llegaDesde) + " y " + Fecha.hora(pedido.llegaHasta)).font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                            Text(pedido.direccion).font(.txt(13.5)).foregroundStyle(Color.sec)
                        }
                        Spacer()
                    }
                    .frame(minHeight: 56)
                    Separador()
                    HStack(spacing: 12) {
                        medioIcono
                        VStack(alignment: .leading, spacing: 1) {
                            Text(pagoTitulo).font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                            Text("Pedido " + pedido.numero + (pedido.medio == .zas ? " · comprobante en tu zas" : "")).font(.txt(13.5)).foregroundStyle(Color.sec)
                        }
                        Spacer()
                    }
                    .frame(minHeight: 56)
                }
                .padding(.horizontal, 16).padding(.vertical, 6)
                .caja()
                .padding(.top, 22)
                .opacity(visto ? 1 : 0).offset(y: visto ? 0 : 20)
                Spacer()
                VStack(spacing: 10) {
                    Button("Seguir mi pedido") { estado.abrir(.seguimiento(pedido.id)) }
                        .buttonStyle(BotonPapel())
                    ShareLink(item: avisoTexto) {
                        HStack(spacing: 10) { Icono("compartir", tamano: 20); Text("Avisarle a quien lo recibe") }
                    }
                    .buttonStyle(BotonContorno())
                }
                .padding(.bottom, 8)
                .opacity(visto ? 1 : 0)
            }
            .padding(.horizontal, 20)
        }
        .onAppear { withAnimation(.spring(response: 0.7, dampingFraction: 0.7).delay(0.1)) { visto = true } }
    }

    private var avisoTexto: String {
        let n = estado.local(pedido.localID)?.nombre ?? "zum"
        return "Te llega un pedido de \(n) entre las \(Fecha.hora(pedido.llegaDesde)) y las \(Fecha.hora(pedido.llegaHasta)). El código de entrega es \(pedido.numero)."
    }

    private var pagoTitulo: String {
        if pedido.enGrupo { return "Cada uno pagó su parte" }
        switch pedido.medio {
        case .zas: return "Pagaste " + Formato.plata(pedido.total) + " con zas"
        case .tarjeta(let id): return "Pagaste " + Formato.plata(pedido.total) + " con " + (estado.medios.tarjetas.first { $0.id == id }?.corto ?? "tarjeta")
        case .efectivo: return "Pagás " + Formato.plata(pedido.total) + " al recibir"
        }
    }

    @ViewBuilder private var medioIcono: some View {
        switch pedido.medio {
        case .zas: LogoZas(tamano: 42)
        case .tarjeta: Ico("tarjeta")
        case .efectivo: Ico(pedido.enGrupo ? "grupo" : "billete")
        }
    }
}

/// La curva tomate de abajo del confirmado.
struct CurvaTomate: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let s = r.width / 390
        p.move(to: CGPoint(x: 0, y: r.minY + 110 * s * (r.height / 260) * 0.8))
        p.addCurve(to: CGPoint(x: r.maxX, y: r.minY + 20), control1: CGPoint(x: 120 * s, y: r.minY + 50), control2: CGPoint(x: 260 * s, y: r.minY + 26))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY + 60))
        p.addLine(to: CGPoint(x: 0, y: r.maxY + 60))
        p.closeSubpath()
        return p
    }
}

/// Sobre tomate: papel con texto chocolate.
struct BotonPapel: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.txt(17, 800)).foregroundStyle(Color.choco)
            .frame(maxWidth: .infinity).frame(height: 56)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(UIColor(hex: 0xFFFBF5))))
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Sobre tomate: contorno blanco.
struct BotonContorno: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.txt(17, 800)).foregroundStyle(.white)
            .frame(maxWidth: .infinity).frame(height: 56)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.55), lineWidth: 1.5))
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}


/// Una forma de pago: tarjeta (en la fila de tres) o fila (en la lista). El texto nunca se parte.
private struct OpcionMedio<I: View>: View {
    let titulo: String
    let bajada: String
    let on: Bool
    let fila: Bool
    let accion: () -> Void
    @ViewBuilder let icono: () -> I

    var body: some View {
        Button(action: accion) { contenido }
            .buttonStyle(Presionable(escala: 0.97))
            .accessibilityLabel(titulo + ", " + bajada)
            .accessibilityAddTraits(on ? .isSelected : [])
    }

    @ViewBuilder private var contenido: some View {
        if fila {
            HStack(spacing: 12) {
                icono().foregroundStyle(Color.texto).frame(width: 26, height: 22)
                textos
                Spacer(minLength: 8)
                tilde.opacity(on ? 1 : 0)
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(MarcoMedio(on: on))
        } else {
            VStack(alignment: .leading, spacing: 0) {
                icono().foregroundStyle(Color.texto).frame(height: 22)
                textos.padding(.top, 6)
            }
            .padding(.horizontal, 10).padding(.vertical, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .modifier(MarcoMedio(on: on))
            .overlay(alignment: .topTrailing) { if on { tilde.padding(10).transition(.scale.combined(with: .opacity)) } }
        }
    }

    private var textos: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(titulo).font(.txt(14.5, 800)).foregroundStyle(Color.texto).lineLimit(1).fixedSize()
            Text(bajada).font(.txt(12, 600)).foregroundStyle(Color.sec).lineLimit(1).fixedSize()
        }
    }

    private var tilde: some View {
        Icono("tilde", tamano: 12, trazo: 3.2).foregroundStyle(.white)
            .frame(width: 18, height: 18).background(Circle().fill(Color.tomateBoton))
    }
}

private struct MarcoMedio: ViewModifier {
    let on: Bool
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(on ? Color.tomateSeleccion : Color.papel))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(on ? Color.tomateBoton : Color.linea, lineWidth: on ? 2.5 : 1.5))
    }
}
