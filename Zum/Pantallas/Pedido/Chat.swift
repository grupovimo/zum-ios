import SwiftUI

/// c13 · Chat con el repartidor: el pedido arriba, las líneas del sistema, las burbujas, respuestas rápidas y los números ocultos.
struct ChatPantalla: View {
    let pedidoID: String
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var texto = ""
    @State private var llamar = false
    @FocusState private var foco: Bool

    var body: some View {
        let p = estado.pedido(pedidoID)
        let rep = p?.repartidor
        let mensajes = estado.mensajes[pedidoID] ?? []
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Redondo("atras", etiqueta: "Volver") { cerrar() }
                Avatar(iniciales: rep?.iniciales ?? "", tono: 0)
                VStack(alignment: .leading, spacing: 0) {
                    Text(rep?.nombre ?? "").font(.tit(17)).foregroundStyle(Color.texto)
                    Text(subtitulo(p)).font(.txt(13, 700)).foregroundStyle(Color.ok)
                }
                Spacer()
                Redondo("tel", etiqueta: "Llamar") { llamar = true }
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
            .overlay(alignment: .bottom) { Separador() }
            ScrollViewReader { lector in
                ScrollView {
                    VStack(spacing: 8) {
                        if let p { tarjetaPedido(p).padding(.bottom, 8) }
                        ForEach(mensajes) { m in burbuja(m).id(m.id).transition(.move(edge: .bottom).combined(with: .opacity)) }
                        if mensajes.isEmpty {
                            Text("Cuando \(rep?.nombre ?? "quien reparte") retire tu pedido, le podés escribir acá.")
                                .font(.txt(13.5)).foregroundStyle(Color.sec).multilineTextAlignment(.center).padding(.top, 30)
                        }
                        Text("Los números de los dos quedan ocultos.").font(.txt(12, 600)).foregroundStyle(Color.sec)
                            .padding(.top, 16).padding(.bottom, 4).id("fin")
                    }
                    .padding(.horizontal, 20).padding(.top, 14)
                    .frame(maxWidth: .infinity)
                }
                .defaultScrollAnchor(.bottom)
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: mensajes.count) { _, _ in withAnimation(.easeOut(duration: 0.3)) { lector.scrollTo("fin", anchor: .bottom) } }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(["Ya bajo", "Dejalo en portería", "¡Gracias!"], id: \.self) { r in
                        Chip(texto: r, alto: 36) { Task { await estado.enviar(r, pedidoID: pedidoID) } }
                    }
                }
                .padding(.horizontal, 20)
            }
            .padding(.bottom, 10)
            HStack(spacing: 10) {
                TextField("", text: $texto, prompt: Text("Escribile a \(rep?.nombre ?? "")…").foregroundStyle(Color.ter), axis: .vertical)
                    .font(.txt(15.5, 600)).foregroundStyle(Color.texto).lineLimit(1...4).focused($foco)
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 23, style: .continuous).fill(Color.fondo))
                    .overlay(RoundedRectangle(cornerRadius: 23, style: .continuous).strokeBorder(Color.linea, lineWidth: 1.5))
                Button {
                    let t = texto
                    texto = ""
                    Task { await estado.enviar(t, pedidoID: pedidoID) }
                } label: {
                    Icono("enviar", tamano: 20).foregroundStyle(.white).frame(width: 46, height: 46).background(Circle().fill(Color.tomateBoton))
                }
                .buttonStyle(Presionable(escala: 0.88))
                .disabled(texto.trimmingCharacters(in: .whitespaces).isEmpty)
                .opacity(texto.trimmingCharacters(in: .whitespaces).isEmpty ? 0.6 : 1)
                .accessibilityLabel("Mandar")
            }
            .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 8)
            .background(Color.papel.ignoresSafeArea(edges: .bottom))
            .overlay(alignment: .top) { Separador() }
        }
        .background(Color.fondo)
        .confirmationDialog("Llamar a " + (rep?.nombre ?? ""), isPresented: $llamar, titleVisibility: .visible) {
            Button("Llamar") { estado.avisar("Llamando a \(rep?.nombre ?? "") por una línea protegida.", tipo: .info) }
            Button("Cancelar", role: .cancel) {}
        } message: { Text("Los números de los dos quedan ocultos.") }
        .task {
            while !Task.isCancelled {
                await estado.cargarMensajes(pedidoID)
                try? await Task.sleep(for: .milliseconds(1200))
            }
        }
    }

    private func subtitulo(_ p: Pedido?) -> String {
        guard let p else { return "" }
        switch p.estado {
        case .enCamino: return "Llega en \(max(1, Int((1 - p.recorrido) * 9 + 0.5))) min"
        case .llego: return "Está en la puerta"
        case .entregado: return "Entregado"
        default: return "Retira en un rato"
        }
    }

    private func tarjetaPedido(_ p: Pedido) -> some View {
        Button { cerrar() } label: {
            HStack(spacing: 12) {
                if let l = estado.local(p.localID) { LogoVista(logo: l.logo) }
                VStack(alignment: .leading, spacing: 1) {
                    Text("Pedido \(p.numero) · \(estado.local(p.localID)?.nombre ?? "")").font(.txt(15, 800)).foregroundStyle(Color.texto)
                    Text("\(p.estado.titulo) · llega \(Fecha.hora(p.llegaDesde.addingTimeInterval(3 * 60)))").font(.txt(13)).foregroundStyle(Color.sec)
                }
                Spacer()
                Icono("sig", tamano: 20).foregroundStyle(Color.sec)
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .caja()
        }
        .buttonStyle(Presionable(escala: 0.99))
    }

    @ViewBuilder private func burbuja(_ m: Mensaje) -> some View {
        if m.sistema {
            HStack(spacing: 6) {
                if let i = m.icono { Icono(i, tamano: 14) }
                Text(m.texto).font(.txt(12.5, 700))
            }
            .foregroundStyle(Color.sec)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.crema2))
            .padding(.vertical, 4)
        } else {
            VStack(alignment: m.deMi ? .trailing : .leading, spacing: 3) {
                Text(m.texto).font(.txt(15.5)).foregroundStyle(m.deMi ? Color.sobreTinta : Color.texto)
                Text(Fecha.hora(m.hora) + (m.deMi ? " · Leído" : "")).font(.txt(11.5, 600))
                    .foregroundStyle(m.deMi ? Color.cremaSobreChoco : Color.sec)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: m.deMi ? 20 : 6, bottomTrailingRadius: m.deMi ? 6 : 20,
                                       topTrailingRadius: 20, style: .continuous)
                    .fill(m.deMi ? Color.tinta : Color.papel)
                    .modifier(SombraSi(activa: !m.deMi))
            )
            .frame(maxWidth: 300, alignment: m.deMi ? .trailing : .leading)
            .frame(maxWidth: .infinity, alignment: m.deMi ? .trailing : .leading)
        }
    }
}

