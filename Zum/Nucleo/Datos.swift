import Foundation

/// Lo que la app le pide al servidor. Hoy lo cumple `DatosDeMuestra` (en memoria); para conectar el backend de zum
/// alcanza con otra implementación (`DatosApi`) y pasarla al crear `Estado(datos:)`.
/// Regla: nada de `async let` (cierra la app en Release); las llamadas van una detrás de otra.
protocol Datos: AnyObject, Sendable {
    /// Todo lo que se dibuja al abrir: la persona, sus direcciones y medios, rubros, locales y pedidos.
    func panel() async throws -> Panel

    /// Platos que coinciden con lo que se escribió, en los locales abiertos que llegan a la dirección.
    func buscar(_ texto: String) async throws -> [Resultado]

    /// Si zum reparte en esa dirección (tira `sinCobertura` si no).
    func cobertura(_ d: Direccion) async throws
    func guardarDireccion(_ d: Direccion) async throws -> Direccion
    func borrarDireccion(id: String) async throws
    func elegirDireccion(id: String) async throws
    func avisarCobertura(_ si: Bool) async throws

    func favorito(localID: String, _ si: Bool) async throws

    /// Cobra y manda el pedido al local. Errores: sin saldo en zas, tarjeta rechazada, local cerrado, sin conexión.
    func pagar(_ c: Checkout) async throws -> Pedido
    func cargarZas(_ c: Centavos) async throws -> Centavos
    func conectarZas() async throws

    /// El pedido al día (estado y posición del repartidor).
    func pedido(id: String) async throws -> Pedido
    func mensajes(pedidoID: String) async throws -> [Mensaje]
    func enviar(_ texto: String, pedidoID: String) async throws -> Mensaje
    func calificar(pedidoID: String, comida: Int, reparto: Int, etiquetas: [String], propinaExtra: Centavos, comentario: String) async throws
    /// Abre un caso de ayuda y devuelve su número.
    func reclamar(pedidoID: String, motivo: String) async throws -> String

    func crearGrupo(localID: String, envioCompartido: Bool) async throws -> Grupo
    func grupo(id: String) async throws -> Grupo
    func recordar(participanteID: String, grupoID: String) async throws

    /// Manda la foto de la receta a la farmacia.
    func subirReceta(localID: String) async throws -> Receta
    func receta(id: String) async throws -> Receta

    func agregarTarjeta(numero: String, vence: String, codigo: String) async throws -> Tarjeta
    func guardarMedios(efectivo: Bool, principalID: String?) async throws
    func guardarAvisos(estado: Bool, promos: Bool) async throws
}

/// Un plato encontrado y el local que lo hace.
struct Resultado: Identifiable, Hashable, Sendable {
    var id: String { localID + "/" + producto.id }
    var localID: String
    var producto: Producto
}
