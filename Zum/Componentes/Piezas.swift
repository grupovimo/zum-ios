import SwiftUI

/// La tarjeta de local (.loc): foto con etiqueta, corazón y minutos; el logo monta la foto; nombre y datos abajo.
struct TarjetaLocal: View {
    let local: Local
    var alto: CGFloat = 150
    var detalle: Detalle = .completo
    var alTocar: () -> Void
    var alFavorito: () -> Void
    @Environment(Estado.self) private var estado

    enum Detalle { case corto, completo }

    var body: some View {
        Button(action: alTocar) {
            VStack(alignment: .leading, spacing: 0) {
                foto
                datos.padding(.top, 22).padding(.horizontal, 2)
            }
            .overlay(alignment: .topLeading) {
                LogoVista(logo: local.logo).padding(.leading, 12).padding(.top, alto - 24)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(Presionable(escala: 0.98))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(local.nombre). \(Formato.estrellas(local.estrellas)) estrellas. \(tiempo). \(envio)")
        .accessibilityAction(named: local.favorito ? "Sacar de favoritos" : "Agregar a favoritos", alFavorito)
    }

    private var tiempo: String { "\(local.minutos) a \(local.minutosHasta) minutos" }
    private var envio: String { local.envioGratis ? "Envío gratis" : "Envío " + Formato.plata(local.envio) }

    private var foto: some View {
        Foto(nombre: local.foto)
            .frame(height: alto)
            .overlay(alignment: .topLeading) { sobre.padding(10) }
            .overlay(alignment: .topTrailing) {
                Button(action: alFavorito) {
                    Icono("corazon", tamano: 19, lleno: local.favorito)
                        .foregroundStyle(local.favorito ? Color.tomate : Color.choco)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color(UIColor(hex: 0xFFFBF5, alpha: 0.92))))
                        .scaleEffect(local.favorito ? 1.05 : 1)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(Presionable(escala: 0.85))
                .padding(6)
                .accessibilityLabel(local.favorito ? "Sacar de favoritos" : "Agregar a favoritos")
            }
            .overlay(alignment: .bottomTrailing) { minutos.padding(10) }
            .overlay { if !local.abierto { cerrado } }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    @ViewBuilder private var sobre: some View {
        if local.repartePropio && detalle == .completo && local.destacado == nil {
            Etiqueta("Reparte el local", tono: .choco, icono: "moto")
        } else if let d = local.destacado, detalle == .completo {
            Etiqueta(d, tono: d == "Envío gratis" ? .mostaza : .mostaza)
        }
    }

    private var minutos: some View {
        VStack(spacing: 2) {
            Text("\(local.minutos)").font(.tit(13)).foregroundStyle(Color.texto)
            Text("min").font(.txtFijo(10.5, 700)).foregroundStyle(Color.sec)
        }
        .padding(.horizontal, 9).padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.papel))
        .sombra()
    }

    private var cerrado: some View {
        ZStack {
            Color.choco.opacity(0.55)
            VStack(spacing: 2) {
                Text("Cerrado ahora").font(.tit(17)).foregroundStyle(Color.crema)
                if let h = local.horario { Text(h).font(.txtFijo(13, 700)).foregroundStyle(Color.crema.opacity(0.9)) }
            }
        }
    }

    private var datos: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(local.nombre).font(.tit(17)).tracking(-0.17).foregroundStyle(Color.texto).lineLimit(1)
            if detalle == .completo {
                Meta(estrellas: local.estrellas, opiniones: local.opiniones,
                     partes: [local.rubro, local.envioGratis ? Formato.distancia(local.metros) : "Envío " + Formato.plata(local.envio)])
            } else {
                Meta(estrellas: local.estrellas, partes: [local.envioGratis ? "Envío gratis" : "Envío " + Formato.plata(local.envio)])
            }
        }
    }
}

