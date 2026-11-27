import SwiftUI

/// c03 + c04 · Inicio: a dónde llega, el buscador, los rubros, el pedido en curso, las promos, pedir de nuevo,
/// favoritos y lo que hay cerca. Al bajar, la dirección queda arriba en chico (c04). Con la cuenta nueva,
/// los primeros pasos (nunca queda vacío).
struct InicioPantalla: View {
    @Environment(Estado.self) private var estado
    @State private var desplazado = false
    @State private var elegirDireccion = false
    @AppStorage("tourVisto") private var tourVisto = false
    @State private var tour = false

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    cabecera
                        .background(GeometryReader { g in
                            Color.clear.preference(key: DesplazamientoClave.self, value: g.frame(in: .named("inicio")).minY)
                        })
                    VStack(alignment: .leading, spacing: 0) {
                        if !estado.conectado {
                            FranjaSinConexion { Task { await estado.simularSinConexion(false); await estado.cargar() } }.padding(.bottom, 12)
                        }
                        BuscadorBoton { estado.pestana = .buscar }
                        categorias.padding(.top, 14)
                        if let p = estado.pedidoActivo {
                            PedidoEnVivo(pedido: p).padding(.top, 20)
                        }
                        promos.padding(.top, 20)
                        if estado.cuentaNueva { PrimerosPasos().padding(.top, 8) }
                        repetir
                        favoritos
                        cerca
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                }
            }
            .coordinateSpace(name: "inicio")
            .onPreferenceChange(DesplazamientoClave.self) { y in
                let d = y < -40
                if d != desplazado { withAnimation(.easeOut(duration: 0.2)) { desplazado = d } }
            }
            .refreshable { await estado.cargar() }
            if desplazado { mini.transition(.move(edge: .top).combined(with: .opacity)) }
            if tour { TourVista { withAnimation(.easeOut(duration: 0.25)) { tour = false } }.transition(.opacity).zIndex(5) }
        }
        .background(Color.fondo)
        .sheet(isPresented: $elegirDireccion) {
            ElegirDireccionHoja().presentationDetents([.medium]).presentationCornerRadius(28).presentationBackground(Color.fondo)
        }
        .task {
            if (!tourVisto && Arranque.pantalla == nil) || Arranque.pantalla == "tour" {
                tourVisto = true
                try? await Task.sleep(for: .milliseconds(600))
                withAnimation(.easeOut(duration: 0.3)) { tour = true }
            }
        }
    }

    // MARK: - Partes

    private var direccionTexto: String { estado.direccion?.linea ?? "Elegí una dirección" }

    private var cabecera: some View {
        HStack(spacing: 10) {
            Button { elegirDireccion = true } label: {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Entregar en").font(.txt(12.5, 700)).foregroundStyle(Color.sec)
                    HStack(spacing: 4) {
                        Text(direccionTexto).font(.tit(18)).tracking(-0.18).foregroundStyle(Color.texto).lineLimit(1)
                        Icono("abajo", tamano: 18, trazo: 2.2).foregroundStyle(Color.tomate)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(Presionable(escala: 0.98))
            .accessibilityLabel("Entregar en " + direccionTexto + ". Cambiar dirección")
            Redondo("campana", etiqueta: "Novedades") { estado.abrir(.novedades) }
        }
        .padding(.horizontal, 20).padding(.top, 2).padding(.bottom, 12)
    }

    private var mini: some View {
        HStack(spacing: 10) {
            Ico("pin", tono: .rojo, tamano: 36)
            Button { elegirDireccion = true } label: {
                HStack(spacing: 4) {
                    Text(estado.direccion?.calle ?? "").font(.tit(16)).foregroundStyle(Color.texto).lineLimit(1)
                    Icono("abajo", tamano: 16, trazo: 2.2).foregroundStyle(Color.tomate)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            Redondo("buscar", etiqueta: "Buscar") { estado.pestana = .buscar }
        }
        .padding(.horizontal, 20).padding(.bottom, 8)
        .background(Color.fondo.ignoresSafeArea(edges: .top).overlay(alignment: .bottom) { Separador() })
    }

    private var categorias: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
            ForEach(estado.panel.categorias) { c in
                Button { abrirCategoria(c) } label: {
                    VStack(spacing: 5) {
                        Image(c.foto).resizable().scaledToFill()
                            .frame(width: 82, height: 82)
                            .modifier(Multiplicar())
                            .frame(width: 70, height: 70)
                            .background(Color.crema2)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        Text(c.nombre).font(.txt(13, 800)).foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.8)
                    }
                }
                .buttonStyle(Presionable(escala: 0.93))
                .accessibilityLabel(c.nombre)
            }
        }
    }

    private func abrirCategoria(_ c: Categoria) {
        if c.id == "super", estado.locales(de: "super").count == 1, let l = estado.locales(de: "super").first { estado.ir(.local(l.id)); return }
        if c.id == "farmacia", estado.locales(de: "farmacia").count == 1, let l = estado.locales(de: "farmacia").first { estado.ir(.local(l.id)); return }
        estado.ir(.categoria(c.id))
    }

    private var promos: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                Promo(titulo: "El precio del local, igual.", texto: "Sin cargos escondidos. Sólo el envío.", foto: "zum-cat-milanesas", mostaza: false) {
                    estado.ir(.cercanos)
                }
                Promo(titulo: "Pidan juntos.", texto: "Cada uno suma lo suyo y paga su parte.", foto: "zum-cat-empanadas", mostaza: true) {
                    estado.abrir(.grupo("lobo"))
                }
            }
            .padding(.horizontal, 20)
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .padding(.horizontal, -20)
    }

    @ViewBuilder private var repetir: some View {
        if let p = estado.ultimoPedido, let l = estado.local(p.localID) {
            EncabezadoSeccion(titulo: "Pedir de nuevo", accion: "Pedidos") { estado.pestana = .pedidos }
            HStack(spacing: 12) {
                Foto(nombre: p.items.first?.foto ?? l.foto).frame(width: 60, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(l.nombre).font(.txt(15, 800)).foregroundStyle(Color.texto)
                    Text(p.resumen)
                        .font(.txt(13)).foregroundStyle(Color.sec).lineLimit(1)
                    HStack(spacing: 0) {
                        Text(Formato.plata(p.total)).font(.txt(13, 800)).foregroundStyle(Color.texto)
                        Text(" · " + Fecha.hace(p.fecha)).font(.txt(13)).foregroundStyle(Color.sec)
                    }
                    .lineLimit(1)
                }
                Spacer(minLength: 4)
                Button { estado.repetir(p) } label: {
                    HStack(spacing: 6) { Icono("repetir", tamano: 17, trazo: 2.1); Text("Repetir") }
                }
                .buttonStyle(BotonRepetir())
            }
            .padding(12)
            .caja()
            .padding(.top, 10)
        }
    }

    @ViewBuilder private var favoritos: some View {
        let favs = estado.favoritos
        if !favs.isEmpty {
            EncabezadoSeccion(titulo: "Tus favoritos", accion: "Editar") { estado.ir(.favoritos) }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(favs) { l in
                        Button { estado.ir(.local(l.id)) } label: {
                            VStack(spacing: 6) {
                                LogoVista(logo: l.logo, tamano: 62, aro: 3)
                                    .overlay(alignment: .bottomTrailing) {
                                        if l.abierto {
                                            Circle().fill(Color.ok).frame(width: 14, height: 14)
                                                .overlay(Circle().strokeBorder(Color.fondo, lineWidth: 3).padding(-3))
                                                .offset(x: -2, y: -2)
                                        }
                                    }
                                Text(l.corto).font(.txt(12.5, 800)).foregroundStyle(Color.texto).lineLimit(2)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(width: 66)
                        }
                        .buttonStyle(Presionable(escala: 0.93))
                        .accessibilityLabel(l.nombre + (l.abierto ? ", abierto" : ", cerrado"))
                    }
                }
                .padding(.horizontal, 20).padding(.vertical, 6)
            }
            .padding(.horizontal, -20)
            .padding(.top, 6)
        }
    }

    @ViewBuilder private var cerca: some View {
        EncabezadoSeccion(titulo: "Cerca tuyo", accion: "Ver todos") { estado.ir(.cercanos) }
        LazyVStack(spacing: 22) {
            ForEach(estado.cercanos.prefix(5)) { l in
                TarjetaLocal(local: l, alTocar: { estado.ir(.local(l.id)) }, alFavorito: { Task { await estado.favorito(l.id) } })
            }
        }
        .padding(.top, 10)
    }
}

