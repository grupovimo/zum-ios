import SwiftUI

/// c21 · Cuenta: Ana, su zas, direcciones, medios, favoritos, avisos, ayuda, tus datos y «¿Tenés un local?».
struct CuentaPantalla: View {
    @Environment(Estado.self) private var estado
    @AppStorage("apariencia") private var apariencia = Apariencia.claro.rawValue
    @AppStorage("fase") private var fase = Fase.lista.rawValue
    @State private var editar = false
    @State private var salir = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 14) {
                    Avatar(iniciales: estado.usuario.iniciales, tono: 0, tamano: 60)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(estado.usuario.nombre).font(.tit(22)).foregroundStyle(Color.texto)
                        Text(estado.usuario.barrio + " · pide desde " + estado.usuario.desde).font(.txt(13.5, 600)).foregroundStyle(Color.sec)
                    }
                    Spacer()
                    Redondo("editar", etiqueta: "Editar tus datos") { editar = true }
                }
                .padding(.top, 4)
                zas.padding(.top, 16)
                grupo {
                    nav("pin", "Direcciones", resumenDirecciones, .direcciones)
                    Separador()
                    nav("tarjeta", "Medios de pago", resumenMedios, .medios)
                    Separador()
                    nav("corazon", "Favoritos", estado.favoritos.isEmpty ? "Ninguno todavía" : estado.favoritos.count == 1 ? "1 local" : "\(estado.favoritos.count) locales", .favoritos)
                    Separador()
                    nav("campana", "Avisos", "Estado del pedido, nada de spam", .avisos)
                }
                grupo {
                    nav("ayuda", "Ayuda", "Te atiende una persona", .ayuda(estado.ultimoPedido?.id), tono: .rojo)
                    Separador()
                    nav("candado", "Tus datos", "Qué guardamos y cómo borrarlo", .tusDatos)
                    Separador()
                    Menu {
                        Picker("Apariencia", selection: $apariencia) {
                            ForEach(Apariencia.allCases) { a in Text(a.titulo).tag(a.rawValue) }
                        }
                    } label: {
                        FilaNav(icono: apariencia == Apariencia.oscuro.rawValue ? "luna" : "sol", titulo: "Apariencia",
                                bajada: Apariencia(rawValue: apariencia)?.titulo ?? "", alto: 54)
                    }
                    Separador()
                    nav("ajustes", "Probar estados", "Cuenta nueva, cobro rechazado, sin conexión", .probar)
                }
                Button { copiar("https://grupovimo.com.ar/zum/locales", aviso: "Copiamos el link para sumar tu local.", estado: estado) } label: {
                    HStack(spacing: 12) {
                        Ico("tienda", tono: .choco)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("¿Tenés un local?").font(.tit(15)).foregroundStyle(Color.choco)
                            Text("Sumalo a zum sin pagar el 30 %.").font(.txt(13.5, 700)).foregroundStyle(Color(UIColor(hex: 0x4A3800)))
                        }
                        Spacer()
                        Icono("sig", tamano: 20).foregroundStyle(Color.choco)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(UIColor(hex: 0xFCEBB4))))
                }
                .buttonStyle(Presionable(escala: 0.99))
                .padding(.top, 14)
                Button("Cerrar sesión") { salir = true }.buttonStyle(.deTexto).frame(maxWidth: .infinity).padding(.top, 10)
                Text("zum · hecho en Mar del Plata · versión " + (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""))
                    .font(.txt(12, 600)).foregroundStyle(Color.ter).frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20).padding(.bottom, 28)
        }
        .background(Color.fondo)
        .sheet(isPresented: $editar) {
            EditarDatosHoja().presentationDetents([.medium]).presentationCornerRadius(28).presentationBackground(Color.fondo)
        }
        .confirmationDialog("¿Cerrar sesión?", isPresented: $salir, titleVisibility: .visible) {
            Button("Cerrar sesión", role: .destructive) {
                Task { await estado.reiniciar(cuentaNueva: false) }
                withAnimation { fase = Fase.bienvenida.rawValue }
            }
        } message: { Text("Tus pedidos y direcciones quedan guardados.") }
    }

    private var resumenDirecciones: String {
        let n = estado.panel.direcciones.map(\.nombre)
        if n.count <= 2 { return n.joined(separator: " y ") }
        return n.prefix(2).joined(separator: ", ") + " y \(n.count - 2) más"
    }

    private var resumenMedios: String {
        var p: [String] = []
        if estado.medios.zasConectada { p.append("zas") }
        if let t = estado.medios.principal { p.append(t.corto) }
        if estado.medios.efectivo { p.append("efectivo") }
        return p.isEmpty ? "Agregá uno" : p.joined(separator: ", ")
    }

    private var zas: some View {
        HStack(spacing: 12) {
            LogoZas(tamano: 40)
            VStack(alignment: .leading, spacing: 1) {
                Text("Tu zas").font(.txt(15.5, 800)).foregroundStyle(.white)
                Text(estado.medios.zasConectada ? "Pagás en un toque, sin tarjeta" : "Conectala y pagás en un toque").font(.txt(13)).foregroundStyle(Color.zasGris)
            }
            Spacer()
            if estado.medios.zasConectada {
                Text(Formato.plata(estado.medios.zasSaldo)).font(.tit(19)).monospacedDigit().foregroundStyle(Color.zasAmarillo)
                    .contentTransition(.numericText(value: Double(estado.medios.zasSaldo)))
            } else {
                Button("Conectar") {
                    Task { do { try await estado.conectarZas(); estado.avisar("Listo, zas quedó conectada.") } catch { estado.avisar(estado.mensaje(error), tipo: .error) } }
                }
                .font(.txt(14, 800)).foregroundStyle(Color.zasNoche).padding(.horizontal, 14).frame(height: 36)
                .background(Capsule().fill(Color.zasAmarillo))
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.zasNoche))
        .accessibilityElement(children: .combine)
    }

    private func grupo<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack(spacing: 0) { c() }.padding(.horizontal, 14).caja().padding(.top, 14)
    }

    private func nav(_ i: String, _ t: String, _ b: String, _ r: Ruta, tono: Ico.Tono = .neutro) -> some View {
        Button { estado.ir(r) } label: { FilaNav(icono: i, tono: tono, titulo: t, bajada: b, alto: 54) }
            .buttonStyle(Presionable(escala: 0.99))
    }
}

