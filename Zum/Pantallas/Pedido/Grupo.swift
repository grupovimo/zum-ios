import SwiftUI

/// c16 → c17 · Pedir en grupo: el link para mandar (no hace falta la app), a qué hora cierra, el envío entre todos,
/// y después el carrito compartido: quién pagó, quién está eligiendo, recordarle al que falta y pedir con los que están.
struct GrupoFlujo: View {
    let localID: String
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var paso = Arranque.pasoGrupo
    @State private var confirmado: Pedido?
    @State private var pidiendo = false
    @State private var envioCompartido = true
    @State private var cierre = 30

    var body: some View {
        ZStack {
            if let p = confirmado {
                ConfirmadoVista(pedido: p).transition(.opacity)
            } else if paso == 0 {
                armar.transition(.move(edge: .leading).combined(with: .opacity))
            } else {
                carritoGrupo.transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.88), value: paso)
        .background(Color.fondo)
        .task {
            if estado.grupo?.localID != localID {
                do { try await estado.crearGrupo(localID: localID, envioCompartido: envioCompartido) } catch {
                    estado.avisar(estado.mensaje(error), tipo: .error)
                }
            }
        }
        .task(id: paso) {
            while paso == 1 && !Task.isCancelled {
                await estado.actualizarGrupo()
                try? await Task.sleep(for: .milliseconds(1500))
            }
        }
    }

    private var local: Local? { estado.local(localID) }
    private var porPersona: Centavos { (local?.envio ?? 0) / 4 }

    // MARK: - c16