struct DesplazamientoClave: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

/// El botón «Repetir» de la tarjeta (btn.p.chico de 40).
struct BotonRepetir: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.txt(14.5, 800))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .frame(height: 40)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.tomateBoton))
            .shadow(color: Color.tomateBoton.opacity(0.4), radius: 10, y: 8)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Las promos del inicio (.ban): tomate o mostaza, con el plato en un círculo que asoma.
struct Promo: View {
    let titulo: String
    let texto: String
    let foto: String
    let mostaza: Bool
    let alTocar: () -> Void

    var body: some View {
        Button(action: alTocar) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 22, style: .continuous).fill(mostaza ? Color.mostaza : Color.tomateBoton)
                Image(foto).resizable().scaledToFill().frame(width: 156, height: 156).clipShape(Circle())
                    .background(Circle().fill(Color.white.opacity(0.16)).padding(-6))
                    .offset(x: 300 - 156 + 34, y: 122 - 156 + 34)
                VStack(alignment: .leading, spacing: 6) {
                    Text(titulo).font(.tit(22)).tracking(-0.5).lineSpacing(-2).frame(maxWidth: 170, alignment: .leading)
                    Text(texto).font(.txt(13, 700)).lineSpacing(1).frame(maxWidth: 155, alignment: .leading)
                }
                .foregroundStyle(mostaza ? Color.choco : .white)
                .padding(.horizontal, 18).padding(.vertical, 16)
            }
            .frame(width: 300, height: 122)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(Presionable(escala: 0.97))
        .accessibilityElement(children: .combine)
    }
}