/// Nombre y teléfono.
struct EditarDatosHoja: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var nombre = ""
    @State private var telefono = ""
    @FocusState private var f1: Bool
    @FocusState private var f2: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Capsule().fill(Color.linea2).frame(width: 40, height: 5).frame(maxWidth: .infinity).padding(.top, 10).padding(.bottom, 4)
            Titulo("Tus datos", tamano: 26)
            Campo(placeholder: "Tu nombre", texto: $nombre, icono: "usuario", rotulo: "Nombre", foco: $f1)
            Campo(placeholder: "223 …", texto: $telefono, icono: "cel", teclado: .phonePad, rotulo: "Teléfono", foco: $f2)
            Text("El local ve tu nombre; tu teléfono queda oculto.").font(.txt(13)).foregroundStyle(Color.sec)
            Spacer(minLength: 0)
            Button("Guardar") {
                let n = nombre.trimmingCharacters(in: .whitespaces)
                if !n.isEmpty { estado.panel.usuario.nombre = n; estado.panel.usuario.iniciales = Formato.iniciales(n) }
                estado.panel.usuario.telefono = telefono
                estado.avisar("Guardamos tus datos.")
                cerrar()
            }
            .buttonStyle(.principal)
            .disabled(nombre.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal, 20).padding(.bottom, 12)
        .onAppear { nombre = estado.usuario.nombre; telefono = estado.usuario.telefono }
    }
}

/// c22 · Direcciones: el mapita, la elegida con radio, editar y agregar.
struct DireccionesPantalla: View {
    @Environment(Estado.self) private var estado
    @State private var editando: Direccion?

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Direcciones")
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ZStack {
                        MapaMdP(costa: 0.8, calles: [CalleMapa(nombre: estado.direccion?.calle.components(separatedBy: " ").first ?? "", x: 40, y: 90, angulo: -36)])
                        PinCasa().offset(y: -22)
                    }
                    .frame(height: 150)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .sombra()
                    .padding(.top, 4)
                    VStack(spacing: 0) {
                        ForEach(Array(estado.panel.direcciones.enumerated()), id: \.element.id) { i, d in
                            if i > 0 { Separador() }
                            HStack(spacing: 12) {
                                Button { Task { await estado.elegirDireccion(d.id) } } label: {
                                    HStack(spacing: 12) {
                                        Radio(on: d.id == estado.direccion?.id)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(d.nombre).font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                                            Text(d.linea + " · " + d.barrio).font(.txt(13.5)).foregroundStyle(Color.sec).lineLimit(1)
                                            if !d.indicaciones.isEmpty { Text(d.indicaciones).font(.txt(12.5, 600)).foregroundStyle(Color.ter).lineLimit(1) }
                                        }
                                        Spacer(minLength: 0)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                Redondo("editar", etiqueta: "Editar " + d.nombre, tamano: 36, plano: true) { editando = d }
                            }
                            .padding(.vertical, 14)
                            .contextMenu {
                                Button("Editar") { editando = d }
                                if estado.panel.direcciones.count > 1 {
                                    Button("Borrar", role: .destructive) { Task { await estado.borrarDireccion(d.id) } }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 14).caja().padding(.top, 16)
                    Button { estado.abrir(.direccion) } label: {
                        HStack(spacing: 12) { Ico("mas", tono: .rojo); Text("Agregar una dirección").font(.txt(15.5, 800)); Spacer() }
                            .foregroundStyle(Color.tomateTexto).padding(14)
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.linea2, lineWidth: 2))
                    }
                    .buttonStyle(Presionable(escala: 0.99))
                    .padding(.top, 14)
                }
                .padding(.horizontal, 20).padding(.bottom, 28)
            }
        }
        .background(Color.fondo)
        .sheet(item: $editando) { d in
            EditarDireccionHoja(direccion: d).presentationDetents([.medium, .large]).presentationCornerRadius(28).presentationBackground(Color.fondo)
        }
    }
}

