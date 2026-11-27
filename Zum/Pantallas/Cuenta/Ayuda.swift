import SwiftUI

/// c24 · Ayuda: el pedido, qué pasó (faltó algo, llegó frío, tarde, el cobro), la promesa y hablar con una persona.
struct AyudaPantalla: View {
    let pedidoID: String?
    @Environment(Estado.self) private var estado
    @State private var motivo: String?
    @State private var caso: String?
    @State private var enviando = false

    private let motivos: [(String, String)] = [("bolsa", "Faltó algo"), ("fuego", "Llegó frío o mal"), ("reloj", "Llegó muy tarde"), ("tarjeta", "Un problema con el cobro")]

    var body: some View {
        let p = pedidoID.flatMap(estado.pedido) ?? estado.ultimoPedido
        let l = p.flatMap { estado.local($0.localID) }
        VStack(spacing: 0) {
            Cabecera(titulo: "Ayuda")
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    formulario(p, l)
                    botonPersona(p)
                }
                .padding(.horizontal, 20).padding(.bottom, 28)
            }
        }
        .background(Color.fondo)
    }

    @ViewBuilder private func formulario(_ p: Pedido?, _ l: Local?) -> some View {
                    if let c = caso {
                        resuelto(c, p).transition(.opacity.combined(with: .scale(scale: 0.98)))
                    } else {
                        Titulo(p == nil ? "¿En qué te ayudamos?" : "¿Qué pasó con tu pedido?", tamano: 28)
                        if let p, let l {
                            HStack(spacing: 12) {
                                LogoVista(logo: l.logo)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("\(l.nombre) · \(Fecha.hace(p.fecha)) \(Fecha.hora(p.llegaDesde))").font(.txt(15, 800)).foregroundStyle(Color.texto)
                                    Text("\(p.resumen) · \(Formato.plata(p.total))").font(.txt(13)).foregroundStyle(Color.sec).lineLimit(1)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 12).caja().padding(.top, 14)
                        }
                        VStack(spacing: 0) {
                            ForEach(Array(motivos.enumerated()), id: \.offset) { i, m in
                                if i > 0 { Separador() }
                                Button { Haptico.seleccion(); withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { motivo = m.1 } } label: {
                                    HStack(spacing: 12) {
                                        Ico(m.0, tono: motivo == m.1 ? .rojo : .neutro)
                                        Text(m.1).font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                                        Spacer()
                                        if motivo == m.1 { Radio(on: true) } else { Icono("sig", tamano: 20).foregroundStyle(Color.sec) }
                                    }
                                    .frame(minHeight: 54).contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 14).caja().padding(.top, 12)
                        if motivo != nil, let p {
                            Button { reclamar(p) } label: { if enviando { ProgressView().tint(.white) } else { Text("Pedir que lo revisen") } }
                                .buttonStyle(.principal).disabled(enviando).padding(.top, 14)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        HStack(alignment: .top, spacing: 10) {
                            Icono("escudo", tamano: 20)
                            Text("Si la culpa es nuestra, te devolvemos la plata nosotros. Al local no le descontamos nada.").font(.txt(13.5, 700))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .foregroundStyle(Color.okTinta)
                        .padding(.horizontal, 14).padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.okSuave))
                        .padding(.top, 14)
                    }
    }

    private func botonPersona(_ p: Pedido?) -> some View {
                    return Button { estado.abrir(.persona(p?.id)) } label: {
                        HStack(spacing: 12) {
                            HStack(spacing: -10) {
                                Avatar(iniciales: "FL", tono: 1, tamano: 36).overlay(Circle().strokeBorder(Color.choco, lineWidth: 2))
                                Avatar(iniciales: "NI", tono: 2, tamano: 36).overlay(Circle().strokeBorder(Color.choco, lineWidth: 2))
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Hablar con una persona").font(.tit(16)).foregroundStyle(Color.crema)
                                Text("Desde Mar del Plata, en 3 min").font(.txt(13, 600)).foregroundStyle(Color.cremaSobreChoco)
                            }
                            Spacer()
                            Icono("charla", tamano: 22).foregroundStyle(Color.crema)
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.choco))
                    }
                    .buttonStyle(Presionable(escala: 0.99))
                    .padding(.top, 14)
    }

    private func resuelto(_ c: String, _ p: Pedido?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Icono("tilde", tamano: 32, trazo: 2.6).foregroundStyle(Color.ok)
                .frame(width: 64, height: 64).background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.okSuave))
            Titulo("Lo estamos viendo", tamano: 28).padding(.top, 14)
            Text("Caso \(c). Florencia lo revisa en unos minutos y te escribe por acá. Si corresponde, la plata vuelve a tu \(p?.medio == .zas ? "zas" : "medio de pago") en el día.").parrafo().padding(.top, 6)
        }
    }

    private func reclamar(_ p: Pedido) {
        guard let m = motivo else { return }
        enviando = true
        Task { @MainActor in
            defer { enviando = false }
            do {
                let c = try await estado.reclamar(p.id, motivo: m)
                Haptico.exito()
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { caso = c }
            } catch { estado.avisar(estado.mensaje(error), tipo: .error) }
        }
    }
}

