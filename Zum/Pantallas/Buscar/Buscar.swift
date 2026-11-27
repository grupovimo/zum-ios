import SwiftUI

/// c06 · Búsqueda: el buscador con foco, Platos / Locales, filtros (precio, abierto, envío) y los resultados
/// con el local de cada plato. Sin texto, lo más buscado del barrio y los rubros.
struct BuscarPantalla: View {
    @Environment(Estado.self) private var estado
    @State private var texto = ""
    @State private var resultados: [Resultado] = []
    @State private var buscando = false
    @State private var error: String?
    @State private var modo = 0
    @State private var tarea: Task<Void, Never>?
    @FocusState private var foco: Bool
    @AppStorage("buscados") private var buscadosGuardados = "milanesa|helado de dulce de leche"

    var body: some View {
        VStack(spacing: 0) {
            arriba
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if texto.count < 2 { sugerencias } else { resultadosVista }
                }
                .padding(.horizontal, 20).padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.fondo)
        .confirmarCambioDeLocal("buscar")
        .onChange(of: texto) { _, _ in programar() }
        .onChange(of: estado.pestana) { _, p in if p == .buscar && texto.isEmpty { foco = true } }
        .task {
            if let t = Arranque.textoBusqueda, texto.isEmpty { texto = t }
        }
    }

    // MARK: - Arriba

    private var arriba: some View {
        HStack(spacing: 10) {
            Redondo("atras", etiqueta: "Volver al inicio") {
                if texto.isEmpty { estado.pestana = .inicio } else { texto = ""; foco = false }
            }
            HStack(spacing: 10) {
                Icono("buscar", tamano: 21).foregroundStyle(Color.texto)
                TextField("", text: $texto, prompt: Text("Pizza, farmacia, helado…").foregroundStyle(Color.ter))
                    .font(.txt(15.5, 700)).foregroundStyle(Color.texto).tint(Color.tomate)
                    .focused($foco).submitLabel(.search).autocorrectionDisabled()
                    .onSubmit(guardarBuscado)
                if !texto.isEmpty {
                    Button { texto = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Color.ter) }
                        .accessibilityLabel("Borrar")
                }
            }
            .padding(.horizontal, 14).frame(height: 50)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.papel))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(foco ? Color.tinta : Color.linea, lineWidth: foco ? 2 : 1.5))
        }
        .padding(.horizontal, 16).padding(.top, 2).padding(.bottom, 4)
    }

    // MARK: - Sin texto

    private var buscados: [String] { buscadosGuardados.split(separator: "|").map(String.init).filter { !$0.isEmpty } }

    @ViewBuilder private var sugerencias: some View {
        if !buscados.isEmpty {
            EncabezadoSeccion(titulo: "Lo último que buscaste", accion: "Borrar") { buscadosGuardados = "" }
            VStack(spacing: 0) {
                ForEach(buscados, id: \.self) { b in
                    Button { texto = b } label: {
                        HStack(spacing: 12) {
                            Icono("reloj", tamano: 20).foregroundStyle(Color.sec)
                            Text(b).font(.txt(15.5, 700)).foregroundStyle(Color.texto)
                            Spacer()
                            Icono("girar", tamano: 18).foregroundStyle(Color.sec).rotationEffect(.degrees(-90))
                        }
                        .frame(minHeight: 50).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Separador()
                }
            }
        }
        EncabezadoSeccion(titulo: "Lo más pedido en " + (estado.direccion?.barrio ?? "tu barrio"))
        FlowChips(items: ["milanesa", "pizza", "helado", "empanadas", "sushi", "ibuprofeno", "medialunas", "hamburguesa"]) { texto = $0 }
            .padding(.top, 10)
        EncabezadoSeccion(titulo: "Rubros")
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(estado.panel.categorias) { c in
                Button { estado.ir(.categoria(c.id)) } label: {
                    HStack(spacing: 10) {
                        Image(c.foto).resizable().scaledToFill().frame(width: 52, height: 52).modifier(Multiplicar())
                            .frame(width: 44, height: 44).background(Color.crema2)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        Text(c.nombre).font(.txt(15, 800)).foregroundStyle(Color.texto)
                        Spacer(minLength: 0)
                    }
                    .padding(8).caja(radio: 18)
                }
                .buttonStyle(Presionable(escala: 0.97))
            }
        }
        .padding(.top, 10)
    }

    // MARK: - Resultados

    private var filtrados: [Resultado] {
        let f = estado.filtrosBusqueda
        var r = resultados.filter { x in
            guard let l = estado.local(x.localID) else { return false }
            if let m = f.precioMaximo, x.producto.precio > m { return false }
            if f.abierto && !l.abierto { return false }
            if f.envioGratis && !l.envioGratis { return false }
            if f.rapido && l.minutos > 30 { return false }
            return true
        }
        switch f.orden {
        case .relevancia: break
        case .cerca: r.sort { (estado.local($0.localID)?.metros ?? 0) < (estado.local($1.localID)?.metros ?? 0) }
        case .barato: r.sort { $0.producto.precio < $1.producto.precio }
        }
        return r
    }

    private var localesEncontrados: [Local] {
        var vistos = Set<String>()
        let t = DatosDeMuestra.normal(texto)
        var ls = filtrados.compactMap { estado.local($0.localID) }.filter { vistos.insert($0.id).inserted }
        for l in estado.panel.locales where DatosDeMuestra.normal(l.nombre + " " + l.rubro).contains(t) && vistos.insert(l.id).inserted { ls.append(l) }
        return ls
    }

    @ViewBuilder private var resultadosVista: some View {
        let platos = filtrados
        let locales = localesEncontrados
        HStack(spacing: 4) {
            segmento("Platos · \(platos.count)", 0)
            segmento("Locales · \(locales.count)", 1)
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.crema2))
        .padding(.top, 14)
        chips.padding(.top, 12).padding(.bottom, 4)
        if let e = error {
            Vacio(titulo: "No pudimos buscar", texto: e, icono: "sinwifi", accion: "Reintentar") { programar() }
        } else if buscando && resultados.isEmpty {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) { Esqueleto(alto: 16).frame(width: 180); Esqueleto(alto: 12); Esqueleto(alto: 12).frame(width: 120) }
                    Esqueleto(alto: 104, radio: 18).frame(width: 104)
                }
                .padding(.vertical, 16)
            }
        } else if modo == 0 {
            if platos.isEmpty {
                Vacio(titulo: "No encontramos «" + texto + "»", texto: resultados.isEmpty ? "Probá con otra palabra, como «pizza» o «helado»." : "Hay resultados, pero no con esos filtros.",
                      icono: "buscar", accion: resultados.isEmpty ? nil : "Sacar filtros") { estado.filtrosBusqueda = FiltrosBusqueda(precioMaximo: nil, abierto: false) }
            }
            LazyVStack(spacing: 0) {
                ForEach(platos) { r in
                    if let l = estado.local(r.localID) {
                        FilaProducto(producto: r.producto, cantidad: estado.cantidadEnCarrito(r.producto.id, local: l.id),
                                     etiquetaExtra: AnyView(l.envioGratis ? Etiqueta("Envío gratis", tono: .verde) : Etiqueta("\(l.minutos) min", tono: .neutra)),
                                     deLocal: l, alTocar: { abrir(r, l) }, alSumar: { sumar(r.producto, l) })
                        Separador()
                    }
                }
            }
        } else {
            LazyVStack(spacing: 22) {
                ForEach(locales) { l in
                    TarjetaLocal(local: l, alto: 136, alTocar: { estado.ir(.local(l.id)) }, alFavorito: { Task { await estado.favorito(l.id) } })
                }
            }
            .padding(.top, 12)
        }
    }

    private func segmento(_ t: String, _ i: Int) -> some View {
        Button {
            Haptico.seleccion()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { modo = i }
        } label: {
            Text(t).font(.txt(14.5, 800)).foregroundStyle(modo == i ? Color.texto : Color.sec)
                .frame(maxWidth: .infinity).frame(height: 38)
                .background { if modo == i { RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color.papel).sombra() } }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(modo == i ? .isSelected : [])
    }

    private var chips: some View {
        @Bindable var e = estado
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Chip(texto: "Filtros", icono: "filtro", prendido: estado.filtrosBusqueda.cuantos > 0, numero: estado.filtrosBusqueda.cuantos) {
                    estado.abrir(.filtros)
                }
                if let m = estado.filtrosBusqueda.precioMaximo {
                    Chip(texto: "Hasta " + Formato.plata(m), prendido: true) { e.filtrosBusqueda.precioMaximo = nil }
                }
                Chip(texto: "Abierto ahora", prendido: estado.filtrosBusqueda.abierto) { e.filtrosBusqueda.abierto.toggle() }
                Chip(texto: "Envío gratis", prendido: estado.filtrosBusqueda.envioGratis) { e.filtrosBusqueda.envioGratis.toggle() }
                Chip(texto: "Hasta 30 min", prendido: estado.filtrosBusqueda.rapido) { e.filtrosBusqueda.rapido.toggle() }
            }
            .padding(.horizontal, 20)
            .animation(.spring(response: 0.3, dampingFraction: 0.85), value: estado.filtrosBusqueda)
        }
        .padding(.horizontal, -20)
    }

    // MARK: - Acciones

    private func programar() {
        tarea?.cancel()
        let t = texto
        guard t.count >= 2 else { resultados = []; error = nil; return }
        tarea = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            buscando = true
            defer { buscando = false }
            do {
                let r = try await estado.datos.buscar(t)
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.2)) { resultados = r; error = nil }
            } catch {
                self.error = estado.mensaje(error)
            }
        }
    }

    private func guardarBuscado() {
        let t = texto.trimmingCharacters(in: .whitespaces)
        guard t.count >= 2 else { return }
        let lista = [t] + buscados.filter { $0 != t }
        buscadosGuardados = lista.prefix(4).joined(separator: "|")
    }

    private func abrir(_ r: Resultado, _ l: Local) {
        guardarBuscado()
        estado.ir(.local(l.id))
        estado.abrir(.plato(local: l.id, producto: r.producto.id))
    }

    private func sumar(_ p: Producto, _ l: Local) {
        guardarBuscado()
        if !p.grupos.isEmpty && p.grupos.contains(where: { $0.tipo == .extras && $0.maximo != nil }) {
            estado.abrir(.plato(local: l.id, producto: p.id)); return
        }
        estado.sumarRapido(p, de: l, origen: "buscar")
    }
}