struct EditarDireccionHoja: View {
    let direccion: Direccion
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var nombre = ""
    @State private var piso = ""
    @State private var indicaciones = ""
    @State private var guardando = false
    @FocusState private var f1: Bool
    @FocusState private var f2: Bool
    @FocusState private var f3: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Capsule().fill(Color.linea2).frame(width: 40, height: 5).frame(maxWidth: .infinity).padding(.top, 10).padding(.bottom, 4)
            Titulo(direccion.calle, tamano: 24)
            Text(direccion.barrio + ", Mar del Plata").font(.txt(14)).foregroundStyle(Color.sec)
            Campo(placeholder: "Casa, Trabajo…", texto: $nombre, rotulo: "Nombre", foco: $f1)
            Campo(placeholder: "3.º B", texto: $piso, rotulo: "Piso, depto", foco: $f2)
            Campo(placeholder: "Ej.: el timbre no anda, llamá", texto: $indicaciones, rotulo: "Indicaciones", foco: $f3)
            Spacer(minLength: 0)
            Button { guardar() } label: { if guardando { ProgressView().tint(.white) } else { Text("Guardar") } }
                .buttonStyle(.principal).disabled(guardando)
        }
        .padding(.horizontal, 20).padding(.bottom, 12)
        .onAppear { nombre = direccion.nombre; piso = direccion.piso; indicaciones = direccion.indicaciones }
    }

    private func guardar() {
        var d = direccion
        d.nombre = nombre.isEmpty ? direccion.nombre : nombre
        d.piso = piso
        d.indicaciones = indicaciones
        guardando = true
        Task { @MainActor in
            defer { guardando = false }
            do { try await estado.guardarDireccion(d); estado.avisar("Guardamos la dirección."); cerrar() }
            catch { estado.avisar(estado.mensaje(error), tipo: .error) }
        }
    }
}

/// c23 · Medios de pago: zas (con por qué conviene), tarjetas, efectivo y agregar.
struct MediosPantalla: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Medios de pago")
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 12) {
                            LogoZas(tamano: 44)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("zas").font(.tit(18)).foregroundStyle(.white)
                                Text(estado.medios.zasConectada ? "Conectada · " + estado.usuario.nombre : "Sin conectar").font(.txt(13)).foregroundStyle(Color.zasGris)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(Formato.plata(estado.medios.zasSaldo)).font(.tit(22)).monospacedDigit().foregroundStyle(Color.zasAmarillo)
                                Text("saldo").font(.txtFijo(11.5, 700)).foregroundStyle(Color.zasGris)
                            }
                        }
                        (Text("Con zas la plata le llega al local en el momento y paga ") + Text("menos comisión").foregroundColor(Color.zasAmarillo).bold()
                         + Text(" que con tarjeta."))
                            .font(.txt(13)).foregroundStyle(Color(UIColor(hex: 0xDADCE4))).lineSpacing(2)
                            .padding(.top, 12).frame(maxWidth: .infinity, alignment: .leading)
                            .overlay(alignment: .top) { Rectangle().fill(Color(UIColor(hex: 0x2A2D3A))).frame(height: 1).offset(y: 0) }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.zasNoche))
                    .padding(.top, 4)
                    VStack(spacing: 0) {
                        ForEach(estado.medios.tarjetas) { t in
                            HStack(spacing: 12) {
                                marca(t)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(t.nombre).font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                                    Text("Vence " + t.vence).font(.txt(13.5)).foregroundStyle(Color.sec)
                                }
                                Spacer()
                                if t.principal { Etiqueta("Principal", tono: .neutra) }
                                else {
                                    Button("Usar") { Task { await estado.guardarMedios(principal: t.id); estado.avisar("Ahora " + t.corto + " es la principal.") } }
                                        .font(.txt(14, 800)).foregroundStyle(Color.tomateTexto).frame(minHeight: 44)
                                }
                            }
                            .frame(minHeight: 60)
                            Separador()
                        }
                        HStack(spacing: 12) {
                            Icono("billete", tamano: 22).foregroundStyle(Color.ok)
                                .frame(width: 46, height: 32).background(RoundedRectangle(cornerRadius: 7).fill(Color.okSuave))
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Efectivo").font(.txt(15.5, 800)).foregroundStyle(Color.texto)
                                Text("Al recibir, con vuelto").font(.txt(13.5)).foregroundStyle(Color.sec)
                            }
                            Spacer()
                            Interruptor(activo: Binding(get: { estado.medios.efectivo }, set: { v in Task { await estado.guardarMedios(efectivo: v) } }),
                                        etiqueta: "Pagar en efectivo")
                        }
                        .frame(minHeight: 60)
                    }
                    .padding(.horizontal, 14).caja().padding(.top, 14)
                    Button { estado.abrir(.agregarTarjeta) } label: {
                        HStack(spacing: 12) { Ico("mas", tono: .rojo); Text("Agregar tarjeta").font(.txt(15.5, 800)); Spacer() }
                            .foregroundStyle(Color.tomateTexto).padding(14)
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.linea2, lineWidth: 2))
                    }
                    .buttonStyle(Presionable(escala: 0.99))
                    .padding(.top, 14)
                    HStack(alignment: .top, spacing: 8) {
                        Icono("candado", tamano: 17).foregroundStyle(Color.sec)
                        Text("Los datos de tus tarjetas los guarda el procesador de pagos. zum no los ve.").font(.txt(13)).foregroundStyle(Color.sec)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 14)
                }
                .padding(.horizontal, 20).padding(.bottom, 28)
            }
        }
        .background(Color.fondo)
    }

    private func marca(_ t: Tarjeta) -> some View {
        let (fondo, texto): (UInt32, String) = t.marca == .visa ? (0x1A1F71, "VISA") : t.marca == .master ? (0xEB001B, "MC") : (0x231F20, "")
        return Text(texto).font(.tit(12, 1000)).foregroundStyle(.white)
            .frame(width: 46, height: 32).background(RoundedRectangle(cornerRadius: 7).fill(Color(UIColor(hex: fondo))))
    }
}