/// El pedido en curso arriba del inicio (como .vivo de Pedidos): toca y abre el seguimiento.
struct PedidoEnVivo: View {
    let pedido: Pedido
    @Environment(Estado.self) private var estado

    var body: some View {
        Button { estado.abrir(.seguimiento(pedido.id)) } label: {
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    if let l = estado.local(pedido.localID) { LogoVista(logo: l.logo, aro: 0, conSombra: false) }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(estado.local(pedido.localID)?.nombre ?? "").font(.tit(18)).foregroundStyle(Color.crema)
                        Text(estadoTexto).font(.txt(13, 700)).foregroundStyle(Color.cremaSobreChoco)
                            .contentTransition(.opacity)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(Fecha.hora(pedido.llegaHasta.addingTimeInterval(-7 * 60))).font(.tit(26)).monospacedDigit().foregroundStyle(Color.crema)
                        Text("llega").font(.txtFijo(11.5, 700)).foregroundStyle(Color.cremaSobreChoco)
                    }
                }
                Pasos(estado: pedido.estado, avance: pedido.estado == .enCamino ? max(0.15, pedido.recorrido) : 0.55,
                      lleno: .mostaza, vacio: Color(UIColor(hex: 0x5C3A28)))
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.choco))
            .sombraAlta()
        }
        .buttonStyle(Presionable(escala: 0.98))
        .accessibilityLabel("Tu pedido: " + estadoTexto + ". Ver seguimiento")
    }

    private var estadoTexto: String {
        switch pedido.estado {
        case .confirmado: return "Confirmado · el local lo está viendo"
        case .preparando: return "En el horno · sale en unos minutos"
        case .enCamino: return "En camino · con " + (pedido.repartidor?.nombre ?? "")
        case .llego: return "Llegó · \(pedido.repartidor?.nombre ?? "") está en la puerta"
        case .entregado: return "Entregado"
        }
    }
}

/// Los primeros pasos de la cuenta nueva (c25 › pasos2).
struct PrimerosPasos: View {
    @Environment(Estado.self) private var estado
    @State private var conectando = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            EncabezadoSeccion(titulo: "Para empezar")
            VStack(spacing: 0) {
                FilaPaso(icono: "tilde", tono: .verde, titulo: "Cargar tu dirección", bajada: estado.direccion?.linea ?? "", hecho: true)
                Separador()
                Button {
                    conectando = true
                    Task { @MainActor in
                        defer { conectando = false }
                        do { try await estado.conectarZas(); estado.avisar("Listo, zas quedó conectada.") } catch { estado.avisar(estado.mensaje(error), tipo: .error) }
                    }
                } label: {
                    FilaPaso(icono: "billetera", tono: .rojo, titulo: "Conectar zas", bajada: "Pagás en un toque", hecho: estado.medios.zasConectada, cargando: conectando)
                }
                .buttonStyle(Presionable(escala: 0.99))
                .disabled(estado.medios.zasConectada)
                Separador()
                Button { estado.ir(.cercanos) } label: {
                    FilaPaso(icono: "corazon", tono: .mostaza, titulo: "Elegir tus locales", bajada: "Para pedir de nuevo con dos toques",
                             hecho: !estado.favoritos.isEmpty)
                }
                .buttonStyle(Presionable(escala: 0.99))
            }
            .padding(.horizontal, 14).padding(.vertical, 4)
            .caja()
            .padding(.top, 10)
        }
    }
}

