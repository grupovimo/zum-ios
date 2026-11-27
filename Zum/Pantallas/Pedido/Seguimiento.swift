import SwiftUI

enum RutaSeguimiento: Hashable { case chat, ayuda }

/// El seguimiento en vivo: c11 (en el horno), c12 (en camino, la moto recorre el mapa), c14 (llegó, el código) y,
/// al entregarse, c15 (calificar). El chat y la ayuda se apilan adentro.
struct SeguimientoFlujo: View {
    let pedidoID: String
    @Environment(Estado.self) private var estado
    @State private var camino: [RutaSeguimiento] = []

    var body: some View {
        NavigationStack(path: $camino) {
            Group {
                if let p = estado.pedido(pedidoID) {
                    if p.estado == .entregado && !p.calificado {
                        EntregadoPantalla(pedidoID: pedidoID).transition(.opacity)
                    } else {
                        SeguimientoPantalla(pedido: p) { camino.append($0) }.transition(.opacity)
                    }
                } else {
                    Vacio(titulo: "No encontramos el pedido", texto: "Mirá en Pedidos.", icono: "recibo")
                }
            }
            .animation(.easeInOut(duration: 0.5), value: estado.pedido(pedidoID)?.estado)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: RutaSeguimiento.self) { r in
                Group {
                    switch r {
                    case .chat: ChatPantalla(pedidoID: pedidoID)
                    case .ayuda: AyudaPantalla(pedidoID: pedidoID)
                    }
                }
                .toolbar(.hidden, for: .navigationBar)
            }
        }
        .task {
            if Arranque.pantalla == "chat" && camino.isEmpty {
                try? await Task.sleep(for: .milliseconds(300))
                camino = [.chat]
            }
        }
    }
}

struct SeguimientoPantalla: View {
    let pedido: Pedido
    let ir: (RutaSeguimiento) -> Void
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var llamar = false
    @State private var detalle = false
    @State private var abierta = true

    /// La ruta de c12 en puntos del diseño (390 de ancho).
    static let ruta: [CGPoint] = [CGPoint(x: 96, y: 130), CGPoint(x: 150, y: 170), CGPoint(x: 120, y: 210), CGPoint(x: 200, y: 260),
                                  CGPoint(x: 250, y: 300), CGPoint(x: 230, y: 330), CGPoint(x: 290, y: 372)]
    static let previo: [CGPoint] = [CGPoint(x: 40, y: 90), CGPoint(x: 96, y: 130)]

    private var local: Local? { estado.local(pedido.localID) }
    private var nombreRep: String { pedido.repartidor?.nombre ?? "Tu repartidor" }