/// Agregar tarjeta (la guarda el procesador; acá se simula la validación).
struct AgregarTarjetaHoja: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var numero = ""
    @State private var vence = ""
    @State private var codigo = ""
    @State private var guardando = false
    @State private var error: String?
    @FocusState private var f1: Bool
    @FocusState private var f2: Bool
    @FocusState private var f3: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Capsule().fill(Color.linea2).frame(width: 40, height: 5).frame(maxWidth: .infinity).padding(.top, 10).padding(.bottom, 4)
            Titulo("Agregar tarjeta", tamano: 26)
            Campo(placeholder: "4821 1234 5678 9012", texto: $numero, icono: "tarjeta", teclado: .numberPad, rotulo: "Número", foco: $f1)
                .onChange(of: numero) { _, n in let f = Formato.numeroTarjeta(n); if f != n { numero = f } }
            HStack(spacing: 10) {
                Campo(placeholder: "MM/AA", texto: $vence, teclado: .numberPad, rotulo: "Vence", foco: $f2)
                    .onChange(of: vence) { _, v in
                        let d = String(Formato.digitos(v).prefix(4))
                        let f = d.count > 2 ? String(d.prefix(2)) + "/" + String(d.dropFirst(2)) : d
                        if f != v { vence = f }
                    }
                Campo(placeholder: "123", texto: $codigo, teclado: .numberPad, rotulo: "Código", foco: $f3)
                    .onChange(of: codigo) { _, c in let d = String(Formato.digitos(c).prefix(4)); if d != c { codigo = d } }
            }
            if let e = error { Text(e).font(.txt(13.5, 700)).foregroundStyle(Color.tomateTexto) }
            HStack(alignment: .top, spacing: 8) {
                Icono("candado", tamano: 16).foregroundStyle(Color.sec)
                Text("La guarda el procesador de pagos. zum no ve los números.").font(.txt(13)).foregroundStyle(Color.sec)
            }
            Spacer(minLength: 0)
            Button { guardar() } label: { if guardando { ProgressView().tint(.white) } else { Text("Guardar tarjeta") } }
                .buttonStyle(.principal)
                .disabled(guardando || Formato.digitos(numero).count < 16 || Formato.digitos(vence).count < 4 || codigo.count < 3)
        }
        .padding(.horizontal, 20).padding(.bottom, 12)
        .onAppear { f1 = true }
    }

    private func guardar() {
        guardando = true
        error = nil
        Task { @MainActor in
            defer { guardando = false }
            do {
                try await estado.agregarTarjeta(numero: numero, vence: vence, codigo: codigo)
                if let t = estado.medios.tarjetas.last { estado.medio = .tarjeta(t.id) }
                estado.avisar("Listo, guardamos la tarjeta.")
                cerrar()
            } catch {
                Haptico.error()
                withAnimation { self.error = estado.mensaje(error) }
            }
        }
    }
}