/// Chat con soporte («te atiende una persona»), simulado.
struct ChatPersonaPantalla: View {
    let pedidoID: String?
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var mensajes: [Mensaje] = []
    @State private var texto = ""
    @State private var escribiendo = false
    @FocusState private var foco: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Redondo("atras", etiqueta: "Volver") { cerrar() }
                Avatar(iniciales: "FL", tono: 1)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Florencia, de zum").font(.tit(17)).foregroundStyle(Color.texto)
                    Text(escribiendo ? "Escribiendo…" : "En línea · Mar del Plata").font(.txt(13, 700)).foregroundStyle(Color.ok)
                }
                Spacer()
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
            .overlay(alignment: .bottom) { Separador() }
            ScrollViewReader { lector in
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(mensajes) { m in
                            Text(m.texto).font(.txt(15.5)).foregroundStyle(m.deMi ? Color.sobreTinta : Color.texto)
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(m.deMi ? Color.tinta : Color.papel))
                                .frame(maxWidth: 300, alignment: m.deMi ? .trailing : .leading)
                                .frame(maxWidth: .infinity, alignment: m.deMi ? .trailing : .leading)
                                .id(m.id)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                        Color.clear.frame(height: 1).id("fin")
                    }
                    .padding(20)
                }
                .onChange(of: mensajes.count) { _, _ in withAnimation { lector.scrollTo("fin") } }
            }
            HStack(spacing: 10) {
                TextField("", text: $texto, prompt: Text("Contale qué pasó…").foregroundStyle(Color.ter), axis: .vertical)
                    .font(.txt(15.5, 600)).lineLimit(1...4).focused($foco)
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 23, style: .continuous).fill(Color.fondo))
                    .overlay(RoundedRectangle(cornerRadius: 23, style: .continuous).strokeBorder(Color.linea, lineWidth: 1.5))
                Button { mandar() } label: {
                    Icono("enviar", tamano: 20).foregroundStyle(.white).frame(width: 46, height: 46).background(Circle().fill(Color.tomateBoton))
                }
                .disabled(texto.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("Mandar")
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(Color.papel.ignoresSafeArea(edges: .bottom))
        }
        .background(Color.fondo)
        .task {
            if mensajes.isEmpty {
                let ped = pedidoID.flatMap(estado.pedido)
                let local = ped.flatMap { estado.local($0.localID)?.nombre }
                mensajes = [Mensaje(id: "f1", deMi: false, texto: "¡Hola, " + estado.usuario.nombre + "! Soy Florencia, de zum." +
                                    (local.map { " Veo tu pedido de " + $0 + "." } ?? "") + " ¿Qué pasó?", hora: .now)]
            }
        }
    }

    private func mandar() {
        let t = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        texto = ""
        withAnimation { mensajes.append(Mensaje(id: UUID().uuidString, deMi: true, texto: t, hora: .now)) }
        Haptico.tocar()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(700))
            escribiendo = true
            try? await Task.sleep(for: .milliseconds(1600))
            escribiendo = false
            withAnimation { mensajes.append(Mensaje(id: UUID().uuidString, deMi: false, texto: "Entiendo. Ya lo anoté y lo resolvemos ahora: en unos minutos te confirmo la devolución.", hora: .now)) }
            Haptico.exito()
        }
    }
}