    var body: some View {
        GeometryReader { g in
            let e = g.size.width / 390
            // El mapa va de fondo (a pantalla completa) y no estira el alto: la hoja queda apoyada abajo de todo.
            ZStack(alignment: .top) {
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    HojaArrastrable(abierta: $abierta, altoMaximo: g.size.height * 0.64) { hojaFija } resto: { hojaResto }
                }
                HStack {
                    Redondo("atras", etiqueta: "Cerrar") { cerrar() }
                    Spacer()
                    Redondo("ayuda", etiqueta: "Ayuda con el pedido") { ir(.ayuda) }
                }
                .padding(.horizontal, 16).padding(.top, 2)
            }
            .frame(width: g.size.width, height: g.size.height)
            .background(alignment: .top) {
                mapa(e: e)
                    .frame(width: g.size.width, height: g.size.height + g.safeAreaInsets.top + g.safeAreaInsets.bottom)
                    .clipped()
                    .ignoresSafeArea()
            }
        }
        .background(Color.fondo)
        .confirmationDialog("Llamar a " + nombreRep, isPresented: $llamar, titleVisibility: .visible) {
            Button("Llamar") { estado.avisar("Llamando a " + nombreRep + " por una línea protegida.", tipo: .info) }
            Button("Cancelar", role: .cancel) {}
        } message: { Text("Los números de los dos quedan ocultos.") }
        .sheet(isPresented: $detalle) {
            DetallePedidoHoja(pedidoID: pedido.id).environment(estado)
                .presentationDetents([.medium, .large]).presentationCornerRadius(28).presentationBackground(Color.fondo)
        }
    }

    // MARK: - Mapa

    @ViewBuilder private func mapa(e: CGFloat) -> some View {
        switch pedido.estado {
        case .confirmado, .preparando:
            ZStack(alignment: .topLeading) {
                MapaMdP(angulo: -36, costa: 0.9, calles: [CalleMapa(nombre: "Güemes", x: 60, y: 260, angulo: -36),
                                                          CalleMapa(nombre: "Alberti", x: 190, y: 330, angulo: -36)])
                if let l = local { PinLocal(logo: l.logo).position(x: 120 * e, y: 240 * e - 22).modifier(Latido()) }
                PinCasa().position(x: 270 * e, y: 380 * e - 30)
            }
        case .enCamino:
            ZStack(alignment: .topLeading) {
                MapaMdP(angulo: -36, costa: 0.88, calles: [CalleMapa(nombre: "Güemes", x: 40, y: 200, angulo: -36),
                                                           CalleMapa(nombre: "Alberti", x: 230, y: 250, angulo: -36),
                                                           CalleMapa(nombre: "Av. Colón", x: 20, y: 460, angulo: 54)])
                PinCasa().position(x: 290 * e, y: 382 * e - 30)
                RutaConMoto(puntos: Self.ruta, previo: Self.previo, avance: 0.1 + pedido.recorrido * 0.9)
                Eta(minutos: minutosRestantes, km: kmRestantes)
                    .modifier(SigueLaMoto(avance: 0.1 + pedido.recorrido * 0.9, puntos: Self.ruta, escala: e))
            }
        default:
            ZStack(alignment: .topLeading) {
                MapaMdP(angulo: -36, paso: 70, costa: 0.95, calles: [CalleMapa(nombre: "Alberti", x: 40, y: 300, angulo: -36)])
                PinCasa().position(x: 205 * e, y: 270 * e - 30)
                PinMoto().position(x: 175 * e, y: 300 * e)
            }
        }
    }

    private var minutosRestantes: Int { max(1, Int((1 - pedido.recorrido) * 9 + 0.5)) }
    private var kmRestantes: String {
        Formato.distancia(max(80, Int((1 - pedido.recorrido) * 1400)))
    }

    private var horaLlega: String {
        switch pedido.estado {
        case .enCamino: return Fecha.hora(.now.addingTimeInterval(Double(minutosRestantes) * 60))
        case .llego, .entregado: return Fecha.hora(.now)
        default: return Fecha.hora(pedido.llegaDesde.addingTimeInterval(5 * 60))
        }
    }

    // MARK: - Hoja

    /// Lo que se ve con la hoja compacta: el estado, la hora y el avance.
    @ViewBuilder private var hojaFija: some View {
        switch pedido.estado {
        case .confirmado, .preparando: preparandoFija
        case .enCamino: enCaminoFija
        default: llegoFija
        }
    }

    /// Lo que suma la hoja abierta.
    @ViewBuilder private var hojaResto: some View {
        switch pedido.estado {
        case .confirmado, .preparando: preparandoResto
        case .enCamino: enCaminoResto
        default: llegoResto
        }
    }

    private func encabezado(_ t: String, _ sub: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(t).font(.tit(25)).tracking(-0.5).foregroundStyle(Color.texto)
                .contentTransition(.opacity).id(t)
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(horaLlega).font(.tit(30, 900)).monospacedDigit().foregroundStyle(Color.texto)
                    .contentTransition(.numericText())
                Text(sub).font(.txt(12.5, 700)).foregroundStyle(Color.sec)
            }
        }
    }

    private var preparandoFija: some View {
        VStack(alignment: .leading, spacing: 0) {
            encabezado(pedido.estado == .confirmado ? "El local lo está viendo" : "Está en el horno", "llega más o menos")
            Pasos(estado: pedido.estado).padding(.top, 14)
            HStack {
                ForEach(Array(["Confirmado", "En el horno", "En camino", "Llegó"].enumerated()), id: \.offset) { i, t in
                    Text(t).font(.txt(12.5, 800)).foregroundStyle(i <= pedido.estado.rawValue ? Color.texto : Color.ter)
                    if i < 3 { Spacer(minLength: 0) }
                }
            }
            .padding(.top, 8)
        }
    }

    private var preparandoResto: some View {
        VStack(alignment: .leading, spacing: 0) {
            Foto(nombre: "zum-foto-cocina").frame(height: 96).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .padding(.top, 2)
                .accessibilityLabel("La cocina del local")
            HStack(spacing: 12) {
                if let l = local { LogoVista(logo: l.logo) }
                VStack(alignment: .leading, spacing: 1) {
                    Text(local?.nombre ?? "").font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                    Text((local?.repartePropio == true ? "Reparte el local. " : "") + (pedido.estado == .confirmado ? "Lo está aceptando." : "Sale en unos 10 minutos."))
                        .font(.txt(13.5)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Redondo("tel", etiqueta: "Llamar al local") { llamar = true }
            }
            .padding(14).caja().padding(.top, 16)
            HStack(spacing: 8) {
                Button { detalle = true } label: { Label { Text("Ver pedido") } icon: { Icono("recibo", tamano: 18) } }
                    .buttonStyle(BotonZum(tipo: .secundario, chico: true)).frame(maxWidth: .infinity)
                ShareLink(item: compartirTexto) { Label { Text("Compartir") } icon: { Icono("compartir", tamano: 18) } }
                    .buttonStyle(BotonZum(tipo: .secundario, chico: true)).frame(maxWidth: .infinity)
            }
            .padding(.top, 14).padding(.bottom, 8)
        }
    }

    private var compartirTexto: String {
        "Mi pedido de \(local?.nombre ?? "zum") llega a las " + horaLlega + ". Código de entrega: " + pedido.numero + "."
    }

    private var enCaminoFija: some View {
        VStack(alignment: .leading, spacing: 0) {
            encabezado("Va en camino", "llega")
            Pasos(estado: .enCamino, avance: max(0.12, pedido.recorrido)).padding(.top, 14)
        }
        .task(id: pedido.id) {
            while !Task.isCancelled {
                await estado.cargarMensajes(pedido.id)
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    /// «Moto roja · AB 123 CD»: si baja de renglón, corta en el «·», nunca dentro de la patente.
    private var vehiculoSinCortes: String {
        (pedido.repartidor?.vehiculo ?? "").components(separatedBy: " · ")
            .map { $0.replacingOccurrences(of: " ", with: "\u{00A0}") }
            .joined(separator: " · ")
    }

    private var cantidadProductos: String {
        let n = pedido.items.reduce(0) { $0 + $1.cantidad }
        return n == 1 ? "1\u{00A0}producto" : "\(n)\u{00A0}productos"
    }

    private var enCaminoResto: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Avatar(iniciales: pedido.repartidor?.iniciales ?? "", tono: 0, foto: pedido.repartidor?.foto, tamano: 52)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 6) {
                        Text(nombreRep).font(.txt(16, 800)).foregroundStyle(Color.texto)
                        HStack(spacing: 2) {
                            Icono("estrella", tamano: 13, trazo: 1.4, lleno: true).foregroundStyle(Color.estrella)
                            Text(Formato.estrellas(pedido.repartidor?.estrellas ?? 5)).font(.txt(13, 700)).foregroundStyle(Color.texto)
                        }
                    }
                    // La patente entera: si no entra en un renglón, baja al siguiente.
                    Text(vehiculoSinCortes).font(.txt(13)).foregroundStyle(Color.sec)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Redondo("charla", etiqueta: "Escribirle a " + nombreRep) { ir(.chat) }
                    .overlay(alignment: .topTrailing) { if hayNuevos { Circle().fill(Color.tomateBoton).frame(width: 12, height: 12).offset(x: -4, y: 4) } }
                Redondo("tel", etiqueta: "Llamar a " + nombreRep) { llamar = true }
            }
            .padding(.horizontal, 14).padding(.vertical, 12).caja().padding(.top, 4)
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Tu código de entrega").font(.tit(15)).foregroundStyle(Color.texto)
                    Text("Decíselo a " + nombreRep + " cuando llegue.").font(.txt(13.5, 700)).foregroundStyle(Color.texto)
                }
                Spacer()
                Text(pedido.numero).font(.tit(28, 1000)).tracking(3.4).monospacedDigit().foregroundStyle(Color.texto)
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.mostazaSuave))
            .padding(.top, 12)
            .accessibilityElement(children: .combine)
            Button { detalle = true } label: {
                HStack(spacing: 10) {
                    if let l = local { LogoVista(logo: l.logo, tamano: 30, aro: 0, conSombra: false) }
                    Text((local?.nombre ?? "") + " · ").font(.txt(14.5, 700)).foregroundStyle(Color.texto)
                        + Text(cantidadProductos).font(.txt(14.5, 700)).foregroundStyle(Color.sec)
                    Spacer()
                    HStack(spacing: 2) { Text("Ver").font(.txt(14.5, 800)); Icono("sig", tamano: 18) }.foregroundStyle(Color.tomateTexto)
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .padding(.top, 12).padding(.bottom, 8)
        }
    }

    private var hayNuevos: Bool { (estado.mensajes[pedido.id]?.last.map { !$0.deMi && !$0.sistema }) ?? false }

    private var llegoFija: some View {
        VStack(spacing: 0) {
            Icono("bolsa", tamano: 44).foregroundStyle(Color.choco)
                .frame(width: 84, height: 84).background(Circle().fill(Color.mostaza))
                .background(Circle().fill(Color.mostazaSuave).padding(-10))
                .modifier(Latido())
                .padding(.top, 4)
            Titulo(nombreRep + " está en la puerta", tamano: 29, centrado: true).padding(.top, 18)
            Text("Bajá a buscarlo y decile este código.").parrafo().padding(.top, 6)
            HStack(spacing: 10) {
                ForEach(Array(pedido.numero.enumerated()), id: \.offset) { _, d in
                    Text(String(d)).font(.tit(40, 1000)).foregroundStyle(Color.texto)
                        .frame(width: 62, height: 76)
                        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.fondo))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.linea2, lineWidth: 2))
                }
            }
            .padding(.top, 20)
            .accessibilityElement().accessibilityLabel("Código " + pedido.numero.map(String.init).joined(separator: " "))
        }
        .frame(maxWidth: .infinity)
    }

    private var llegoResto: some View {
        VStack(spacing: 0) {
            Text("Con el código sabemos que te llegó a vos.").font(.txt(13)).foregroundStyle(Color.sec).padding(.top, 2)
            HStack(spacing: 10) {
                Button { ir(.chat) } label: { Label { Text("Escribirle") } icon: { Icono("charla", tamano: 20) } }.buttonStyle(.secundario)
                Button { llamar = true } label: { Label { Text("Llamar") } icon: { Icono("tel", tamano: 20) } }.buttonStyle(.secundario)
            }
            .padding(.top, 20).padding(.bottom, 8)
        }
        .frame(maxWidth: .infinity)
    }
}

