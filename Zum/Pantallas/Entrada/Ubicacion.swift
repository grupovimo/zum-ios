import SwiftUI

/// c02 · ¿Dónde te lo llevamos?: el mapa con la casa clavada al medio (el mapa se arrastra), el buscador de direcciones,
/// piso e indicaciones y Casa / Trabajo / Otra. Si la dirección queda fuera de la zona, c27 · Sin cobertura.
struct UbicacionPantalla: View {
    var primera: Bool
    var sinCobertura = false
    let alListo: () -> Void
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar

    @State private var elegida = DatosDeMuestra.sugerencias[0]
    @State private var piso = "3.º B"
    @State private var indicaciones = ""
    @State private var tipo = "casa"
    @State private var buscando = false
    @State private var texto = ""
    @State private var arrastre: CGSize = .zero
    @State private var salto = false
    @State private var guardando = false
    @State private var fuera = false
    @FocusState private var focoBusqueda: Bool
    @FocusState private var focoPiso: Bool
    @FocusState private var focoIndicaciones: Bool

    var body: some View {
        ZStack {
            if fuera {
                SinCoberturaVista(direccion: elegida, otra: {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { fuera = false; buscando = true }
                    focoBusqueda = true
                }, retirar: {
                    estado.avisar("Retirar en el local llega en diciembre. Mientras, mirá qué hay.", tipo: .info)
                    terminar()
                }, volver: { withAnimation { fuera = false } })
                .transition(.opacity)
            } else {
                normal.transition(.opacity)
            }
        }
        .background(Color.fondo)
        .task {
            if sinCobertura {
                elegida = DatosDeMuestra.sugerencias[4]
                fuera = true
            }
        }
    }

    private var normal: some View {
        GeometryReader { g in
            let altoMapa = max(260, g.size.height - 330)
            ZStack(alignment: .top) {
                MapaMdP(angulo: -36, costa: 0.84, calles: [CalleMapa(nombre: "Alberti", x: 70, y: 250, angulo: -36),
                                                           CalleMapa(nombre: "Av. Colón", x: 40, y: 420, angulo: 54),
                                                           CalleMapa(nombre: "Bv. Marítimo", x: 282, y: 120, angulo: 74)])
                    .frame(width: g.size.width + 160, height: altoMapa + 160)
                    .offset(x: arrastre.width - 80, y: arrastre.height - 80)
                    .frame(width: g.size.width, height: altoMapa + g.safeAreaInsets.top, alignment: .topLeading)
                    .clipped()
                    .ignoresSafeArea(edges: .top)
                    .gesture(DragGesture()
                        .onChanged { v in arrastre = CGSize(width: max(-80, min(80, v.translation.width)), height: max(-80, min(80, v.translation.height))) }
                        .onEnded { _ in moverPin() })
                VStack(spacing: 0) {
                    Burbuja(texto: "Te lo llevamos acá").padding(.bottom, 8)
                    PinCasa().offset(y: salto ? -14 : 0)
                }
                .padding(.top, altoMapa * 0.42 - 30)
                .allowsHitTesting(false)
                Redondo("ubic", etiqueta: "Usar mi ubicación") {
                    Haptico.tocar()
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { arrastre = .zero }
                    elegir(DatosDeMuestra.sugerencias[0])
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 16)
                .padding(.top, altoMapa - 80)
                arriba.padding(.top, 2)
                VStack { Spacer(); hoja }
                if buscando { busqueda.transition(.opacity) }
            }
        }
    }

