import SwiftUI

/// c08 · Plato: la foto sobre su plato, el tamaño (elegí 1), lo que se suma (opcional), una aclaración para el local
/// y la cantidad con «Agregar $ 20.300».
struct PlatoPantalla: View {
    let localID: String
    let productoID: String
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var unica: [String: String] = [:]
    @State private var extras: [String: Set<String>] = [:]
    @State private var aclaracion = ""
    @State private var cantidad = 1
    @State private var visto = false
    @FocusState private var foco: Bool

    var body: some View {
        if let l = estado.local(localID), let p = l.producto(productoID) {
            contenido(l, p)
        } else {
            Vacio(titulo: "Este plato ya no está", texto: "El local lo sacó del menú.", icono: "bolsa")
        }
    }

    private func contenido(_ l: Local, _ p: Producto) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    foto(p)
                    VStack(alignment: .leading, spacing: 0) {
                        Titulo(p.nombre, tamano: 26)
                        if !p.descripcion.isEmpty { Text(p.descripcion).parrafo(14.5).padding(.top, 6) }
                        Text(Formato.plata(precioBase(p))).precio(22).padding(.top, 8)
                            .contentTransition(.numericText())
                        ForEach(p.grupos) { g in grupo(g).padding(.top, 12) }
                        aclarar.padding(.top, 14)
                        if !l.abierto {
                            Text("El local está cerrado. " + (l.horario ?? "")).font(.txt(13.5, 700)).foregroundStyle(Color.tomateTexto).padding(.top, 12)
                        }
                    }
                    .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 24)
                    .background(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).fill(Color.fondo))
                    .padding(.top, -24)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            pie(l, p)
        }
        .background(Color.fondo)
        .overlay(alignment: .topTrailing) {
            Redondo("x", etiqueta: "Cerrar") { cerrar() }.padding(.trailing, 16).padding(.top, 16)
        }
        .confirmarCambioDeLocal("plato") { cerrar() }
        .onAppear {
            for g in p.grupos where g.tipo == .unica { if unica[g.id] == nil { unica[g.id] = g.opciones.first?.id } }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.1)) { visto = true }
        }
    }

    private func foto(_ p: Producto) -> some View {
        ZStack {
            Color.fondoPlato
            Image(p.foto).resizable().scaledToFit()
                .mask(RadialGradient(colors: [.black, .black, .clear], center: .center, startRadius: 0, endRadius: 115))
                .scaleEffect(x: p.espejo ? -1 : 1, y: 1)
                .padding(.top, 34).padding(.bottom, 40)
                .rotationEffect(.degrees(visto ? 0 : -18))
                .scaleEffect(visto ? 1 : 0.86)
        }
        .frame(height: 262)
        .clipped()
        .accessibilityLabel(p.nombre)
    }

    private func grupo(_ g: GrupoOpciones) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(g.nombre).font(.tit(17)).foregroundStyle(Color.texto)
                Spacer()
                if g.tipo == .unica { Etiqueta("Elegí 1", tono: .roja) }
                else if let m = g.maximo { Etiqueta("Hasta \(m)", tono: (extras[g.id]?.count ?? 0) >= m ? .verde : .neutra) }
                else { Etiqueta("Opcional", tono: .neutra) }
            }
            .padding(.bottom, 2)
            ForEach(Array(g.opciones.enumerated()), id: \.element.id) { i, o in
                if i > 0 { Separador() }
                opcion(g, o)
            }
        }
    }

    private func opcion(_ g: GrupoOpciones, _ o: Opcion) -> some View {
        let elegida = g.tipo == .unica ? unica[g.id] == o.id : (extras[g.id]?.contains(o.id) ?? false)
        let lleno = g.tipo == .extras && g.maximo != nil && (extras[g.id]?.count ?? 0) >= (g.maximo ?? 0) && !elegida
        return Button {
            Haptico.seleccion()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                if g.tipo == .unica { unica[g.id] = o.id }
                else if elegida { extras[g.id]?.remove(o.id) }
                else if !lleno { extras[g.id, default: []].insert(o.id) }
            }
        } label: {
            HStack(spacing: 12) {
                if g.tipo == .unica { Radio(on: elegida) } else { Check(on: elegida) }
                VStack(alignment: .leading, spacing: 0) {
                    Text(o.nombre).font(.txt(15.5, 700)).foregroundStyle(Color.texto)
                    if let d = o.detalle { Text(d).font(.txt(13, 600)).foregroundStyle(Color.sec) }
                }
                Spacer()
                if o.precio > 0 {
                    Text(g.tipo == .unica ? Formato.plata(o.precio) : Formato.suma(o.precio)).font(.txt(14.5, 800)).foregroundStyle(Color.sec)
                }
            }
            .frame(minHeight: 52)
            .opacity(lleno ? 0.45 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(elegida ? .isSelected : [])
    }

    private var aclarar: some View {
        HStack(spacing: 10) {
            Icono("editar", tamano: 19).foregroundStyle(Color.texto)
            TextField("", text: $aclaracion, prompt: Text("¿Algo para el local? Ej.: bien cocida").foregroundStyle(Color.ter), axis: .vertical)
                .font(.txt(14.5, 600)).foregroundStyle(Color.texto).focused($foco).lineLimit(1...3)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .cajaBorde(radio: 14, color: foco ? .tomateBoton : .linea, ancho: foco ? 2 : 1.5)
    }

    private func pie(_ l: Local, _ p: Producto) -> some View {
        HStack(spacing: 12) {
            Cantidad(valor: cantidad, tachoEnUno: false, minimo: 1) { d in
                Haptico.seleccion()
                cantidad = max(1, min(20, cantidad + d))
            }
            Button { agregar(l, p) } label: {
                HStack {
                    Text("Agregar")
                    Spacer()
                    Text(Formato.plata(total(p))).font(.tit(17)).monospacedDigit()
                        .contentTransition(.numericText(value: Double(total(p))))
                }
            }
            .buttonStyle(.principal)
            .disabled(!l.abierto || !completo(p))
        }
        .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 10)
        .background(Color.papel.ignoresSafeArea(edges: .bottom).shadow(color: Color.sombra.opacity(0.12), radius: 12, y: -6))
        .overlay(alignment: .top) { Separador() }
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: total(p))
    }

    // MARK: - Cuentas

    private func precioBase(_ p: Producto) -> Centavos {
        for g in p.grupos where g.tipo == .unica {
            if let id = unica[g.id], let o = g.opciones.first(where: { $0.id == id }) { return o.precio }
        }
        return p.precio
    }

    private func unitario(_ p: Producto) -> Centavos {
        var c = precioBase(p)
        for g in p.grupos where g.tipo == .extras {
            for o in g.opciones where extras[g.id]?.contains(o.id) == true { c += o.precio }
        }
        return c
    }

    private func total(_ p: Producto) -> Centavos { unitario(p) * cantidad }

    private func completo(_ p: Producto) -> Bool {
        p.grupos.filter { $0.tipo == .unica }.allSatisfy { unica[$0.id] != nil }
    }

    /// «Grande, con fainá».
    private func detalle(_ p: Producto) -> String? {
        var partes: [String] = []
        for g in p.grupos {
            if g.tipo == .unica, let id = unica[g.id], let o = g.opciones.first(where: { $0.id == id }), let t = o.enCarrito { partes.append(t) }
            if g.tipo == .extras {
                let marcadas = g.opciones.filter { extras[g.id]?.contains($0.id) == true }.compactMap(\.enCarrito)
                if !marcadas.isEmpty { partes.append(marcadas.joined(separator: ", ")) }
            }
        }
        guard !partes.isEmpty else { return nil }
        return partes.joined(separator: ", ").capitalizandoPrimera
    }

    private func agregar(_ l: Local, _ p: Producto) {
        let a = aclaracion.trimmingCharacters(in: .whitespacesAndNewlines)
        let item = ItemCarrito(id: UUID().uuidString, productoID: p.id, nombre: p.nombre, foto: p.foto, detalle: detalle(p),
                               aclaracion: a.isEmpty ? nil : a, unitario: unitario(p), cantidad: cantidad)
        if estado.sumar(item, de: l.id, origen: "plato") { cerrar() }
    }
}