struct FilaPaso: View {
    let icono: String
    let tono: Ico.Tono
    let titulo: String
    let bajada: String
    var hecho = false
    var cargando = false

    var body: some View {
        HStack(spacing: 12) {
            Ico(hecho ? "tilde" : icono, tono: hecho ? .verde : tono)
            VStack(alignment: .leading, spacing: 1) {
                Text(titulo).font(.txt(15.5, 800)).foregroundStyle(hecho ? Color.sec : Color.texto).strikethrough(hecho)
                Text(bajada).font(.txt(13.5)).foregroundStyle(Color.sec).lineLimit(1)
            }
            Spacer(minLength: 0)
            if cargando { ProgressView() } else if !hecho { Icono("sig", tamano: 20).foregroundStyle(Color.sec) }
        }
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

/// Cambiar a dónde llega, desde el inicio.
struct ElegirDireccionHoja: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color.linea2).frame(width: 40, height: 5).frame(maxWidth: .infinity).padding(.top, 10).padding(.bottom, 16)
            Titulo("¿A dónde lo llevamos?", tamano: 24)
            VStack(spacing: 0) {
                ForEach(estado.panel.direcciones) { d in
                    Button {
                        Task { await estado.elegirDireccion(d.id) }
                        cerrar()
                    } label: {
                        HStack(spacing: 12) {
                            Radio(on: d.id == estado.direccion?.id)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(d.nombre).font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                                Text(d.linea + " · " + d.barrio).font(.txt(13.5)).foregroundStyle(Color.sec).lineLimit(1)
                            }
                            Spacer()
                        }
                        .frame(minHeight: 58).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Separador()
                }
            }
            .padding(.top, 8)
            Button {
                cerrar()
                estado.abrir(.direccion)
            } label: {
                HStack(spacing: 12) { Ico("mas", tono: .rojo); Text("Agregar una dirección").font(.txt(15.5, 800)).foregroundStyle(Color.tomateTexto); Spacer() }
                    .frame(minHeight: 58)
            }
            .buttonStyle(Presionable(escala: 0.99))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
    }
}

/// El recorrido corto la primera vez (tres ideas, poco texto).
struct TourVista: View {
    let alTerminar: () -> Void
    @State private var paso = 0
    private let pasos: [(String, String, String)] = [
        ("Lo de tu barrio, al precio del mostrador.", "Sin cargos escondidos: sólo el envío y la propina, que va entera.", "zum-cat-pizza"),
        ("Seguilo en vivo.", "Mirá la moto en el mapa y hablá con quien te lo trae.", "zum-foto-moto-noche"),
        ("Pidan juntos.", "Mandá un link: cada uno elige lo suyo y paga su parte.", "zum-foto-amigos"),
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.choco.opacity(0.45).ignoresSafeArea().onTapGesture(perform: alTerminar)
            VStack(alignment: .leading, spacing: 0) {
                Foto(nombre: pasos[paso].2).frame(height: 170).clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .id(paso).transition(.opacity)
                Titulo(pasos[paso].0, tamano: 24).padding(.top, 16).id("t\(paso)")
                Text(pasos[paso].1).parrafo().padding(.top, 6)
                HStack {
                    Puntos(total: 3, actual: paso)
                    Spacer()
                    Button("Saltar", action: alTerminar).font(.txt(15, 800)).foregroundStyle(Color.sec).frame(minHeight: 44)
                    Button(paso == 2 ? "Empezar" : "Siguiente") {
                        Haptico.tocar()
                        if paso == 2 { alTerminar() } else { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { paso += 1 } }
                    }
                    .buttonStyle(.zum(.principal, chico: true))
                }
                .padding(.top, 18)
            }
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color.papel))
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
        }
    }
}
