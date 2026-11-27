import SwiftUI

/// c20 · Farmacia: la receta (foto simulada o digital) que revisa la farmacéutica, la venta libre y la promesa de privacidad.
struct FarmaciaPantalla: View {
    let localID: String
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var digital = false

    var body: some View {
        if let l = estado.local(localID) { contenido(l) } else { Vacio(titulo: "Esta farmacia ya no está", texto: "", icono: "cruz") }
    }

    private func contenido(_ l: Local) -> some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Redondo("atras", etiqueta: "Volver") { cerrar() }
                    LogoVista(logo: l.logo)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(l.nombre).font(.tit(19)).foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.8)
                        Text((l.horario ?? "Abierta") + " · \(l.minutos) min").font(.txt(13, 700)).foregroundStyle(Color.sec)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16).padding(.bottom, 12)
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        receta(l)
                        EncabezadoSeccion(titulo: "Venta libre", accion: "Ver todo") {}
                        VStack(spacing: 0) {
                            ForEach(Array(l.productos.enumerated()), id: \.element.id) { i, p in
                                if i > 0 { Separador() }
                                fila(p, l)
                            }
                        }
                        .padding(.horizontal, 14)
                        .caja()
                        .padding(.top, 10)
                        HStack(alignment: .top, spacing: 8) {
                            Icono("escudo", tamano: 18).foregroundStyle(Color.ok)
                            Text("Los remedios con receta los entrega el local. Tu receta la ve sólo la farmacia.")
                                .font(.txt(13)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.top, 14)
                        Color.clear.frame(height: 100)
                    }
                    .padding(.horizontal, 20)
                }
            }
            if estado.carrito.localID == l.id && !estado.carrito.vacio {
                BarraCarrito(cantidad: estado.carrito.cantidad, total: estado.carrito.subtotal) { estado.abrir(.carrito) }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: estado.carrito.cantidad)
        .background(Color.fondo)
        .confirmarCambioDeLocal("farmacia")
        .sheet(isPresented: $digital) {
            RecetaDigitalHoja(localID: localID).presentationDetents([.medium]).presentationCornerRadius(28).presentationBackground(Color.fondo)
        }
        .task(id: estado.receta?.estado) {
            while estado.receta?.estado == .revision && !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(1500))
                await estado.actualizarReceta()
            }
        }
    }

    private func receta(_ l: Local) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                Ico("receta", tono: .verde)
                VStack(alignment: .leading, spacing: 3) {
                    Text("¿Tenés receta?").font(.tit(18)).foregroundStyle(Color.texto)
                    Text("Sacale una foto. La farmacéutica del local la revisa y te confirma el precio.")
                        .font(.txt(13.5)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: 10) {
                Button { estado.abrir(.camaraReceta(l.id)) } label: { Label { Text("Sacar foto") } icon: { Icono("camara", tamano: 19) } }
                    .buttonStyle(BotonZum(tipo: .choco, chico: true)).frame(maxWidth: .infinity)
                Button { digital = true } label: { Label { Text("Receta digital") } icon: { Icono("documento", tamano: 19) } }
                    .buttonStyle(BotonZum(tipo: .secundario, chico: true)).frame(maxWidth: .infinity)
            }
            .padding(.top, 14)
            if let r = estado.receta { estadoReceta(r, l).padding(.top, 14).transition(.move(edge: .top).combined(with: .opacity)) }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.papel).sombra())
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: estado.receta)
    }

    @ViewBuilder private func estadoReceta(_ r: Receta, _ l: Local) -> some View {
        if r.estado == .revision {
            HStack(spacing: 12) {
                RecetaMini().frame(width: 44, height: 56)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Receta del " + Fecha.corta(r.fecha)).font(.txt(14.5, 800)).foregroundStyle(Color.texto)
                    Text("La está revisando " + r.farmaceutica + ", farmacéutica · 5 min").font(.txt(12.5, 700)).foregroundStyle(Color.mostazaTinta)
                }
                Spacer(minLength: 4)
                Etiqueta("En revisión")
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.mostazaSuave))
        } else {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    RecetaMini().frame(width: 44, height: 56)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(r.farmaceutica + " la aprobó").font(.txt(14.5, 800)).foregroundStyle(Color.okTinta)
                        Text(r.remedio ?? "").font(.txt(12.5, 700)).foregroundStyle(Color.okTinta)
                    }
                    Spacer(minLength: 4)
                    Text(Formato.plata(r.precio ?? 0)).precio(16, color: .okTinta)
                }
                Button("Sumar al pedido") {
                    let it = ItemCarrito(id: UUID().uuidString, productoID: "receta-" + r.id, nombre: "Receta: " + (r.remedio ?? "remedio"),
                                         foto: "prod-ibuprofeno", detalle: "Con receta del " + Fecha.corta(r.fecha), unitario: r.precio ?? 0, cantidad: 1)
                    if estado.sumar(it, de: l.id, origen: "farmacia") { estado.avisar("Sumamos la receta a tu pedido.") }
                }
                .buttonStyle(BotonZum(tipo: .principal, chico: true))
                .disabled(estado.cantidadEnCarrito("receta-" + r.id, local: l.id) > 0)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.okSuave))
        }
    }

    private func fila(_ p: Producto, _ l: Local) -> some View {
        let n = estado.cantidadEnCarrito(p.id, local: l.id)
        return HStack(spacing: 12) {
            Image(p.foto).resizable().scaledToFit().modifier(Multiplicar()).frame(width: 48, height: 48)
                .background(Color.crema2).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(p.nombre).font(.txt(15.5, 800)).foregroundStyle(Color.texto).lineLimit(1)
                Text(p.unidad ?? "").font(.txt(13.5)).foregroundStyle(Color.sec).lineLimit(1)
            }
            Spacer(minLength: 4)
            Text(Formato.plata(p.precio)).font(.txt(15.5, 800)).monospacedDigit().foregroundStyle(Color.texto)
            if n > 0 {
                Cantidad(valor: n, chico: true) { d in if d > 0 { estado.sumarRapido(p, de: l, origen: "farmacia") } else { estado.sacarUno(p.id) } }
                    .transition(.scale.combined(with: .opacity))
            } else {
                Redondo("mas", etiqueta: "Agregar " + p.nombre, tamano: 36) { estado.sumarRapido(p, de: l, origen: "farmacia") }
            }
        }
        .frame(minHeight: 62)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: n)
    }
}