    private var arriba: some View {
        HStack(spacing: 10) {
            if !primera { Redondo("atras", etiqueta: "Volver") { cerrar() } }
            Button {
                withAnimation(.easeOut(duration: 0.2)) { buscando = true }
                focoBusqueda = true
            } label: {
                HStack(spacing: 10) {
                    Icono("buscar", tamano: 21).foregroundStyle(Color.texto)
                    Text("Buscar otra dirección").font(.txt(15.5, 600)).foregroundStyle(Color.ter)
                    Spacer()
                }
                .padding(.horizontal, 14).frame(height: 50)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.papel))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.linea, lineWidth: 1.5))
                .sombraAlta()
            }
            .buttonStyle(Presionable(escala: 0.98))
        }
        .padding(.horizontal, 16)
    }

    private var hoja: some View {
        HojaInferior {
            VStack(alignment: .leading, spacing: 0) {
                Text("¿Dónde te lo llevamos?").font(.tit(24)).tracking(-0.5).foregroundStyle(Color.texto)
                HStack(spacing: 12) {
                    Ico("pin", tono: .rojo)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(elegida.calle).font(.tit(17)).foregroundStyle(Color.texto)
                            .contentTransition(.opacity)
                        Text(elegida.barrio + ", Mar del Plata").font(.txt(13.5)).foregroundStyle(Color.sec)
                    }
                    .id(elegida.calle)
                    .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
                }
                .padding(.top, 12)
                HStack(spacing: 10) {
                    campoChico("Piso, depto", texto: $piso, ejemplo: "3.º B", foco: $focoPiso).frame(width: 118)
                    campoChico("Indicaciones", texto: $indicaciones, ejemplo: "Ej.: el timbre no anda, llamá", foco: $focoIndicaciones)
                }
                .padding(.top, 14)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Chip(texto: "Casa", icono: "casa", prendido: tipo == "casa") { tipo = "casa" }
                        Chip(texto: "Trabajo", icono: "trabajo", prendido: tipo == "trabajo") { tipo = "trabajo" }
                        Chip(texto: "Otra", icono: "pin", prendido: tipo == "pin") { tipo = "pin" }
                    }
                }
                .padding(.top, 14).padding(.bottom, 16)
                Button { confirmar() } label: {
                    if guardando { ProgressView().tint(.white) } else { Text("Confirmar dirección") }
                }
                .buttonStyle(.principal)
                .disabled(guardando)
                .padding(.bottom, 8)
            }
        }
    }

    private func campoChico(_ rotulo: String, texto: Binding<String>, ejemplo: String, foco: FocusState<Bool>.Binding) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(rotulo).font(.txtFijo(11.5, 800)).tracking(0.7).textCase(.uppercase).foregroundStyle(Color.sec)
            TextField("", text: texto, prompt: Text(ejemplo).foregroundStyle(Color.ter)).font(.txt(15, 700))
                .foregroundStyle(Color.texto).focused(foco).submitLabel(.done)
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.fondo))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(foco.wrappedValue ? Color.tomateBoton : Color.linea, lineWidth: 1.5))
    }

    private var resultados: [Direccion] {
        let t = DatosDeMuestra.normal(texto)
        guard !t.isEmpty else { return DatosDeMuestra.sugerencias }
        return DatosDeMuestra.sugerencias.filter { DatosDeMuestra.normal($0.calle + " " + $0.barrio).contains(t) }
    }

    private var busqueda: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Redondo("atras", etiqueta: "Cerrar búsqueda") {
                    focoBusqueda = false
                    withAnimation { buscando = false }
                }
                HStack(spacing: 10) {
                    Icono("buscar", tamano: 21).foregroundStyle(Color.texto)
                    TextField("", text: $texto, prompt: Text("Calle y altura").foregroundStyle(Color.ter))
                        .font(.txt(15.5, 700)).foregroundStyle(Color.texto).focused($focoBusqueda).submitLabel(.search)
                }
                .padding(.horizontal, 14).frame(height: 50)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.papel))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.tinta, lineWidth: 2))
            }
            .padding(.horizontal, 16).padding(.top, 2)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(resultados, id: \.calle) { d in
                        Button { elegir(d) } label: {
                            FilaNav(icono: "pin", tono: d.cobertura ? .rojo : .neutro, titulo: d.calle, bajada: d.barrio + ", Mar del Plata", chevron: false)
                        }
                        .buttonStyle(Presionable(escala: 0.99))
                        Separador()
                    }
                    if resultados.isEmpty {
                        Vacio(titulo: "No la encontramos", texto: "Probá con la calle y la altura, como «Alberti 2450».", icono: "pin")
                    }
                }
                .padding(.horizontal, 20).padding(.top, 10)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.fondo.ignoresSafeArea())
    }

    // MARK: - Acciones

    private func moverPin() {
        let otras = DatosDeMuestra.sugerencias.filter { $0.cobertura && $0.calle != elegida.calle }
        if let d = otras.randomElement() { elegir(d, cerrarBusqueda: false) }
    }

    private func elegir(_ d: Direccion, cerrarBusqueda: Bool = true) {
        focoBusqueda = false
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            elegida = d
            if cerrarBusqueda { buscando = false }
        }
        withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) { salto = true }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(220))
            withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) { salto = false }
        }
        Haptico.seleccion()
        if !d.cobertura {
            Task { @MainActor in
                do { try await estado.probarCobertura(d) } catch ErrorZum.sinCobertura {
                    Haptico.aviso()
                    withAnimation(.easeInOut(duration: 0.35)) { fuera = true }
                } catch { estado.avisar(estado.mensaje(error), tipo: .error) }
            }
        }
    }

    private func confirmar() {
        focoPiso = false
        focoIndicaciones = false
        guardando = true
        let nombre = tipo == "casa" ? "Casa" : tipo == "trabajo" ? "Trabajo" : elegida.barrio
        let existente = estado.panel.direcciones.first { $0.calle == elegida.calle }
        let d = Direccion(id: existente?.id ?? "", nombre: existente?.nombre ?? nombre, calle: elegida.calle, piso: piso, barrio: elegida.barrio,
                          indicaciones: indicaciones.isEmpty ? (existente?.indicaciones ?? "") : indicaciones, icono: tipo, cobertura: elegida.cobertura)
        Task { @MainActor in
            defer { guardando = false }
            do {
                try await estado.guardarDireccion(d)
                Haptico.exito()
                terminar()
            } catch ErrorZum.sinCobertura {
                withAnimation { fuera = true }
            } catch {
                estado.avisar(estado.mensaje(error), tipo: .error)
            }
        }
    }

    private func terminar() {
        if primera { alListo() } else { cerrar() }
    }
}