/// c15 · Entregado: «¡Que lo disfruten!», estrellas para la comida y para el reparto, propina extra y reclamo a mano.
struct EntregadoPantalla: View {
    let pedidoID: String
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var comida = 5
    @State private var reparto = 4
    @State private var etiquetas: Set<String> = ["Llegó caliente", "Rica"]
    @State private var extra: Centavos = 0
    @State private var comentario = ""
    @State private var enviando = false
    @State private var otra = false
    @State private var textoOtra = ""
    @FocusState private var foco: Bool

    private var opcionesComida: [String] {
        comida >= 4 ? ["Llegó caliente", "Rica", "Buena porción", "Bien embalado"] : ["Llegó frío", "Faltó algo", "Poca porción", "No era lo que pedí"]
    }

    var body: some View {
        let p = estado.pedido(pedidoID)
        let l = p.flatMap { estado.local($0.localID) }
        VStack(spacing: 0) {
            HStack {
                Color.clear.frame(width: 44, height: 44)
                Spacer()
                Etiqueta("Entregado " + Fecha.hora(p?.llegaDesde.addingTimeInterval(120) ?? .now), tono: .verde, icono: "tilde")
                Spacer()
                Redondo("x", etiqueta: "Cerrar") { cerrar() }
            }
            .padding(.horizontal, 16).frame(height: 52)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Titulo("¡Que lo disfruten!", tamano: 30).padding(.top, 4)
                    Text("Contanos cómo estuvo. Lo leen el local y \(p?.repartidor?.nombre ?? "quien repartió").").parrafo().padding(.top, 6)
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 12) {
                            if let l { LogoVista(logo: l.logo) }
                            VStack(alignment: .leading, spacing: 0) {
                                Text("La comida").font(.tit(16)).foregroundStyle(Color.texto)
                                Text(l?.nombre ?? "").font(.txt(13, 600)).foregroundStyle(Color.sec)
                            }
                        }
                        Estrellas(valor: $comida).padding(.top, 12)
                        FlowLayout(espacio: 8) {
                            ForEach(opcionesComida, id: \.self) { t in
                                Chip(texto: t, prendido: etiquetas.contains(t), alto: 34) {
                                    if etiquetas.contains(t) { etiquetas.remove(t) } else { etiquetas.insert(t) }
                                }
                            }
                        }
                        .padding(.top, 12)
                    }
                    .padding(16).caja().padding(.top, 18)
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 12) {
                            Avatar(iniciales: p?.repartidor?.iniciales ?? "", tono: 0)
                            VStack(alignment: .leading, spacing: 0) {
                                Text("El reparto").font(.tit(16)).foregroundStyle(Color.texto)
                                Text("\(p?.repartidor?.nombre ?? "") · ya tiene \(Formato.plata(p?.propina ?? 0)) de propina")
                                    .font(.txt(13, 600)).foregroundStyle(Color.sec)
                            }
                        }
                        Estrellas(valor: $reparto).padding(.top, 12)
                        Text("¿Le sumás algo más?").font(.tit(15)).foregroundStyle(Color.texto).padding(.top, 14)
                        HStack(spacing: 8) {
                            ForEach([0, 50_000, 100_000], id: \.self) { c in
                                Button(c == 0 ? "No" : Formato.plata(c)) { Haptico.seleccion(); withAnimation { extra = c } }
                                    .font(.txt(15, 800)).buttonStyle(BotonOpcion(on: extra == c, alto: 44))
                            }
                            let esOtra = ![0, 50_000, 100_000].contains(extra)
                            Button(esOtra ? Formato.plata(extra) : "Otra") { textoOtra = ""; otra = true }
                                .font(.txt(15, 800)).buttonStyle(BotonOpcion(on: esOtra, alto: 44))
                        }
                        .padding(.top, 12)
                    }
                    .padding(16).caja().padding(.top, 12)
                    HStack(spacing: 10) {
                        Icono("editar", tamano: 19).foregroundStyle(Color.texto)
                        TextField("", text: $comentario, prompt: Text("Contale algo al local (opcional)").foregroundStyle(Color.ter), axis: .vertical)
                            .font(.txt(14.5, 600)).foregroundStyle(Color.texto).lineLimit(1...4).focused($foco)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 13)
                    .cajaBorde(radio: 14, color: foco ? .tomateBoton : .linea, ancho: foco ? 2 : 1.5)
                    .padding(.top, 12)
                    Button {
                        cerrar()
                        estado.ir(.ayuda(pedidoID), en: .cuenta)
                    } label: {
                        FilaNav(icono: "alerta", tono: .rojo, titulo: "¿Faltó algo o llegó mal?", bajada: "Si fue culpa nuestra, te lo devolvemos al toque", alto: 52)
                    }
                    .buttonStyle(Presionable(escala: 0.99))
                    .padding(.top, 6)
                }
                .padding(.horizontal, 20).padding(.bottom, 20)
            }
            .scrollDismissesKeyboard(.interactively)
            Button { enviar() } label: { if enviando { ProgressView().tint(.white) } else { Text(extra > 0 ? "Enviar y sumar " + Formato.plata(extra) : "Enviar") } }
                .buttonStyle(.principal)
                .disabled(enviando)
                .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 10)
                .background(LinearGradient(colors: [Color.fondo.opacity(0), Color.fondo], startPoint: .top, endPoint: .init(x: 0.5, y: 0.22)))
        }
        .background(Color.fondo)
        .onChange(of: comida) { _, n in
            etiquetas = etiquetas.filter { opcionesComida.contains($0) }
            if n <= 3 { Haptico.aviso() }
        }
        .alert("¿Cuánto le sumás?", isPresented: $otra) {
            TextField("Ej.: 1500", text: $textoOtra).keyboardType(.numberPad)
            Button("Listo") { if let n = Int(Formato.digitos(textoOtra)) { extra = min(n, 50_000) * 100 } }
            Button("Cancelar", role: .cancel) {}
        } message: { Text("Va entera para quien repartió.") }
    }

    private func enviar() {
        enviando = true
        Task { @MainActor in
            defer { enviando = false }
            do {
                try await estado.calificar(pedidoID, comida: comida, reparto: reparto, etiquetas: Array(etiquetas), propinaExtra: extra, comentario: comentario)
                cerrar()
                estado.avisar("¡Gracias! Se lo contamos al local y a \(estado.pedido(pedidoID)?.repartidor?.nombre ?? "quien repartió").")
            } catch {
                estado.avisar(estado.mensaje(error), tipo: .error)
            }
        }
    }
}

/// Cinco estrellas de 40 que se tocan (con un rebote).
struct Estrellas: View {
    @Binding var valor: Int
    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...5, id: \.self) { i in
                Button {
                    Haptico.seleccion()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { valor = i }
                } label: {
                    Icono("estrella", tamano: 40, trazo: 1.4, lleno: true)
                        .foregroundStyle(i <= valor ? Color.mostaza : Color.crema2)
                        .overlay(Icono("estrella", tamano: 40, trazo: 1.4).foregroundStyle(i <= valor ? Color.estrella : Color.linea2))
                        .scaleEffect(i == valor ? 1.12 : 1)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(i) estrellas")
                .accessibilityAddTraits(i == valor ? .isSelected : [])
            }
        }
        .accessibilityElement(children: .contain)
    }
}