/// La receta en miniatura (.estado .doc): renglones y «Rp/» en azul.
struct RecetaMini: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.white).sombra()
            VStack(alignment: .leading, spacing: 4) {
                ForEach(0..<5, id: \.self) { _ in Rectangle().fill(Color(UIColor(hex: 0xD8CBBE))).frame(height: 2) }
            }
            .padding(.horizontal, 7).padding(.top, 9)
            Text("Rp/").font(.tit(10, 800)).italic().foregroundStyle(Color(UIColor(hex: 0x2F4FB5)))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading).padding(5)
        }
        .accessibilityHidden(true)
    }
}

/// «Sacar foto»: el visor (simulado) con la receta encuadrada, el disparador y «Usar esta foto».
struct CamaraRecetaPantalla: View {
    let localID: String
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var sacada = false
    @State private var flash = false
    @State private var subiendo = false
    @State private var respira = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { cerrar() } label: { Icono("x", tamano: 22).foregroundStyle(.white).frame(width: 44, height: 44) }
                        .accessibilityLabel("Cerrar")
                    Spacer()
                    Text(sacada ? "¿Se lee bien?" : "Encuadrá la receta").font(.txt(16, 800)).foregroundStyle(.white)
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }
                .padding(.horizontal, 12)
                Spacer()
                papel
                    .rotationEffect(.degrees(sacada ? 0 : -3))
                    .scaleEffect(sacada ? 0.92 : (respira ? 1.01 : 0.99))
                    .overlay {
                        if !sacada {
                            RoundedRectangle(cornerRadius: 18).strokeBorder(Color.white.opacity(0.85), style: StrokeStyle(lineWidth: 3, dash: [26, 200]))
                                .padding(-14)
                        }
                    }
                Spacer()
                if sacada {
                    HStack(spacing: 12) {
                        Button("Otra") { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { sacada = false } }
                            .buttonStyle(.secundario)
                        Button { subir() } label: { if subiendo { ProgressView().tint(.white) } else { Text("Usar esta foto") } }
                            .buttonStyle(.principal).disabled(subiendo)
                    }
                    .padding(.horizontal, 20).padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    Button { disparar() } label: {
                        Circle().strokeBorder(.white, lineWidth: 4).frame(width: 78, height: 78)
                            .overlay(Circle().fill(.white).padding(8))
                    }
                    .buttonStyle(Presionable(escala: 0.9))
                    .accessibilityLabel("Sacar foto")
                    .padding(.bottom, 20)
                }
                Text("La ve sólo la farmacia. No queda en tu teléfono.").font(.txt(12.5, 600)).foregroundStyle(.white.opacity(0.7)).padding(.bottom, 8)
            }
            if flash { Color.white.ignoresSafeArea().transition(.opacity) }
        }
        .onAppear { withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { respira = true } }
    }

    private var papel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dra. Inés Larrea").font(.tit(15, 800)).foregroundStyle(Color(UIColor(hex: 0x2F4FB5)))
                    Text("Clínica · M.P. 41.203").font(.txtFijo(10, 600)).foregroundStyle(.gray)
                }
                Spacer()
                Text(Fecha.corta(.now)).font(.txtFijo(11, 700)).foregroundStyle(.gray)
            }
            Text("Rp/").font(.tit(26, 800)).italic().foregroundStyle(Color(UIColor(hex: 0x2F4FB5)))
            Text("Amoxicilina 500 mg\n1 caja x 16 comp.\nCada 8 h por 5 días").font(.system(size: 17, weight: .medium, design: .serif)).italic()
                .foregroundStyle(Color(UIColor(hex: 0x1C2B5A)))
            ForEach(0..<3, id: \.self) { _ in Rectangle().fill(Color(UIColor(hex: 0xDDD3C8))).frame(height: 1.5) }
            HStack { Spacer(); Text("~ Larrea").font(.system(size: 22, weight: .regular, design: .serif)).italic().foregroundStyle(Color(UIColor(hex: 0x2F4FB5))) }
        }
        .padding(20)
        .frame(width: 270)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color(UIColor(hex: 0xFBF8F2))))
        .shadow(color: .black.opacity(0.5), radius: 20, y: 10)
        .accessibilityLabel("La receta, encuadrada")
    }

    private func disparar() {
        Haptico.firme()
        withAnimation(.easeOut(duration: 0.08)) { flash = true }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(120))
            withAnimation(.easeIn(duration: 0.35)) { flash = false }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { sacada = true }
        }
    }

    private func subir() {
        subiendo = true
        Task { @MainActor in
            defer { subiendo = false }
            do {
                try await estado.subirReceta(localID: localID)
                Haptico.exito()
                cerrar()
                estado.avisar("Le mandamos la receta a la farmacia.")
            } catch {
                estado.avisar(estado.mensaje(error), tipo: .error)
            }
        }
    }
}