    private var armar: some View {
        GeometryReader { g in
            ZStack(alignment: .top) {
                Foto(nombre: "zum-foto-amigos")
                    .frame(width: g.size.width, height: 270 + g.safeAreaInsets.top)
                    .overlay(LinearGradient(stops: [.init(color: Color(UIColor(hex: 0x24130A, alpha: 0.45)), location: 0),
                                                    .init(color: .clear, location: 0.4)], startPoint: .top, endPoint: .bottom))
                    .ignoresSafeArea(edges: .top)
                    .accessibilityLabel("Amigos comparten empanadas en una terraza")
                Redondo("x", etiqueta: "Cerrar") { cerrar() }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 16).padding(.top, 2)
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            Etiqueta("Pedido en grupo · " + (local?.nombre ?? ""), tono: .choco, icono: "grupo").padding(.bottom, 10)
                            Titulo("Cada uno elige lo suyo y paga su parte.", tamano: 28)
                            Text("Mandales el link. No hace falta que tengan la app.").parrafo().padding(.top, 6)
                            link.padding(.top, 16)
                            opciones.padding(.top, 14)
                            HStack(alignment: .top, spacing: 8) {
                                pasoComo(1, "Mandás el link por donde quieras")
                                pasoComo(2, "Cada uno elige y paga lo suyo")
                                pasoComo(3, "Llega todo junto, en un viaje")
                            }
                            .padding(.top, 16)
                        }
                        .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 16)
                    }
                    pieArmar
                }
                .background(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).fill(Color.fondo).ignoresSafeArea(edges: .bottom))
                .padding(.top, 246)
            }
        }
    }

    private var link: some View {
        HStack(spacing: 10) {
            Icono("link", tamano: 20).foregroundStyle(Color.tomate)
            if let g = estado.grupo, g.localID == localID {
                Text(g.link).font(.txt(15.5, 800)).foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.8)
            } else {
                Esqueleto(alto: 16).frame(width: 170)
            }
            Spacer(minLength: 4)
            Button { if let g = estado.grupo { copiar("https://" + g.link, aviso: "Copiamos el link.", estado: estado) } } label: {
                HStack(spacing: 6) { Icono("copiar", tamano: 17); Text("Copiar") }
            }
            .buttonStyle(BotonZum(tipo: .secundario, chico: true))
            .disabled(estado.grupo == nil)
        }
        .padding(.leading, 14).padding(.trailing, 8).padding(.vertical, 8)
        .cajaBorde(radio: 16, color: .tinta, ancho: 2)
    }

    private var opciones: some View {
        VStack(spacing: 0) {
            Menu {
                ForEach([15, 30, 45, 60], id: \.self) { m in
                    Button("En \(m) minutos (" + Fecha.hora(.now.addingTimeInterval(Double(m) * 60)) + ")") { cierre = m }
                }
            } label: {
                HStack(spacing: 12) {
                    Ico("reloj")
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Se cierra a las " + Fecha.hora(.now.addingTimeInterval(Double(cierre) * 60))).font(.txt(15.5, 700)).foregroundStyle(Color.texto)
                        Text("Lo que esté listo a esa hora sale").font(.txt(13, 600)).foregroundStyle(Color.sec)
                    }
                    Spacer()
                    Icono("sig", tamano: 20).foregroundStyle(Color.sec)
                }
                .frame(minHeight: 56)
            }
            Separador()
            HStack(spacing: 12) {
                Ico("moto")
                VStack(alignment: .leading, spacing: 0) {
                    Text("El envío, entre todos").font(.txt(15.5, 700)).foregroundStyle(Color.texto)
                    Text(Formato.plata(porPersona) + " cada uno si son cuatro").font(.txt(13, 600)).foregroundStyle(Color.sec)
                }
                Spacer()
                Interruptor(activo: $envioCompartido, etiqueta: "El envío, entre todos")
            }
            .frame(minHeight: 56)
        }
        .padding(.horizontal, 14)
        .caja()
    }

    private func pasoComo(_ n: Int, _ t: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(n)").font(.tit(14)).foregroundStyle(Color.choco).frame(width: 28, height: 28).background(Circle().fill(Color.mostaza))
            Text(t).font(.txt(13, 700)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var pieArmar: some View {
        VStack(spacing: 4) {
            ShareLink(item: URL(string: "https://" + (estado.grupo?.link ?? "zum.ar")) ?? URL(fileURLWithPath: "/"),
                      message: Text("Pidamos juntos en \(local?.nombre ?? "zum"). Elegí lo tuyo y pagá tu parte:")) {
                HStack(spacing: 10) { Icono("compartir", tamano: 20); Text("Compartir link") }
            }
            .buttonStyle(.principal)
            .simultaneousGesture(TapGesture().onEnded {
                Task { @MainActor in try? await Task.sleep(for: .seconds(1.2)); withAnimation { paso = 1 } }
            })
            Button("Ver el pedido del grupo") { withAnimation { paso = 1 } }.buttonStyle(.deTexto)
        }
        .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 6)
    }

    // MARK: - c17

    private var carritoGrupo: some View {
        let g = estado.grupo
        let ps = g?.participantes ?? []
        let faltan = ps.filter { $0.estado != .pago }.count
        let minutos = max(1, Int((g?.cierra.timeIntervalSinceNow ?? 720) / 60))
        let mio = ps.first { $0.id == "vos" }
        return VStack(spacing: 0) {
            HStack {
                Redondo("atras", etiqueta: "Volver") { withAnimation { paso = 0 } }
                Spacer()
                Etiqueta((local?.nombre ?? "") + " · en grupo", tono: .choco, icono: "grupo")
                Spacer()
                ShareLink(item: URL(string: "https://" + (g?.link ?? "zum.ar")) ?? URL(fileURLWithPath: "/")) {
                    Icono("compartir", tamano: 21).foregroundStyle(Color.texto).frame(width: 42, height: 42)
                        .background(Circle().fill(Color.papel)).sombra().frame(width: 44, height: 44)
                }
                .accessibilityLabel("Compartir el link")
            }
            .padding(.horizontal, 16).frame(height: 52)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Titulo((faltan == 0 ? "Pagaron todos." : faltan == 1 ? "Falta uno." : "Faltan \(Self.numero(faltan)).") + "\nSe cierra a las " + Fecha.hora(g?.cierra ?? .now) + ".", tamano: 26)
                    HStack(spacing: 8) {
                        Text("\(g?.pagaron ?? 0) de \(ps.count) pagaron").font(.txt(14, 700)).foregroundStyle(Color.sec)
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.crema3)
                                Capsule().fill(Color.ok).frame(width: geo.size.width * CGFloat(g?.pagaron ?? 0) / CGFloat(max(1, ps.count)))
                            }
                        }
                        .frame(height: 8)
                        Text("\(minutos) min").font(.txt(14, 700)).foregroundStyle(Color.sec)
                    }
                    .padding(.top, 8)
                    VStack(spacing: 0) {
                        ForEach(Array(ps.enumerated()), id: \.element.id) { i, p in
                            if i > 0 { Separador() }
                            filaPersona(p)
                        }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 4)
                    .caja()
                    .padding(.top, 14)
                    Text("Si a las " + Fecha.hora(g?.cierra ?? .now) + " alguien no pagó, el pedido sale sin lo suyo. Nadie paga por otro.")
                        .font(.txt(13)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true).padding(.top, 12)
                }
                .padding(.horizontal, 20).padding(.bottom, 20)
            }
            VStack(spacing: 12) {
                HoyPagas(rotulo: "Tu parte", aclaracion: "Ya pagada con zas" + (envioCompartido ? " · envío " + Formato.plata(porPersona) : ""),
                         total: (mio?.monto ?? 0) + (envioCompartido ? porPersona : 0))
                Button { pedir() } label: { if pidiendo { ProgressView().tint(Color.sobreTinta) } else { Text(faltan == 0 ? "Pedir ahora" : "Pedir ahora con los que están") } }
                    .buttonStyle(.choco)
                    .disabled(pidiendo || g == nil)
            }
            .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 10)
            .background(Color.papel.ignoresSafeArea(edges: .bottom).shadow(color: Color.sombra.opacity(0.12), radius: 14, y: -8))
            .overlay(alignment: .top) { Separador() }
        }
    }

    static func numero(_ n: Int) -> String { ["cero", "uno", "dos", "tres", "cuatro", "cinco"][min(n, 5)] }

    private func filaPersona(_ p: Participante) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Avatar(iniciales: p.iniciales, tono: p.tono)
            VStack(alignment: .leading, spacing: 1) {
                Text(p.nombre).font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                Text(p.detalle).font(.txt(13)).foregroundStyle(Color.sec).lineLimit(1)
                if p.estado == .sinAbrir {
                    Button { Task { await estado.recordar(p.id) } } label: {
                        HStack(spacing: 4) { Icono(p.recordado ? "tilde" : "campana", tamano: 15); Text(p.recordado ? "Le avisamos" : "Recordarle") }
                            .font(.txt(13.5, 800)).foregroundStyle(p.recordado ? Color.ok : Color.tomateTexto)
                            .frame(minHeight: 32)
                    }
                    .buttonStyle(.plain)
                    .disabled(p.recordado)
                }
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 4) {
                if let m = p.monto {
                    Text(Formato.plata(m)).font(.txt(15, 800)).monospacedDigit().foregroundStyle(Color.texto)
                    if p.estado == .pago { Etiqueta("Pagó", tono: .verde, icono: "tilde").transition(.scale.combined(with: .opacity)) }
                    else { Etiqueta("En el carrito", tono: .neutra) }
                } else {
                    Text("—").font(.txt(15, 800)).foregroundStyle(Color.ter)
                }
            }
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }

    private func pedir() {
        pidiendo = true
        Task { @MainActor in
            defer { pidiendo = false }
            do {
                let p = try await estado.pedirGrupo()
                Haptico.exito()
                withAnimation { confirmado = p }
            } catch { estado.avisar(estado.mensaje(error), tipo: .error) }
        }
    }
}