/// Chips que bajan de renglón.
struct FlowChips: View {
    let items: [String]
    let alTocar: (String) -> Void
    var body: some View {
        FlowLayout(espacio: 8) {
            ForEach(items, id: \.self) { t in Chip(texto: t, alto: 36) { alTocar(t) } }
        }
    }
}

struct FlowLayout: Layout {
    var espacio: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ancho = proposal.width ?? 350
        var x: CGFloat = 0, y: CGFloat = 0, fila: CGFloat = 0
        for s in subviews {
            let t = s.sizeThatFits(.unspecified)
            if x + t.width > ancho && x > 0 { x = 0; y += fila + espacio; fila = 0 }
            x += t.width + espacio
            fila = max(fila, t.height)
        }
        return CGSize(width: ancho, height: y + fila)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = b.minX, y = b.minY, fila: CGFloat = 0
        for s in subviews {
            let t = s.sizeThatFits(.unspecified)
            if x + t.width > b.maxX && x > b.minX { x = b.minX; y += fila + espacio; fila = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(t))
            x += t.width + espacio
            fila = max(fila, t.height)
        }
    }
}

/// Los filtros de la búsqueda, en hoja.
struct FiltrosHoja: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var f = FiltrosBusqueda()
    private let topes: [Centavos?] = [1_000_000, 1_800_000, 2_500_000, nil]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color.linea2).frame(width: 40, height: 5).frame(maxWidth: .infinity).padding(.top, 10).padding(.bottom, 16)
            HStack {
                Titulo("Filtros", tamano: 26)
                Button("Limpiar") { withAnimation { f = FiltrosBusqueda(precioMaximo: nil, abierto: false) } }
                    .font(.txt(15, 800)).foregroundStyle(Color.tomateTexto)
            }
            Text("Precio por plato").rotulo().padding(.top, 18)
            HStack(spacing: 8) {
                ForEach(Array(topes.enumerated()), id: \.offset) { _, t in
                    Chip(texto: t.map { "Hasta " + Formato.plata($0) } ?? "Cualquiera", prendido: f.precioMaximo == t) { f.precioMaximo = t }
                }
            }
            .padding(.top, 10)
            .minimumScaleFactor(0.8)
            Text("Ordenar").rotulo().padding(.top, 20)
            VStack(spacing: 0) {
                ForEach(FiltrosBusqueda.Orden.allCases, id: \.self) { o in
                    Button { Haptico.seleccion(); f.orden = o } label: {
                        HStack { Radio(on: f.orden == o); Text(o.rawValue).font(.txt(15.5, 700)).foregroundStyle(Color.texto); Spacer() }
                            .frame(minHeight: 50).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            VStack(spacing: 0) {
                interruptor("Abierto ahora", $f.abierto)
                Separador()
                interruptor("Envío gratis", $f.envioGratis)
                Separador()
                interruptor("Llega en 30 min o menos", $f.rapido)
            }
            .padding(.top, 8)
            Spacer(minLength: 16)
            Button("Ver resultados") { estado.filtrosBusqueda = f; Haptico.exito(); cerrar() }.buttonStyle(.principal)
        }
        .padding(.horizontal, 20).padding(.bottom, 12)
        .onAppear { f = estado.filtrosBusqueda }
    }

    private func interruptor(_ t: String, _ b: Binding<Bool>) -> some View {
        HStack { Text(t).font(.txt(15.5, 700)).foregroundStyle(Color.texto); Spacer(); Interruptor(activo: b, etiqueta: t) }.frame(minHeight: 54)
    }
}
