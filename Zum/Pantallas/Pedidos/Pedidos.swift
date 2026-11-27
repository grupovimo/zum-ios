import SwiftUI

/// c18 · Pedidos: el que está en camino arriba (chocolate, en vivo) y el historial por mes con «Repetir».
/// c25 · Sin pedidos: la foto, lo más pedido del barrio y los primeros pasos.
struct PedidosPantalla: View {
    @Environment(Estado.self) private var estado
    @State private var buscando = false
    @State private var filtro = ""
    @FocusState private var foco: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Pedidos").font(.tit(28)).tracking(-0.7).foregroundStyle(Color.texto).accessibilityAddTraits(.isHeader)
                Spacer()
                if !estado.panel.pedidos.isEmpty {
                    Redondo("buscar", etiqueta: "Buscar en tus pedidos") {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { buscando.toggle() }
                        foco = buscando
                        if !buscando { filtro = "" }
                    }
                }
            }
            .padding(.horizontal, 20).frame(height: 52)
            if buscando {
                HStack(spacing: 10) {
                    Icono("buscar", tamano: 20)
                    TextField("", text: $filtro, prompt: Text("Local o plato").foregroundStyle(Color.ter)).font(.txt(15, 700)).focused($foco)
                }
                .foregroundStyle(Color.texto)
                .padding(.horizontal, 14).frame(height: 46).cajaBorde(radio: 14, color: .tinta, ancho: 2)
                .padding(.horizontal, 20).padding(.bottom, 6)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if !estado.conectado {
                        FranjaSinConexion { Task { await estado.simularSinConexion(false); await estado.cargar() } }.padding(.top, 6)
                    }
                    if estado.panel.pedidos.isEmpty {
                        vacio
                    } else {
                        if let p = estado.pedidoActivo { vivo(p).padding(.top, 6) }
                        historial
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 28)
            }
            .refreshable { await estado.cargar() }
        }
        .background(Color.fondo)
    }

    private func vivo(_ p: Pedido) -> some View {
        PedidoEnVivo(pedido: p)
    }

    private var grupos: [(mes: String, pedidos: [Pedido])] {
        let t = DatosDeMuestra.normal(filtro)
        let lista = estado.historial.filter { p in
            t.isEmpty || DatosDeMuestra.normal((estado.local(p.localID)?.nombre ?? "") + " " + p.resumen).contains(t)
        }
        var out: [(String, [Pedido])] = []
        for p in lista {
            let m = Fecha.mes(p.fecha)
            if out.last?.0 == m { out[out.count - 1].1.append(p) } else { out.append((m, [p])) }
        }
        return out.map { (mes: $0.0, pedidos: $0.1) }
    }

    @ViewBuilder private var historial: some View {
        if grupos.isEmpty && !filtro.isEmpty {
            Vacio(titulo: "Nada con «" + filtro + "»", texto: "Probá con el nombre del local.", icono: "buscar")
        }
        ForEach(grupos, id: \.mes) { g in
            Text(g.mes).font(.tit(15)).foregroundStyle(Color.sec).padding(.top, 20).padding(.bottom, 4)
            VStack(spacing: 0) {
                ForEach(Array(g.pedidos.enumerated()), id: \.element.id) { i, p in
                    if i > 0 { Separador() }
                    fila(p)
                }
            }
        }
    }

    private func fila(_ p: Pedido) -> some View {
        let l = estado.local(p.localID)
        return HStack(spacing: 12) {
            Button { estado.abrir(.detalle(p.id)) } label: {
                HStack(spacing: 12) {
                    if let l { LogoVista(logo: l.logo) }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(l?.nombre ?? "").font(.txt(15.5, 800)).foregroundStyle(Color.texto).lineLimit(1)
                        Text(Fecha.dia(p.fecha) + " · " + p.resumen).font(.txt(13)).foregroundStyle(Color.sec).lineLimit(1)
                        if !p.calificado {
                            Button("Calificar") { estado.abrir(.calificar(p.id)) }.font(.txt(13, 800)).foregroundStyle(Color.tomateTexto)
                        }
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            VStack(alignment: .trailing, spacing: 2) {
                Text(Formato.plata(p.total)).font(.txt(15.5, 800)).monospacedDigit().foregroundStyle(Color.texto)
                Button { estado.repetir(p) } label: {
                    HStack(spacing: 4) { Icono("repetir", tamano: 14, trazo: 2.2); Text("Repetir") }
                        .font(.txt(13.5, 800)).foregroundStyle(Color.tomateTexto).frame(minHeight: 30)
                }
                .buttonStyle(Presionable(escala: 0.94))
                .accessibilityLabel("Repetir el pedido de " + (l?.nombre ?? ""))
            }
        }
        .padding(.vertical, 12)
    }

    private var vacio: some View {
        VStack(spacing: 0) {
            Image("zum-cat-empanadas").resizable().scaledToFill().frame(width: 228, height: 228).modifier(Multiplicar())
                .frame(width: 190, height: 190).background(Color.crema2).clipShape(Circle())
                .padding(.top, 10)
            Titulo("Todavía no pediste nada", tamano: 27, centrado: true).padding(.top, 16)
            Text("Lo más pedido en \(estado.direccion?.barrio ?? "tu barrio") hoy: empanadas y helado.").parrafo().multilineTextAlignment(.center).padding(.top, 6)
            PrimerosPasos()
            Button("Ver qué hay cerca") { estado.ir(.cercanos, en: .inicio) }.buttonStyle(.principal).padding(.top, 16)
        }
    }
}