/// La burbuja «8 min · a 1,4 km» que acompaña a la moto.
struct Eta: View {
    let minutos: Int
    let km: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(minutos) min").font(.tit(15)).foregroundStyle(Color.texto).contentTransition(.numericText(value: Double(minutos)))
            Text("a " + km).font(.txtFijo(11, 700)).foregroundStyle(Color.sec)
        }
        .padding(.horizontal, 11).padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.papel))
        .sombraAlta()
        .fixedSize()
        .accessibilityElement(children: .combine)
    }
}

/// Pone la burbuja abajo a la izquierda de la moto y la acompaña mientras avanza.
struct SigueLaMoto: ViewModifier, Animatable {
    var avance: Double
    let puntos: [CGPoint]
    let escala: CGFloat
    var animatableData: Double {
        get { avance }
        set { avance = newValue }
    }
    func body(content: Content) -> some View {
        let pts = puntos.map { CGPoint(x: $0.x * escala, y: $0.y * escala) }
        let (_, _, aqui, _) = RutaConMoto.partir(pts, en: avance)
        let x = min(max(60, aqui.x - 80), 390 * escala - 60)
        return content.position(x: x, y: aqui.y + 80)
    }
}

/// Late suave (pines, el anillo de «llegó»).
struct Latido: ViewModifier {
    @State private var arriba = false
    func body(content: Content) -> some View {
        content.scaleEffect(arriba ? 1.05 : 1)
            .onAppear { withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { arriba = true } }
    }
}