/// Cuenta › Avisos: el estado del pedido (sí) y las promos (si querés).
struct AvisosPantalla: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Avisos")
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(spacing: 0) {
                        fila("moto", "Estado del pedido", "Cuando sale, cuando llega y el código", activo: estado.panel.avisoEstado) { v in
                            Task { await estado.guardarAvisos(estado: v, promos: estado.panel.avisoPromos) }
                        }
                        Separador()
                        fila("regalo", "Promos de tus locales", "Una por semana, como mucho", activo: estado.panel.avisoPromos) { v in
                            Task { await estado.guardarAvisos(estado: estado.panel.avisoEstado, promos: v) }
                        }
                    }
                    .padding(.horizontal, 14).caja().padding(.top, 4)
                    Text("Nunca te mandamos publicidad de otras empresas ni vendemos tus datos.").font(.txt(13)).foregroundStyle(Color.sec).padding(.top, 14)
                }
                .padding(.horizontal, 20)
            }
        }
        .background(Color.fondo)
    }

    private func fila(_ i: String, _ t: String, _ b: String, activo: Bool, cambiar: @escaping (Bool) -> Void) -> some View {
        HStack(spacing: 12) {
            Ico(i)
            VStack(alignment: .leading, spacing: 1) {
                Text(t).font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                Text(b).font(.txt(13.5)).foregroundStyle(Color.sec)
            }
            Spacer()
            Interruptor(activo: Binding(get: { activo }, set: cambiar), etiqueta: t)
        }
        .frame(minHeight: 64)
    }
}

/// Cuenta › Tus datos (AAIP): qué guardamos, para qué, y cómo pedir una copia o borrarlo.
struct TusDatosPantalla: View {
    @Environment(Estado.self) private var estado
    @State private var borrar = false

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Tus datos")
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Titulo("Qué guardamos y por qué", tamano: 26).padding(.top, 4)
                    VStack(spacing: 0) {
                        dato("usuario", "Tu nombre y teléfono", "Para que el local sepa de quién es el pedido. El teléfono queda oculto.")
                        Separador()
                        dato("pin", "Tus direcciones", "Para llevarte el pedido. El repartidor ve sólo la de ese pedido.")
                        Separador()
                        dato("recibo", "Tus pedidos", "Para repetirlos y para ayudarte si algo sale mal.")
                        Separador()
                        dato("receta", "Recetas", "Las ve sólo la farmacia y se borran a los 30 días.")
                    }
                    .padding(.horizontal, 14).caja().padding(.top, 14)
                    Button("Pedir una copia") { estado.avisar("Te la mandamos por mail en 48 horas.") }.buttonStyle(.secundario).padding(.top, 16)
                    Button("Borrar mi cuenta") { borrar = true }.buttonStyle(.deTexto).frame(maxWidth: .infinity).padding(.top, 6)
                    Text("Responsable: Grupo Vimo, Mar del Plata. Consultas: privacidad@grupovimo.com.ar. Podés reclamar ante la Agencia de Acceso a la Información Pública.")
                        .font(.txt(12.5)).foregroundStyle(Color.sec).padding(.top, 12).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 20).padding(.bottom, 28)
            }
        }
        .background(Color.fondo)
        .confirmationDialog("¿Borrar tu cuenta?", isPresented: $borrar, titleVisibility: .visible) {
            Button("Borrar todo", role: .destructive) { estado.avisar("Pedimos el borrado. Te confirmamos por mail.", tipo: .info) }
        } message: { Text("Se borran tus direcciones, pedidos y medios de pago. No se puede deshacer.") }
    }

    private func dato(_ i: String, _ t: String, _ b: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Ico(i)
            VStack(alignment: .leading, spacing: 2) {
                Text(t).font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                Text(b).font(.txt(13.5)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
    }
}

/// Cuenta › Probar estados: cuenta nueva, zas sin saldo, tarjeta rechazada, sin conexión, sin cobertura y pedidos en cada etapa.
struct ProbarEstadosPantalla: View {
    @Environment(Estado.self) private var estado
    @AppStorage("fase") private var fase = Fase.lista.rawValue
    @AppStorage("tourVisto") private var tourVisto = true
    @State private var rechazada = false

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Probar estados")
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Para mostrar la app: cambia los datos de muestra. No toca nada real.").parrafo(14).padding(.top, 4)
                    seccion("La cuenta")
                    caja {
                        boton("usuario", "Cuenta completa", "Ana, con pedidos y favoritos") { Task { await estado.reiniciar(cuentaNueva: false) } }
                        Separador()
                        boton("regalo", "Cuenta nueva", "Sin pedidos ni zas: los primeros pasos") { Task { await estado.reiniciar(cuentaNueva: true) } }
                        Separador()
                        boton("inicio", "Empezar de cero", "Bienvenida, dirección y recorrido") {
                            tourVisto = false
                            Task { await estado.reiniciar(cuentaNueva: true) }
                            withAnimation { fase = Fase.bienvenida.rawValue }
                        }
                    }
                    seccion("Cobros")
                    caja {
                        boton("billetera", "zas con poco saldo", "Al pagar, «zas no pudo cobrar»") {
                            Task { await estado.simularSaldo(3_620_000); estado.avisar("zas quedó con " + Formato.plata(3_620_000) + ".") }
                        }
                        Separador()
                        HStack(spacing: 12) {
                            Ico("tarjeta")
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Tarjeta rechazada").font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                                Text("El banco dice que no").font(.txt(13.5)).foregroundStyle(Color.sec)
                            }
                            Spacer()
                            Interruptor(activo: Binding(get: { rechazada }, set: { v in rechazada = v; Task { await estado.simularTarjetaRechazada(v) } }),
                                        etiqueta: "Tarjeta rechazada")
                        }
                        .frame(minHeight: 60)
                    }
                    seccion("Red y zona")
                    caja {
                        HStack(spacing: 12) {
                            Ico("sinwifi")
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Sin conexión").font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                                Text("Todo lo que va al servidor falla").font(.txt(13.5)).foregroundStyle(Color.sec)
                            }
                            Spacer()
                            Interruptor(activo: Binding(get: { !estado.conectado }, set: { v in Task { await estado.simularSinConexion(v) } }),
                                        etiqueta: "Sin conexión")
                        }
                        .frame(minHeight: 60)
                        Separador()
                        boton("pin", "Dirección sin cobertura", "Buscá «Av. del Valle», en Sierra de los Padres") { estado.abrir(.direccion) }
                    }
                    seccion("El pedido")
                    caja {
                        boton("moto", "Pedido en camino", "La moto en el mapa y el chat") {
                            Task { await estado.reiniciar(cuentaNueva: false, pedidoEnCurso: .enCamino); estado.abrir(.seguimiento("p-vivo")) }
                        }
                        Separador()
                        boton("bolsa", "Pedido en la puerta", "El código de entrega") {
                            Task { await estado.reiniciar(cuentaNueva: false, pedidoEnCurso: .llego); estado.abrir(.seguimiento("p-vivo")) }
                        }
                        Separador()
                        boton("estrella", "Pedido entregado", "Calificar") {
                            Task { await estado.reiniciar(cuentaNueva: false, pedidoEnCurso: .entregado); estado.abrir(.calificar("p-vivo")) }
                        }
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 28)
            }
        }
        .background(Color.fondo)
    }

    private func seccion(_ t: String) -> some View { Text(t).rotulo().padding(.top, 20).padding(.bottom, 8) }

    private func caja<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack(spacing: 0) { c() }.padding(.horizontal, 14).caja()
    }

    private func boton(_ i: String, _ t: String, _ b: String, _ a: @escaping () -> Void) -> some View {
        Button { Haptico.tocar(); a() } label: { FilaNav(icono: i, titulo: t, bajada: b) }.buttonStyle(Presionable(escala: 0.99))
    }
}