/// c27 · Todavía no llegamos: la zona de reparto marcada en el mapa, el aviso para cuando lleguen y dos salidas.
struct SinCoberturaVista: View {
    let direccion: Direccion
    let otra: () -> Void
    let retirar: () -> Void
    let volver: () -> Void
    @Environment(Estado.self) private var estado
    @State private var late = false

    var body: some View {
        GeometryReader { g in
            let e = g.size.width / 390
            ZStack(alignment: .top) {
                MapaMdP(angulo: -20, paso: 80, costa: 1.2, calles: [CalleMapa(nombre: "Ruta 226", x: 180, y: 250, angulo: -20)])
                    .frame(height: max(300, g.size.height - 360) + g.safeAreaInsets.top)
                    .ignoresSafeArea(edges: .top)
                    .overlay(alignment: .topLeading) {
                        ZStack(alignment: .topLeading) {
                            Ellipse().fill(Color.tomate.opacity(0.10))
                                .overlay(Ellipse().strokeBorder(Color.tomate.opacity(0.55), style: StrokeStyle(lineWidth: 2.5, dash: late ? [8, 6] : [8, 0])))
                                .frame(width: 420 * e, height: 400 * e)
                            Text("Llegamos hasta acá").font(.tit(13)).foregroundStyle(Color.tomateTexto)
                                .padding(.horizontal, 8).padding(.vertical, 5)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.papel))
                                .offset(x: 40 * e, y: 150 * e)
                        }
                        .offset(x: 150 * e, y: -40 * e)
                        .ignoresSafeArea(edges: .top)
                    }
                    .clipped()
                PinCasa()
                    .scaleEffect(late ? 1.06 : 1, anchor: .bottom)
                    .position(x: 84 * e, y: 330 * e - 22)
                Redondo("atras", etiqueta: "Volver", accion: volver)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 16).padding(.top, 2)
                VStack {
                    Spacer()
                    HojaInferior {
                        VStack(alignment: .leading, spacing: 0) {
                            Titulo("Todavía no llegamos a " + direccion.barrio, tamano: 27)
                            Text("Estamos abriendo de a un barrio. Te faltan unos 9" + Formato.nbsp + "km para la zona de reparto.")
                                .parrafo().padding(.top, 6)
                            HStack(spacing: 12) {
                                Ico("campana", tono: .mostaza)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Avisame cuando lleguen").font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                                    Text("Un solo aviso, nada más").font(.txt(13)).foregroundStyle(Color.sec)
                                }
                                Spacer()
                                Interruptor(activo: Binding(get: { estado.panel.avisarCobertura },
                                                            set: { v in Task { await estado.avisarCobertura(v) } }),
                                            etiqueta: "Avisame cuando lleguen")
                            }
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.fondo))
                            .padding(.top, 16)
                            VStack(spacing: 10) {
                                Button("Usar otra dirección", action: otra).buttonStyle(.choco)
                                Button(action: retirar) { Label { Text("Ver locales para retirar") } icon: { Icono("tienda", tamano: 20) } }
                                    .buttonStyle(.secundario)
                            }
                            .padding(.top, 16).padding(.bottom, 8)
                        }
                    }
                }
            }
        }
        .onAppear { withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { late = true } }
    }
}