/// Un plato en lista (.prod): texto a la izquierda y foto de 104 con el «+» (o la cantidad) montado.
struct FilaProducto: View {
    let producto: Producto
    var cantidad = 0
    var etiquetaExtra: AnyView?
    var deLocal: Local?
    var habilitado = true
    var alTocar: () -> Void
    var alSumar: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                Text(producto.nombre).font(.txt(16, 800)).foregroundStyle(Color.texto).fixedSize(horizontal: false, vertical: true)
                if !producto.descripcion.isEmpty {
                    Text(producto.descripcion).font(.txt(13.5)).foregroundStyle(Color.sec).lineLimit(2)
                        .lineSpacing(1.5).padding(.top, 3)
                }
                HStack(spacing: 8) {
                    Text(Formato.plata(producto.precio)).precio(16)
                    if let e = producto.etiqueta { Etiqueta(e) }
                    etiquetaExtra
                }
                .padding(.top, 8)
                if let l = deLocal {
                    HStack(spacing: 6) {
                        LogoVista(logo: l.logo, tamano: 20, aro: 0, conSombra: false)
                        Text(l.nombre + " · " + Formato.estrellas(l.estrellas)).font(.txt(13, 700)).foregroundStyle(Color.sec).lineLimit(1)
                    }
                    .padding(.top, 6)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Foto(nombre: producto.foto, espejo: producto.espejo)
                .frame(width: 104, height: 104)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(alignment: .bottomTrailing) { mas.offset(x: 6, y: 6) }
        }
        .padding(.vertical, 14)
        .contentShape(Rectangle())
        .onTapGesture { if habilitado { alTocar() } }
        .opacity(habilitado ? 1 : 0.55)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(producto.nombre + ", " + Formato.plata(producto.precio) + (cantidad > 0 ? ", \(cantidad) en tu pedido" : ""))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: "Agregar uno") { if habilitado { alSumar() } }
    }

    private var mas: some View {
        Button(action: alSumar) {
            ZStack {
                if cantidad > 0 {
                    Circle().fill(Color.tinta)
                    Text("\(cantidad)").font(.tit(15)).foregroundStyle(Color.sobreTinta)
                        .contentTransition(.numericText(value: Double(cantidad)))
                } else {
                    Circle().fill(Color.papel)
                    Icono("mas", tamano: 20).foregroundStyle(Color.texto)
                }
            }
            .frame(width: 36, height: 36)
            .sombraAlta()
            .frame(width: 44, height: 44)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: cantidad)
        }
        .buttonStyle(Presionable(escala: 0.85))
        .disabled(!habilitado)
        .accessibilityLabel("Agregar " + producto.nombre)
    }
}

/// Los renglones del ticket (.ticket).
struct Ticket: View {
    let lineas: [(String, String, Bool)]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(lineas.enumerated()), id: \.offset) { _, l in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(l.0).font(.txt(14.5, 600)).foregroundStyle(Color.sec)
                    Spacer(minLength: 8)
                    Text(l.1).font(.txt(14.5, 800)).monospacedDigit().foregroundStyle(l.2 ? Color.ok : Color.texto)
                        .contentTransition(.numericText())
                }
                .padding(.vertical, 3)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.papel).sombra())
    }
}

/// «Hoy pagás» (.hoy): rótulo con la aclaración y el total grande. Es la cara de cobrar-como-carrito.
struct HoyPagas: View {
    var rotulo = "Hoy pagás"
    let aclaracion: String
    let total: Centavos

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(rotulo).font(.tit(15)).foregroundStyle(Color.texto)
                Text(aclaracion).font(.txt(12.5, 700)).foregroundStyle(Color.sec).lineLimit(2).minimumScaleFactor(0.85)
            }
            Spacer(minLength: 8)
            Text(Formato.plata(total)).precio(34)
                .minimumScaleFactor(0.7)
                .contentTransition(.numericText(value: Double(total)))
                .animation(.spring(response: 0.35, dampingFraction: 0.85), value: total)
        }
        .accessibilityElement(children: .combine)
    }
}