/// Lo que se pidió, con el ticket (desde el seguimiento y desde Pedidos).
struct DetallePedidoHoja: View {
    let pedidoID: String
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        if let p = estado.pedido(pedidoID), let l = estado.local(p.localID) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Capsule().fill(Color.linea2).frame(width: 40, height: 5).frame(maxWidth: .infinity).padding(.top, 10).padding(.bottom, 16)
                    HStack(spacing: 12) {
                        LogoVista(logo: l.logo)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(l.nombre).font(.tit(19)).foregroundStyle(Color.texto)
                            Text("Pedido \(p.numero) · \(Fecha.dia(p.fecha)) \(Fecha.hora(p.fecha))").font(.txt(13.5)).foregroundStyle(Color.sec)
                        }
                        Spacer()
                        if !p.activo { Etiqueta("Entregado", tono: .verde, icono: "tilde") }
                    }
                    VStack(spacing: 0) {
                        ForEach(p.items) { it in
                            HStack(spacing: 12) {
                                Text("\(it.cantidad)×").font(.txt(15, 800)).foregroundStyle(Color.sec).frame(width: 30, alignment: .leading)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(it.nombre).font(.txt(15, 800)).foregroundStyle(Color.texto)
                                    if let d = it.detalle { Text(d).font(.txt(13)).foregroundStyle(Color.sec) }
                                }
                                Spacer()
                                Text(Formato.plata(it.total)).font(.txt(15, 800)).monospacedDigit().foregroundStyle(Color.texto)
                            }
                            .padding(.vertical, 10)
                            Separador()
                        }
                    }
                    .padding(.top, 12)
                    Ticket(lineas: [
                        ("Productos", Formato.plata(p.productos), false),
                        ("Envío", p.envio == 0 ? "Gratis" : Formato.plata(p.envio), p.envio == 0),
                        ("Propina", Formato.plata(p.propina), false),
                        ("Total", Formato.plata(p.total), false),
                    ])
                    .padding(.top, 14)
                    Text("Entrega en " + p.direccion).font(.txt(13.5)).foregroundStyle(Color.sec).padding(.top, 12)
                    if !p.activo {
                        HStack(spacing: 10) {
                            Button("Repetir") { cerrar(); estado.repetir(p) }.buttonStyle(BotonZum(tipo: .principal, chico: true)).frame(maxWidth: .infinity)
                            Button("Ayuda") { cerrar(); estado.ir(.ayuda(p.id), en: .cuenta) }.buttonStyle(BotonZum(tipo: .secundario, chico: true)).frame(maxWidth: .infinity)
                        }
                        .padding(.top, 16)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 20)
            }
        } else {
            Vacio(titulo: "No encontramos el pedido", texto: "", icono: "recibo")
        }
    }
}
