import Foundation

/// La plata va siempre en centavos (Int): nada de Double para montos.
typealias Centavos = Int

struct Usuario: Hashable, Sendable {
    var nombre: String
    var iniciales: String
    var barrio: String
    var desde: String
    var telefono: String
}

/// Rubros del inicio (las fotos redondas de c03).
struct Categoria: Identifiable, Hashable, Sendable {
    let id: String
    var nombre: String
    var foto: String
    /// «23 pizzerías abiertas cerca»
    var plural: String
}

/// El logo tipográfico de cada local (app.js › LOC).
struct LogoLocal: Hashable, Sendable {
    var iniciales: String
    var fondo: UInt32
    var frente: UInt32
    /// La cruz de la farmacia en vez de letras.
    var cruz = false
}

enum TipoLocal: String, Hashable, Sendable { case comida, almacen, farmacia }

struct Local: Identifiable, Hashable, Sendable {
    let id: String
    var nombre: String
    /// Nombre corto para los favoritos («Varese»).
    var corto: String
    var logo: LogoLocal
    var tipo: TipoLocal = .comida
    var categorias: [String]
    var foto: String
    var estrellas: Double
    var opiniones: Int
    /// «Pizza a la piedra», «Hamburguesas».
    var rubro: String
    var direccion: String
    var metros: Int
    var minutos: Int
    var minutosHasta: Int
    var envio: Centavos
    var repartePropio: Bool
    /// La etiqueta sobre la foto («Más pedido en Güemes»).
    var destacado: String?
    var favorito: Bool
    var abierto = true
    var horario: String?
    var secciones: [Seccion]

    var envioGratis: Bool { envio == 0 }
    var productos: [Producto] { secciones.flatMap(\.productos) }
    func producto(_ id: String) -> Producto? { productos.first { $0.id == id } }
}

struct Seccion: Identifiable, Hashable, Sendable {
    let id: String
    var nombre: String
    var productos: [Producto]
}

struct Producto: Identifiable, Hashable, Sendable {
    let id: String
    var nombre: String
    var descripcion: String
    var precio: Centavos
    var foto: String
    var etiqueta: String?
    /// «500 g», «1 litro», «10 comprimidos».
    var unidad: String?
    var grupos: [GrupoOpciones] = []
    var sinStock = false
    var vuelve: String?
    var espejo = false
    /// Remedios que piden receta (no se agregan sueltos).
    var conReceta = false
}

/// Opciones de un plato: «Tamaño» (elegí 1, el precio es el del plato) o «Sumale» (opcionales que suman).
struct GrupoOpciones: Identifiable, Hashable, Sendable {
    enum Tipo: Hashable, Sendable { case unica, extras }
    let id: String
    var nombre: String
    var tipo: Tipo
    var opciones: [Opcion]
    /// En `extras`, cuántas se pueden marcar («Elegí hasta 4»).
    var maximo: Int? = nil
}

struct Opcion: Identifiable, Hashable, Sendable {
    let id: String
    var nombre: String
    var detalle: String?
    /// En `unica`, el precio del plato con esa opción; en `extras`, lo que suma.
    var precio: Centavos
    /// Cómo se nombra en el carrito («con fainá»).
    var enCarrito: String?
}

struct ItemCarrito: Identifiable, Hashable, Sendable {
    let id: String
    var productoID: String
    var nombre: String
    var foto: String
    /// «Grande, con fainá».
    var detalle: String?
    var aclaracion: String?
    var unitario: Centavos
    var cantidad: Int
    var total: Centavos { unitario * cantidad }
}

struct Carrito: Hashable, Sendable {
    var localID: String?
    var items: [ItemCarrito] = []
    var cantidad: Int { items.reduce(0) { $0 + $1.cantidad } }
    var subtotal: Centavos { items.reduce(0) { $0 + $1.total } }
    var vacio: Bool { items.isEmpty }
}

enum MedioElegido: Hashable, Sendable {
    case zas
    case tarjeta(String)
    case efectivo
}

/// Lo que se manda al pagar.
struct Checkout: Hashable, Sendable {
    var localID: String
    var items: [ItemCarrito]
    var direccionID: String
    var envio: Centavos
    var propina: Centavos
    var medio: MedioElegido
    var enGrupo = false
    var productos: Centavos { items.reduce(0) { $0 + $1.total } }
    var total: Centavos { productos + envio + propina }
}

enum EstadoPedido: Int, Hashable, Sendable, Comparable {
    case confirmado, preparando, enCamino, llego, entregado
    static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }

    var titulo: String {
        switch self {
        case .confirmado: return "Confirmado"
        case .preparando: return "En el horno"
        case .enCamino: return "En camino"
        case .llego: return "Llegó"
        case .entregado: return "Entregado"
        }
    }
}

struct Repartidor: Hashable, Sendable {
    var nombre: String
    var iniciales: String
    var foto: String?
    var estrellas: Double
    var vehiculo: String
}

