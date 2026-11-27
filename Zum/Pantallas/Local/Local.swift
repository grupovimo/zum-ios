import SwiftUI

/// c07 · Local: la portada que se estira, la ficha con el logo montado, entrega / envío / «sin recargo», las secciones
/// del menú fijas arriba (siguen al scroll y llevan a cada una) y la barra roja del pedido.
struct LocalPantalla: View {
    let localID: String
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var seccion: String = ""
    @State private var compacto = false
    @State private var buscando = false
    @State private var filtro = ""
    @FocusState private var foco: Bool

    private let altoPortada: CGFloat = 236

    var body: some View {
        if let l = estado.local(localID) {
            contenido(l)
        } else {
            Vacio(titulo: "Este local ya no está", texto: "Puede que haya cerrado en zum.", icono: "tienda")
        }
    }

    private func contenido(_ l: Local) -> some View {
        ZStack(alignment: .top) {
            ScrollViewReader { lector in
                ScrollView {
                    VStack(spacing: 0) {
                        portada(l)
                        ficha(l, lector: lector)
                    }
                }
                .coordinateSpace(name: "local")
                .onPreferenceChange(PosicionesSecciones.self) { pos in actualizarSeccion(pos, l) }
                .ignoresSafeArea(edges: .top)
            }
            arriba(l)
            if estado.carrito.localID == l.id && !estado.carrito.vacio {
                VStack { Spacer(); BarraCarrito(cantidad: estado.carrito.cantidad, total: estado.carrito.subtotal) { estado.abrir(.carrito) } }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: estado.carrito.localID == l.id && !estado.carrito.vacio)
        .background(Color.fondo)
        .confirmarCambioDeLocal("local")
        .onAppear { if seccion.isEmpty { seccion = l.secciones.first?.id ?? "" } }
    }

    // MARK: - Portada y barra flotante

    private func portada(_ l: Local) -> some View {
        GeometryReader { g in
            let y = g.frame(in: .named("local")).minY
            Foto(nombre: l.foto)
                .frame(width: g.size.width, height: altoPortada + max(0, y))
                .overlay(LinearGradient(stops: [.init(color: Color(UIColor(hex: 0x24130A, alpha: 0.45)), location: 0),
                                                .init(color: .clear, location: 0.45)], startPoint: .top, endPoint: .bottom))
                .offset(y: y > 0 ? -y : -y * 0.35)
                .preference(key: DesplazamientoClave.self, value: y)
        }
        .frame(height: altoPortada - 24)
        .onPreferenceChange(DesplazamientoClave.self) { y in
            let c = y < -(altoPortada - 110)
            if c != compacto { withAnimation(.easeOut(duration: 0.2)) { compacto = c } }
        }
        .accessibilityLabel("Foto de " + l.nombre)
    }

    private func arriba(_ l: Local) -> some View {
        HStack(spacing: 10) {
            Redondo("atras", etiqueta: "Volver") { cerrar() }
            if compacto {
                Text(l.nombre).font(.tit(17)).foregroundStyle(Color.texto).lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(.opacity)
            } else {
                Spacer()
            }
            Redondo("buscar", etiqueta: "Buscar en el menú") {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { buscando.toggle() }
                foco = buscando
                if !buscando { filtro = "" }
            }
            ShareLink(item: URL(string: "https://zum.ar/l/" + l.id) ?? URL(fileURLWithPath: "/"),
                      message: Text(l.nombre + " en zum: lo de tu barrio, al precio del mostrador.")) {
                Icono("compartir", tamano: 21).foregroundStyle(Color.texto)
                    .frame(width: 42, height: 42).background(Circle().fill(Color.papel)).sombra()
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Compartir el local")
            Redondo("corazon", etiqueta: l.favorito ? "Sacar de favoritos" : "Agregar a favoritos", color: l.favorito ? .tomate : .texto,
                    lleno: l.favorito) { Task { await estado.favorito(l.id) } }
        }
        .padding(.horizontal, 16)
        .padding(.top, 2)
        .padding(.bottom, 8)
        .background(Color.fondo.opacity(compacto ? 1 : 0).ignoresSafeArea(edges: .top).overlay(alignment: .bottom) { if compacto { Separador() } })
    }

    // MARK: - Ficha

    private func ficha(_ l: Local, lector: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            LogoVista(logo: l.logo, tamano: 72, aro: 4).sombraAlta().padding(.top, -34)
            HStack(alignment: .bottom, spacing: 10) {
                Text(l.nombre).font(.tit(27)).tracking(-0.7).foregroundStyle(Color.texto).lineLimit(2).minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                if l.repartePropio { Etiqueta("Reparte el local", tono: .choco, icono: "moto") }
            }
            .padding(.top, 8)
            Meta(estrellas: l.estrellas, opiniones: l.opiniones, partes: [l.rubro, l.direccion]).padding(.top, 6)
            info(l).padding(.top, 14)
            if !l.abierto {
                HStack(spacing: 10) {
                    Icono("reloj", tamano: 20)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Cerrado ahora").font(.txt(15, 800))
                        Text((l.horario ?? "") + ". Mirá el menú y pedí cuando abra.").font(.txt(13.5))
                    }
                    Spacer()
                }
                .foregroundStyle(Color.tomateTinta)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.tomateSuave))
                .padding(.top, 12)
            }
            if buscando { buscador.padding(.top, 14).transition(.move(edge: .top).combined(with: .opacity)) }
            LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                Section {
                    menu(l)
                } header: {
                    pestanas(l, lector: lector)
                }
            }
            .padding(.horizontal, -20)
            Color.clear.frame(height: 110)
        }
        .padding(.horizontal, 20)
        .background(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).fill(Color.fondo))
    }

    private func info(_ l: Local) -> some View {
        HStack(spacing: 0) {
            celda("\(l.minutos)–\(l.minutosHasta)'", "Entrega")
            Rectangle().fill(Color.linea).frame(width: 1)
            celda(l.envioGratis ? "Gratis" : Formato.plata(l.envio), "Envío")
            Rectangle().fill(Color.linea).frame(width: 1)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) { Icono("tilde", tamano: 15, trazo: 2.4); Text("Sin recargo").font(.tit(14)).lineLimit(1).minimumScaleFactor(0.8) }.foregroundStyle(Color.ok)
                Text("Igual que en el local").font(.txt(12, 700)).foregroundStyle(Color.sec).lineLimit(1).minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1.35)
        }
        .fixedSize(horizontal: false, vertical: true)
        .caja(radio: 18)
        .accessibilityElement(children: .combine)
    }

    private func celda(_ a: String, _ b: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(a).font(.tit(16)).foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.8)
            Text(b).font(.txt(12, 700)).foregroundStyle(Color.sec).lineLimit(1).minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var buscador: some View {
        HStack(spacing: 10) {
            Icono("buscar", tamano: 20).foregroundStyle(Color.texto)
            TextField("", text: $filtro, prompt: Text("Buscar en el menú").foregroundStyle(Color.ter))
                .font(.txt(15, 700)).focused($foco).foregroundStyle(Color.texto)
        }
        .padding(.horizontal, 14).frame(height: 46)
        .cajaBorde(radio: 14, color: foco ? Color.tinta : Color.linea, ancho: foco ? 2 : 1.5)
    }

    private func pestanas(_ l: Local, lector: ScrollViewProxy) -> some View {
        ScrollViewReader { lectorTabs in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 22) {
                    ForEach(l.secciones) { s in
                        Button {
                            Haptico.seleccion()
                            withAnimation(.easeInOut(duration: 0.35)) { lector.scrollTo("sec-" + s.id, anchor: .top) }
                            seccion = s.id
                        } label: {
                            Text(s.nombre).font(.txt(15, 800)).foregroundStyle(seccion == s.id ? Color.texto : Color.sec)
                                .padding(.top, 10).padding(.bottom, 12)
                                .overlay(alignment: .bottom) {
                                    if seccion == s.id {
                                        Rectangle().fill(Color.tomate).frame(height: 3)
                                            .matchedGeometryEffect(id: "subrayado", in: espacio)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .id(s.id)
                    }
                }
                .padding(.horizontal, 20)
            }
            .onChange(of: seccion) { _, s in withAnimation { lectorTabs.scrollTo(s, anchor: .center) } }
        }
        .background(Color.fondo.overlay(alignment: .bottom) { Separador() })
        .padding(.top, 16)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: seccion)
    }

    @Namespace private var espacio

    private func menu(_ l: Local) -> some View {
        let t = DatosDeMuestra.normal(filtro)
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(l.secciones) { s in
                let productos = t.isEmpty ? s.productos : s.productos.filter { DatosDeMuestra.normal($0.nombre + " " + $0.descripcion).contains(t) }
                if !productos.isEmpty {
                    Text(s.nombre).font(.tit(19)).foregroundStyle(Color.texto).padding(.top, 16)
                        .id("sec-" + s.id)
                        .background(GeometryReader { g in
                            Color.clear.preference(key: PosicionesSecciones.self, value: [s.id: g.frame(in: .named("local")).minY])
                        })
                    ForEach(Array(productos.enumerated()), id: \.element.id) { i, p in
                        if i > 0 { Separador() }
                        FilaProducto(producto: p, cantidad: estado.cantidadEnCarrito(p.id, local: l.id), habilitado: l.abierto,
                                     alTocar: { estado.abrir(.plato(local: l.id, producto: p.id)) },
                                     alSumar: { sumar(p, l) })
                    }
                }
            }
            if !t.isEmpty && !l.productos.contains(where: { DatosDeMuestra.normal($0.nombre + " " + $0.descripcion).contains(t) }) {
                Vacio(titulo: "No está en el menú", texto: "Probá con otra palabra.", icono: "buscar")
            }
        }
        .padding(.horizontal, 20)
    }

    private func sumar(_ p: Producto, _ l: Local) {
        if p.grupos.contains(where: { $0.tipo == .extras && $0.maximo != nil }) {
            estado.abrir(.plato(local: l.id, producto: p.id)); return
        }
        estado.sumarRapido(p, de: l, origen: "local")
    }

    private func actualizarSeccion(_ pos: [String: CGFloat], _ l: Local) {
        guard !pos.isEmpty else { return }
        let arriba = l.secciones.map(\.id).filter { (pos[$0] ?? .infinity) < 180 }
        if let s = arriba.last ?? l.secciones.first?.id, s != seccion { seccion = s }
    }
}

struct PosicionesSecciones: PreferenceKey {
    static var defaultValue: [String: CGFloat] = [:]
    static func reduce(value: inout [String: CGFloat], nextValue: () -> [String: CGFloat]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}