/// La campana del inicio: lo nuevo del barrio y del pedido.
struct NovedadesHoja: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Capsule().fill(Color.linea2).frame(width: 40, height: 5).frame(maxWidth: .infinity).padding(.top, 10).padding(.bottom, 16)
                Titulo("Novedades", tamano: 26)
                VStack(spacing: 0) {
                    if let p = estado.pedidoActivo {
                        nov("moto", .rojo, "Tu pedido: " + p.estado.titulo.lowercased(), "Tocá para seguirlo en vivo") { estado.abrir(.seguimiento(p.id)) }
                        Separador()
                    }
                    nov("regalo", .mostaza, "Helados Bahía: envío gratis", "Todo el finde, en Chauvín y La Perla") { estado.ir(.local("bahia"), en: .inicio) }
                    Separador()
                    nov("tienda", .neutro, "Nuevo en zum: Pastas Doña Rosa", "Sorrentinos caseros, a 1,3 km") { estado.ir(.local("rosa"), en: .inicio) }
                    Separador()
                    nov("cruz", .verde, "Farmacia Plaza Mitre, hasta las 24", "Mandá la foto de la receta y te la llevan") { estado.ir(.local("mitre"), en: .inicio) }
                }
                .padding(.top, 10)
            }
            .padding(.horizontal, 20).padding(.bottom, 20)
        }
    }

    private func nov(_ i: String, _ t: Ico.Tono, _ a: String, _ b: String, _ accion: @escaping () -> Void) -> some View {
        Button(action: accion) { FilaNav(icono: i, tono: t, titulo: a, bajada: b) }.buttonStyle(Presionable(escala: 0.99))
    }
}
