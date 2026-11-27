import SwiftUI

/// c19 · Súper: las góndolas como pestañas, el aviso de stock al día y la grilla de productos con más / menos.
struct SuperPantalla: View {
    let localID: String
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var gondola = ""
    @State private var buscando = false
    @State private var filtro = ""
    @FocusState private var foco: Bool
    @Namespace private var espacio

    var body: some View {
        if let l = estado.local(localID) { contenido(l) } else { Vacio(titulo: "Este local ya no está", texto: "", icono: "tienda") }
    }

    private func contenido(_ l: Local) -> some View {
        let sec = l.secciones.first { $0.id == gondola } ?? l.secciones.first
        return ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Redondo("atras", etiqueta: "Volver") { cerrar() }
                    LogoVista(logo: l.logo)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(l.corto).font(.tit(19)).foregroundStyle(Color.texto)
                        Text(l.rubro + " · \(l.minutos)–\(l.minutosHasta) min").font(.txt(13, 700)).foregroundStyle(Color.sec)
                    }
                    Spacer()
                    Redondo("buscar", etiqueta: "Buscar en el súper") {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { buscando.toggle() }
                        foco = buscando
                        if !buscando { filtro = "" }
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 10)
                if buscando {
                    HStack(spacing: 10) {
                        Icono("buscar", tamano: 20)
                        TextField("", text: $filtro, prompt: Text("Leche, yerba, pan…").foregroundStyle(Color.ter)).font(.txt(15, 700)).focused($foco)
                    }
                    .foregroundStyle(Color.texto)
                    .padding(.horizontal, 14).frame(height: 46).cajaBorde(radio: 14, color: .tinta, ancho: 2)
                    .padding(.horizontal, 20).padding(.bottom, 10)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
                gondolas(l)
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 10) {
                            Icono("tilde", tamano: 18, trazo: 2.4)
                            Text("Stock al día: lo que ves está en la góndola.").font(.txt(13.5, 700))
                            Spacer(minLength: 0)
                        }
                        .foregroundStyle(Color.okTinta)
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.okSuave))
                        .padding(.top, 14)
                        if filtro.isEmpty {
                            EncabezadoSeccion(titulo: gondola == l.secciones.first?.id || gondola.isEmpty ? "Lo de siempre" : (sec?.nombre ?? ""),
                                              accion: "Ver \(l.productos.count)") { gondola = l.secciones.first?.id ?? "" }
                        }
                        grilla(productos(l, sec), l).padding(.top, 12)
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
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: estado.carrito.localID == l.id && !estado.carrito.vacio)
        .background(Color.fondo)
        .confirmarCambioDeLocal("super")
    }

    /// En «Almacén» (la primera), lo de siempre: lo más comprado de todas las góndolas.
    private func productos(_ l: Local, _ sec: Seccion?) -> [Producto] {
        if !filtro.isEmpty {
            let t = DatosDeMuestra.normal(filtro)
            return l.productos.filter { DatosDeMuestra.normal($0.nombre).contains(t) }
        }
        if gondola.isEmpty || gondola == l.secciones.first?.id {
            let ids = ["yerba", "leche", "pan", "fideos", "tomate", "galletitas"]
            let p = ids.compactMap { l.producto($0) }
            return p.isEmpty ? (sec?.productos ?? []) : p
        }
        return sec?.productos ?? []
    }

    private func gondolas(_ l: Local) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 18) {
                ForEach(l.secciones) { s in
                    let on = (gondola.isEmpty ? l.secciones.first?.id : gondola) == s.id
                    Button {
                        Haptico.seleccion()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { gondola = s.id; filtro = "" }
                    } label: {
                        Text(s.nombre).font(.txt(15, 800)).foregroundStyle(on ? Color.texto : Color.sec)
                            .padding(.top, 10).padding(.bottom, 12)
                            .overlay(alignment: .bottom) {
                                if on { Rectangle().fill(Color.tomate).frame(height: 3).matchedGeometryEffect(id: "g", in: espacio) }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
        }
        .overlay(alignment: .bottom) { Separador() }
    }

    private func grilla(_ ps: [Producto], _ l: Local) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: 3), spacing: 14) {
            ForEach(ps) { p in TarjetaProducto(producto: p, local: l) }
        }
        .overlay { if ps.isEmpty { Vacio(titulo: "No lo encontramos", texto: "Probá con otra palabra.", icono: "buscar") } }
    }
}

/// Un producto del súper (.pr): foto contenida sobre crema, precio, nombre y unidad; «+» que se vuelve cantidad.
struct TarjetaProducto: View {
    let producto: Producto
    let local: Local
    @Environment(Estado.self) private var estado

    var body: some View {
        let n = estado.cantidadEnCarrito(producto.id, local: local.id)
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.fondoPlato)
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.linea, lineWidth: 1.5))
                Image(producto.foto).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous)).padding(8)
                    .modifier(Multiplicar())
            }
            .aspectRatio(1, contentMode: .fit)
            .opacity(producto.sinStock ? 0.5 : 1)
            .overlay(alignment: .bottomTrailing) {
                if !producto.sinStock { control(n).offset(x: 4, y: 4) }
            }
            if producto.sinStock {
                Text("Sin stock").font(.tit(15.5)).foregroundStyle(Color.sec).padding(.top, 8)
            } else {
                Text(Formato.plata(producto.precio)).precio(15.5).padding(.top, 8)
            }
            Text(producto.nombre).font(.txt(13, 700)).foregroundStyle(Color.texto).lineLimit(2).padding(.top, 1)
            Text(producto.sinStock ? (producto.vuelve ?? "") : (producto.unidad ?? "")).font(.txt(12, 600)).foregroundStyle(Color.sec)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(producto.nombre + (producto.sinStock ? ", sin stock" : ", " + Formato.plata(producto.precio)) + (n > 0 ? ", \(n) en tu pedido" : ""))
        .accessibilityAction(named: "Agregar uno") { if !producto.sinStock { estado.sumarRapido(producto, de: local, origen: "super") } }
        .accessibilityAction(named: "Sacar uno") { estado.sacarUno(producto.id) }
    }

    @ViewBuilder private func control(_ n: Int) -> some View {
        if n > 0 {
            HStack(spacing: 0) {
                Button { estado.sacarUno(producto.id) } label: { Icono(n == 1 ? "basura" : "menos", tamano: 16).frame(width: 30, height: 34) }
                Text("\(n)").font(.tit(14)).contentTransition(.numericText(value: Double(n))).frame(minWidth: 14)
                Button { estado.sumarRapido(producto, de: local, origen: "super") } label: { Icono("mas", tamano: 16).frame(width: 30, height: 34) }
            }
            .foregroundStyle(Color.sobreTinta)
            .background(Capsule().fill(Color.tinta))
            .sombraAlta()
            .transition(.scale(scale: 0.6, anchor: .trailing).combined(with: .opacity))
        } else {
            Button { estado.sumarRapido(producto, de: local, origen: "super") } label: {
                Icono("mas", tamano: 19).foregroundStyle(Color.texto)
                    .frame(width: 34, height: 34).background(Circle().fill(Color.papel)).sombraAlta()
                    .frame(width: 44, height: 44, alignment: .bottomTrailing)
            }
            .buttonStyle(Presionable(escala: 0.85))
            .accessibilityLabel("Agregar " + producto.nombre)
        }
    }
}
