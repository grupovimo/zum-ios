import SwiftUI

/// c01 · Bienvenida: la foto de la entrega en la puerta, el sello de Mar del Plata y las tres formas de entrar
/// (Apple y Google simulados; el número con código por SMS).
struct BienvenidaPantalla: View {
    var conNumero = false
    let alEntrar: () -> Void
    @State private var entrando: String?
    @State private var numero = false
    @State private var visto = false
    @State private var legal: String?

    var body: some View {
        GeometryReader { g in
            let altoPanel = min(452, g.size.height * 0.56)
            ZStack(alignment: .bottom) {
                Foto(nombre: "zum-foto-puerta")
                    .scaleEffect(visto ? 1.0 : 1.08, anchor: .init(x: 0.5, y: 0.3))
                    .frame(width: g.size.width, height: g.size.height - altoPanel + 40 + g.safeAreaInsets.top)
                    .overlay(LinearGradient(stops: [.init(color: Color(UIColor(hex: 0x24130A, alpha: 0.35)), location: 0),
                                                    .init(color: .clear, location: 0.26)], startPoint: .top, endPoint: .bottom))
                    .frame(maxHeight: .infinity, alignment: .top)
                    .ignoresSafeArea(edges: .top)
                    .accessibilityLabel("Un repartidor entrega una bolsa en la puerta de una casa")
                sello
                    .rotationEffect(.degrees(-4))
                    .scaleEffect(visto ? 1 : 0.6)
                    .opacity(visto ? 1 : 0)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 18)
                    .padding(.bottom, altoPanel - 22)
                panel
                    .frame(height: altoPanel + g.safeAreaInsets.bottom, alignment: .top)
                    .offset(y: visto ? 0 : 60)
                    .opacity(visto ? 1 : 0)
            }
            .ignoresSafeArea(edges: .bottom)
        }
        .background(Color.fondo)
        .onAppear {
            withAnimation(.easeOut(duration: 1.6)) { visto = true }
            if conNumero { numero = true }
        }
        .sheet(isPresented: $numero) {
            EntrarConNumero { numero = false; Task { @MainActor in try? await Task.sleep(for: .milliseconds(350)); alEntrar() } }
                .presentationDetents([.medium])
                .presentationCornerRadius(28)
                .presentationBackground(Color.fondo)
        }
        .sheet(item: Binding(get: { legal.map(TextoLegal.init) }, set: { legal = $0?.titulo })) { t in
            LegalHoja(titulo: t.titulo).presentationDetents([.medium, .large]).presentationBackground(Color.fondo)
        }
    }

    private var sello: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("Hecho en Mar del Plata").font(.tit(14))
            Text("Atiende una persona").font(.txtFijo(11, 800)).opacity(0.9)
        }
        .foregroundStyle(Color.choco)
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.mostaza))
        .sombraAlta()
        .accessibilityElement(children: .combine)
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 0) {
            LogoZum(alto: 34)
            Titulo("Lo de tu barrio, en tu puerta.", tamano: 33).padding(.top, 16)
            Text("Pizzerías, heladerías, súper y farmacias, al mismo precio que en el mostrador.")
                .parrafo(15)
                .frame(maxWidth: 320, alignment: .leading)
                .padding(.top, 10)
            VStack(spacing: 10) {
                Button { entrar("apple") } label: {
                    HStack(spacing: 10) {
                        if entrando == "apple" { ProgressView().tint(Color.sobreTinta) } else { Image(systemName: "apple.logo").font(.system(size: 19, weight: .semibold)) }
                        Text("Seguir con Apple")
                    }
                }
                .buttonStyle(.choco)
                Button { entrar("google") } label: {
                    HStack(spacing: 10) {
                        if entrando == "google" { ProgressView().tint(Color.texto) } else { LogoGoogle().frame(width: 19, height: 19) }
                        Text("Seguir con Google")
                    }
                }
                .buttonStyle(.secundario)
                Button("Entrar con mi número") { numero = true }
                    .buttonStyle(.deTexto)
                    .frame(height: 40)
            }
            .disabled(entrando != nil)
            .padding(.top, 20)
            HStack(spacing: 0) {
                Text("Al seguir aceptás los ")
                Button("Términos") { legal = "Términos" }.font(.txt(12.5, 800)).underline().foregroundStyle(Color.texto)
                Text(" y la ")
                Button("Privacidad") { legal = "Privacidad" }.font(.txt(12.5, 800)).underline().foregroundStyle(Color.texto)
                Text(".")
            }
            .font(.txt(12.5))
            .foregroundStyle(Color.sec)
            .frame(maxWidth: .infinity)
            .padding(.top, 6)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 24)
        .padding(.top, 26)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32, style: .continuous).fill(Color.fondo)
        )
    }

    private func entrar(_ como: String) {
        Haptico.tocar()
        withAnimation { entrando = como }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1100))
            Haptico.exito()
            alEntrar()
        }
    }
}

private struct TextoLegal: Identifiable { let titulo: String; var id: String { titulo } }