/// «Receta digital»: el código de la receta electrónica.
struct RecetaDigitalHoja: View {
    let localID: String
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var codigo = ""
    @State private var enviando = false
    @FocusState private var foco: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color.linea2).frame(width: 40, height: 5).frame(maxWidth: .infinity).padding(.top, 10).padding(.bottom, 16)
            Titulo("Receta digital", tamano: 26)
            Text("Escribí el número que te mandó tu médico o tu obra social.").parrafo(14.5).padding(.top, 6)
            Campo(placeholder: "Ej.: 2611 4471 9930", texto: $codigo, icono: "documento", teclado: .numberPad, foco: $foco).padding(.top, 16)
            Spacer(minLength: 12)
            Button {
                enviando = true
                Task { @MainActor in
                    defer { enviando = false }
                    do { try await estado.subirReceta(localID: localID); cerrar(); estado.avisar("Le mandamos la receta a la farmacia.") }
                    catch { estado.avisar(estado.mensaje(error), tipo: .error) }
                }
            } label: { if enviando { ProgressView().tint(.white) } else { Text("Mandar a la farmacia") } }
            .buttonStyle(.principal)
            .disabled(Formato.digitos(codigo).count < 8 || enviando)
        }
        .padding(.horizontal, 20).padding(.bottom, 12)
        .onAppear { foco = true }
    }
}