/// La barra roja que flota abajo del local (.carro): cantidad, «Ver pedido» y el total.
struct BarraCarrito: View {
    let cantidad: Int
    let total: Centavos
    var alTocar: () -> Void

    var body: some View {
        Button(action: alTocar) {
            HStack(spacing: 12) {
                Text("\(cantidad)").font(.tit(17)).foregroundStyle(.white)
                    .contentTransition(.numericText(value: Double(cantidad)))
                    .frame(width: 40, height: 40)
                    .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Color.black.opacity(0.18)))
                Text("Ver pedido").font(.txt(17, 800)).foregroundStyle(.white)
                Spacer()
                Text(Formato.plata(total)).precio(18, color: .white)
                    .contentTransition(.numericText(value: Double(total)))
            }
            .padding(.leading, 10).padding(.trailing, 18)
            .frame(height: 60)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.tomateBoton))
            .shadow(color: Color.tomateBoton.opacity(0.55), radius: 15, y: 14)
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: total)
        }
        .buttonStyle(Presionable(escala: 0.98))
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .accessibilityLabel("Ver pedido, \(cantidad) productos, " + Formato.plata(total))
    }
}

/// El buscador que no escribe: abre la búsqueda (.buscador).
struct BuscadorBoton: View {
    var texto = "Pizza, farmacia, helado…"
    let alTocar: () -> Void
    var body: some View {
        Button(action: alTocar) {
            HStack(spacing: 10) {
                Icono("buscar", tamano: 21).foregroundStyle(Color.texto)
                Text(texto).font(.txt(15.5, 600)).foregroundStyle(Color.ter)
                Spacer()
            }
            .padding(.horizontal, 14)
            .frame(height: 50)
            .cajaBorde(radio: 16)
        }
        .buttonStyle(Presionable(escala: 0.98))
        .accessibilityLabel("Buscar")
    }
}

/// Logo de zum (la Z con las líneas de velocidad y la palabra).
struct LogoZum: View {
    var alto: CGFloat = 34
    var crema = false
    var body: some View {
        Image(crema ? "logo-crema" : "logo").resizable().scaledToFit().frame(height: alto)
            .accessibilityLabel("zum")
    }
}

/// El cuadradito de zas (la billetera): azul noche con el rayo amarillo.
struct LogoZas: View {
    var tamano: CGFloat = 22
    var body: some View {
        Image("zas").resizable().scaledToFit().frame(width: tamano, height: tamano)
            .clipShape(RoundedRectangle(cornerRadius: tamano * 0.23, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// Campo de texto del diseño (.campo y .aclar): papel, filo crema, foco tomate.
struct Campo: View {
    let placeholder: String
    @Binding var texto: String
    var icono: String? = nil
    var teclado: UIKeyboardType = .default
    var rotulo: String? = nil
    var foco: FocusState<Bool>.Binding

    var body: some View {
        HStack(spacing: 10) {
            if let i = icono { Icono(i, tamano: 19).foregroundStyle(Color.texto) }
            VStack(alignment: .leading, spacing: 1) {
                if let r = rotulo { Text(r).font(.txtFijo(11.5, 800)).tracking(0.7).textCase(.uppercase).foregroundStyle(Color.sec) }
                TextField("", text: $texto, prompt: Text(placeholder).foregroundStyle(Color.ter))
                    .font(.txt(15, 700))
                    .foregroundStyle(Color.texto)
                    .keyboardType(teclado)
                    .focused(foco)
            }
            if !texto.isEmpty && foco.wrappedValue {
                Button { texto = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Color.ter) }
                    .accessibilityLabel("Borrar")
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: rotulo == nil ? 50 : 56)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.papel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(foco.wrappedValue ? Color.tomateBoton : Color.linea, lineWidth: foco.wrappedValue ? 2 : 1.5))
        .animation(.easeOut(duration: 0.15), value: foco.wrappedValue)
    }
}