/// La G de Google en sus cuatro colores.
struct LogoGoogle: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, l = w * 0.2
            ZStack {
                arco(0.0, 0.125, .init(red: 0.26, green: 0.52, blue: 0.96), l)
                arco(0.125, 0.375, .init(red: 0.2, green: 0.66, blue: 0.33), l).rotationEffect(.degrees(0))
                arco(0.375, 0.625, .init(red: 0.98, green: 0.74, blue: 0.02), l)
                arco(0.625, 0.875, .init(red: 0.92, green: 0.26, blue: 0.21), l)
                Rectangle().fill(Color(red: 0.26, green: 0.52, blue: 0.96)).frame(width: w * 0.48, height: l)
                    .offset(x: w * 0.22)
            }
        }
        .accessibilityHidden(true)
    }
    private func arco(_ a: CGFloat, _ b: CGFloat, _ c: Color, _ l: CGFloat) -> some View {
        Circle().trim(from: a, to: b).stroke(c, style: StrokeStyle(lineWidth: l)).padding(l / 2)
    }
}

/// «Entrar con mi número»: el teléfono, el código de 4 números (llega solo por SMS en la maqueta) y listo.
struct EntrarConNumero: View {
    let alEntrar: () -> Void
    @State private var telefono = ""
    @State private var codigo = ""
    @State private var paso = 0
    @State private var enviando = false
    @FocusState private var foco: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color.linea2).frame(width: 40, height: 5).frame(maxWidth: .infinity).padding(.top, 10).padding(.bottom, 18)
            if paso == 0 {
                Titulo("¿Cuál es tu número?", tamano: 26)
                Text("Te mandamos un código por SMS. No lo usamos para nada más.").parrafo(14.5).padding(.top, 6)
                HStack(spacing: 10) {
                    Text("+54").font(.txt(16, 800)).foregroundStyle(Color.texto)
                        .frame(width: 64, height: 54).cajaBorde(radio: 14)
                    Campo(placeholder: "223 592-6772", texto: $telefono, teclado: .phonePad, foco: $foco)
                }
                .padding(.top, 18)
                Spacer(minLength: 12)
                Button {
                    enviar()
                } label: {
                    if enviando { ProgressView().tint(.white) } else { Text("Mandarme el código") }
                }
                .buttonStyle(.principal)
                .disabled(Formato.digitos(telefono).count < 10 || enviando)
            } else {
                Titulo("Escribí el código", tamano: 26)
                Text("Lo mandamos al +54 " + telefono + ".").parrafo(14.5).padding(.top, 6)
                HStack(spacing: 10) {
                    ForEach(0..<4, id: \.self) { i in
                        let c = Array(codigo)
                        Text(i < c.count ? String(c[i]) : "")
                            .font(.tit(34, 1000))
                            .frame(width: 62, height: 72)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.papel))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(i == c.count ? Color.tomateBoton : Color.linea2, lineWidth: 2))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 20)
                .overlay {
                    TextField("", text: $codigo).keyboardType(.numberPad).textContentType(.oneTimeCode)
                        .focused($foco).opacity(0.02)
                        .onChange(of: codigo) { _, n in
                            codigo = String(Formato.digitos(n).prefix(4))
                            if codigo.count == 4 { Haptico.exito(); alEntrar() }
                        }
                }
                Text("Llega en unos segundos.").font(.txt(13)).foregroundStyle(Color.sec).frame(maxWidth: .infinity).padding(.top, 12)
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
        .onAppear { foco = true }
    }

    private func enviar() {
        enviando = true
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(900))
            enviando = false
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { paso = 1 }
            foco = true
            // En la maqueta el SMS «llega» solo.
            try? await Task.sleep(for: .milliseconds(1600))
            for d in "4821" {
                try? await Task.sleep(for: .milliseconds(140))
                codigo.append(d)
            }
        }
    }
}

/// Términos o Privacidad (resumen claro, AAIP).
struct LegalHoja: View {
    let titulo: String
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Titulo(titulo, tamano: 26).padding(.top, 24)
                if titulo == "Privacidad" {
                    Text("Guardamos tu nombre, tu teléfono, tus direcciones y tus pedidos para poder entregarte. Al local le llega tu nombre y la dirección; al repartidor, la dirección y las indicaciones. Tus tarjetas las guarda el procesador de pagos: zum no las ve.").parrafo()
                    Text("Podés pedir una copia de tus datos o borrarlos desde Cuenta › Tus datos. Responsable: Grupo Vimo, Mar del Plata. Escribinos a privacidad@grupovimo.com.ar.").parrafo()
                } else {
                    Text("zum conecta a locales de Mar del Plata con personas que piden. El precio de cada producto es el del mostrador; el envío y la propina se muestran antes de pagar y no hay cargos escondidos.").parrafo()
                    Text("Si algo llega mal por culpa nuestra, te devolvemos la plata nosotros. Los remedios con receta los entrega la farmacia.").parrafo()
                }
            }
            .padding(.horizontal, 24)
        }
    }
}
