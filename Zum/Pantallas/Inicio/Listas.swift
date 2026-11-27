import SwiftUI

/// Los filtros rápidos de las listas de locales.
enum FiltroLocal: String, CaseIterable, Hashable {
    case cerca, gratis, rapido, estrellas
    var titulo: String {
        switch self {
        case .cerca: return "Más cerca"
        case .gratis: return "Envío gratis"
        case .rapido: return "Hasta 30 min"
        case .estrellas: return "4,5 o más"
        }
    }
    var icono: String? { self == .cerca ? "ordenar" : self == .estrellas ? "estrella" : nil }

    func cumple(_ l: Local) -> Bool {
        switch self {
        case .cerca: return true
        case .gratis: return l.envioGratis
        case .rapido: return l.minutos <= 30
        case .estrellas: return l.estrellas >= 4.5
        }
    }
}

/// Lista de locales con chips de filtro (la usan Categoría y Cerca tuyo).
struct ListaLocales: View {
    let locales: [Local]
    @Binding var filtros: Set<FiltroLocal>
    @Environment(Estado.self) private var estado

    private var visibles: [Local] {
        let f = locales.filter { l in filtros.allSatisfy { $0.cumple(l) } }
        return filtros.contains(.cerca) ? f.sorted { ($0.abierto ? 0 : 1, $0.metros) < ($1.abierto ? 0 : 1, $1.metros) } : f
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(FiltroLocal.allCases, id: \.self) { f in
                        Chip(texto: f.titulo, icono: f.icono, prendido: filtros.contains(f)) {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                if filtros.contains(f) { filtros.remove(f) } else { filtros.insert(f) }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
            }
            .padding(.horizontal, -20)
            .padding(.top, 12).padding(.bottom, 16)
            if visibles.isEmpty {
                Vacio(titulo: "Nada con esos filtros", texto: "Sacá alguno y aparecen más locales.", icono: "filtro", accion: "Sacar filtros") {
                    withAnimation { filtros = [.cerca] }
                }
            }
            LazyVStack(spacing: 22) {
                ForEach(visibles) { l in
                    TarjetaLocal(local: l, alto: 146, alTocar: { estado.ir(.local(l.id)) }, alFavorito: { Task { await estado.favorito(l.id) } })
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                }
            }
        }
    }
}

/// c05 · Categoría: título grande con la foto del rubro, filtros y los locales.
struct CategoriaPantalla: View {
    let categoriaID: String
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var filtros: Set<FiltroLocal> = [.cerca]

    var body: some View {
        let c = estado.categoria(categoriaID)
        let locales = estado.locales(de: categoriaID)
        let abiertos = locales.filter(\.abierto).count
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    Redondo("atras", etiqueta: "Volver") { cerrar() }
                    VStack(alignment: .leading, spacing: 0) {
                        Text(c?.nombre ?? "").font(.tit(30)).tracking(-0.9).foregroundStyle(Color.texto)
                        Text(Self.abiertos(abiertos, c?.plural ?? "locales"))
                            .font(.txt(13.5, 700)).foregroundStyle(Color.sec)
                    }
                    Spacer()
                    if let f = c?.foto {
                        Image(f).resizable().scaledToFill().frame(width: 85, height: 85).modifier(Multiplicar())
                            .frame(width: 72, height: 72).background(Color.crema2)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    }
                }
                .padding(.horizontal, -4)
                ListaLocales(locales: locales, filtros: $filtros)
            }
            .padding(.horizontal, 20).padding(.top, 4).padding(.bottom, 28)
        }
        .background(Color.fondo)
    }

    /// «3 pizzerías abiertas cerca», «1 abierto cerca», «Ninguno abierto ahora».
    static func abiertos(_ n: Int, _ plural: String) -> String {
        let fem = plural.hasSuffix("as")
        if n == 0 { return fem ? "Ninguna abierta ahora" : "Ninguno abierto ahora" }
        if n == 1 { return fem ? "Una abierta cerca" : "Uno abierto cerca" }
        return "\(n) " + plural + (fem ? " abiertas cerca" : " abiertos cerca")
    }
}

/// «Ver todos»: todo lo que reparte cerca.
struct CercanosPantalla: View {
    @Environment(Estado.self) private var estado
    @State private var filtros: Set<FiltroLocal> = [.cerca]

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Cerca tuyo")
            ScrollView {
                ListaLocales(locales: estado.panel.locales, filtros: $filtros)
                    .padding(.horizontal, 20).padding(.bottom, 28)
            }
        }
        .background(Color.fondo)
    }
}

/// Cuenta › Favoritos (y «Editar» del inicio).
struct FavoritosPantalla: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Favoritos")
            ScrollView {
                VStack(spacing: 0) {
                    if estado.favoritos.isEmpty {
                        Vacio(titulo: "Todavía no tenés favoritos", texto: "Tocá el corazón de un local y queda acá para pedir de nuevo con dos toques.",
                              icono: "corazon", accion: "Ver locales cerca") { estado.ir(.cercanos) }
                    }
                    ForEach(estado.favoritos) { l in
                        HStack(spacing: 12) {
                            Button { estado.ir(.local(l.id)) } label: {
                                HStack(spacing: 12) {
                                    LogoVista(logo: l.logo)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(l.nombre).font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                                        Text(l.abierto ? l.rubro + " · \(l.minutos)–\(l.minutosHasta) min" : (l.horario ?? "Cerrado"))
                                            .font(.txt(13.5)).foregroundStyle(l.abierto ? Color.sec : Color.tomateTexto)
                                    }
                                    Spacer()
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Redondo("corazon", etiqueta: "Sacar de favoritos", tamano: 38, color: .tomate, lleno: true, plano: true) {
                                Task { await estado.favorito(l.id) }
                            }
                        }
                        .frame(minHeight: 66)
                        .transition(.opacity.combined(with: .move(edge: .leading)))
                        Separador()
                    }
                }
                .padding(.horizontal, 20)
                .animation(.spring(response: 0.4, dampingFraction: 0.85), value: estado.favoritos.map(\.id))
            }
        }
        .background(Color.fondo)
    }
}