struct Pedido: Identifiable, Hashable, Sendable {
    let id: String
    /// El número que se ve («Pedido 4821»); también es el código de entrega.
    var numero: String
    var localID: String
    var items: [ItemCarrito]
    var envio: Centavos
    var propina: Centavos
    var medio: MedioElegido
    var fecha: Date
    var llegaDesde: Date
    var llegaHasta: Date
    var estado: EstadoPedido
    var repartidor: Repartidor?
    var direccion: String
    var enGrupo = false
    var calificado = false
    /// Cuánto del camino hizo la moto (0 a 1). Lo manda el servidor con la posición del repartidor.
    var recorrido: Double = 0
    /// Resumen para listas cuando no hay detalle («1 kg, 4 gustos»).
    var resumenFijo: String?

    var productos: Centavos { items.reduce(0) { $0 + $1.total } }
    var total: Centavos { productos + envio + propina }
    var activo: Bool { estado < .entregado }
    var resumen: String {
        if let r = resumenFijo { return r }
        let n = items.map { $0.nombre }
        guard let p = n.first else { return "" }
        return n.count == 1 ? p : p + ", " + n.dropFirst().map { $0.lowercased() }.joined(separator: ", ")
    }
}

struct Direccion: Identifiable, Hashable, Sendable {
    let id: String
    var nombre: String
    var calle: String
    var piso: String
    var barrio: String
    var indicaciones: String
    var icono: String
    var cobertura = true

    /// «Alberti 2450, 3.º B».
    var linea: String { piso.isEmpty ? calle : calle + ", " + piso }
}

struct Tarjeta: Identifiable, Hashable, Sendable {
    enum Marca: String, Hashable, Sendable { case visa, debito, master }
    let id: String
    var marca: Marca
    var ultimos: String
    var vence: String
    var principal: Bool

    var nombre: String {
        switch marca {
        case .visa: return "Visa crédito ···· " + ultimos
        case .debito: return "Débito ···· " + ultimos
        case .master: return "Mastercard ···· " + ultimos
        }
    }
    var corto: String { (marca == .visa ? "Visa" : marca == .master ? "Master" : "Débito") + " ···· " + ultimos }
}

struct Medios: Hashable, Sendable {
    var zasConectada: Bool
    var zasSaldo: Centavos
    var tarjetas: [Tarjeta]
    var efectivo: Bool
    var principal: Tarjeta? { tarjetas.first(where: \.principal) ?? tarjetas.first }
}

struct Participante: Identifiable, Hashable, Sendable {
    enum Estado: Hashable, Sendable { case pago, eligiendo, sinAbrir }
    let id: String
    var nombre: String
    var iniciales: String
    var tono: Int
    var detalle: String
    var monto: Centavos?
    var estado: Estado
    var recordado = false
}

struct Grupo: Identifiable, Hashable, Sendable {
    let id: String
    var localID: String
    var link: String
    var cierra: Date
    var envioCompartido: Bool
    var participantes: [Participante]
    var pagaron: Int { participantes.filter { $0.estado == .pago }.count }
}

struct Mensaje: Identifiable, Hashable, Sendable {
    let id: String
    var deMi: Bool
    var texto: String
    var hora: Date
    /// Las líneas del sistema («Matías retiró tu pedido»).
    var sistema = false
    var icono: String?
}

struct Receta: Identifiable, Hashable, Sendable {
    enum Estado: Hashable, Sendable { case revision, lista }
    let id: String
    var fecha: Date
    var estado: Estado
    var farmaceutica: String
    var precio: Centavos?
    var remedio: String?
}

struct Aviso: Identifiable, Hashable {
    enum Tipo { case ok, info, error }
    let id = UUID()
    var texto: String
    var tipo: Tipo
}

/// Todo lo que se dibuja al abrir la app.
struct Panel: Hashable, Sendable {
    var usuario: Usuario
    var direcciones: [Direccion]
    var direccionID: String?
    var medios: Medios
    var categorias: [Categoria]
    var locales: [Local]
    var pedidos: [Pedido]
    var recetas: [Receta] = []
    var avisarCobertura = true
    var avisoEstado = true
    var avisoPromos = false
}

enum ErrorZum: Error, Equatable, LocalizedError {
    case sinConexion
    case sinSaldo(falta: Centavos)
    case tarjetaRechazada
    case sinCobertura(barrio: String, km: Int)
    case localCerrado
    case tarjetaInvalida
    case zasDesconectada

    var errorDescription: String? {
        switch self {
        case .sinConexion: return "Sin conexión. No te cobramos nada; probá de nuevo en un rato."
        case .sinSaldo(let f): return "Te faltan " + Formato.plata(f) + " de saldo en zas."
        case .tarjetaRechazada: return "El banco rechazó la tarjeta. No te cobramos nada."
        case .sinCobertura(let b, _): return "Todavía no llegamos a " + b + "."
        case .localCerrado: return "El local cerró recién. Tu pedido queda guardado."
        case .tarjetaInvalida: return "Revisá el número, el vencimiento y el código."
        case .zasDesconectada: return "Conectá zas para pagar con tu saldo."
        }
    }
}
