import Foundation

/// El contenido de las pantallas del diseño (c01…c27): Ana, de Chauvín, pide en Horno Varese.
/// La cuenta cierra: muzza $ 14.500 + fugazzeta grande con fainá $ 20.300 + envío $ 1.900 + propina $ 1.800
/// = $ 38.500, y con zas le quedan $ 9.700 de los $ 48.200.
extension DatosDeMuestra {
    static let ana = Usuario(nombre: "Ana", iniciales: "AN", barrio: "Chauvín", desde: "marzo", telefono: "223 592-6772")

    static let matias = Repartidor(nombre: "Matías", iniciales: "MA", foto: "persona-repartidor", estrellas: 4.9,
                                   vehiculo: "Moto roja · AB 123 CD")

    static func panelCompleto(hoy: Date = .now) -> Panel {
        Panel(usuario: ana, direcciones: direcciones, direccionID: "casa",
              medios: Medios(zasConectada: true, zasSaldo: 4_820_000, tarjetas: tarjetas, efectivo: true),
              categorias: categorias, locales: locales(), pedidos: historial(hoy: hoy))
    }

    /// Recién entra: dirección cargada, sin zas, sin pedidos ni favoritos.
    static func panelNuevo() -> Panel {
        var l = locales()
        for i in l.indices { l[i].favorito = false }
        return Panel(usuario: ana, direcciones: [direcciones[0]], direccionID: "casa",
                     medios: Medios(zasConectada: false, zasSaldo: 0, tarjetas: [], efectivo: true),
                     categorias: categorias, locales: l, pedidos: [])
    }

    // MARK: - Direcciones y medios

    static let direcciones: [Direccion] = [
        Direccion(id: "casa", nombre: "Casa", calle: "Alberti 2450", piso: "3.º B", barrio: "Chauvín",
                  indicaciones: "El timbre no anda, llamá", icono: "casa"),
        Direccion(id: "trabajo", nombre: "Trabajo", calle: "Av. Independencia 1840", piso: "piso 6", barrio: "La Perla",
                  indicaciones: "Dejalo en recepción", icono: "trabajo"),
        Direccion(id: "mama", nombre: "Lo de mamá", calle: "Garay 3412", piso: "", barrio: "Los Troncos",
                  indicaciones: "Casa con portón negro", icono: "pin"),
    ]

    /// Lo que sugiere el buscador de direcciones (la última queda fuera de la zona de reparto).
    static let sugerencias: [Direccion] = [
        Direccion(id: "", nombre: "", calle: "Alberti 2450", piso: "", barrio: "Chauvín", indicaciones: "", icono: "pin"),
        Direccion(id: "", nombre: "", calle: "Güemes 2876", piso: "", barrio: "Los Troncos", indicaciones: "", icono: "pin"),
        Direccion(id: "", nombre: "", calle: "Av. Colón 1530", piso: "", barrio: "La Perla", indicaciones: "", icono: "pin"),
        Direccion(id: "", nombre: "", calle: "Rivadavia 2402", piso: "", barrio: "Centro", indicaciones: "", icono: "pin"),
        Direccion(id: "", nombre: "", calle: "Av. del Valle 1200", piso: "", barrio: "Sierra de los Padres",
                  indicaciones: "", icono: "pin", cobertura: false),
    ]

    static let tarjetas: [Tarjeta] = [
        Tarjeta(id: "visa", marca: .visa, ultimos: "4821", vence: "08/29", principal: true),
        Tarjeta(id: "debito", marca: .debito, ultimos: "0193", vence: "02/28", principal: false),
    ]

    // MARK: - Rubros

    static let categorias: [Categoria] = [
        Categoria(id: "pizza", nombre: "Pizza", foto: "zum-cat-pizza", plural: "pizzerías"),
        Categoria(id: "burgers", nombre: "Burgers", foto: "zum-cat-hamburguesas", plural: "hamburgueserías"),
        Categoria(id: "helado", nombre: "Helado", foto: "zum-cat-helado", plural: "heladerías"),
        Categoria(id: "empanadas", nombre: "Empanadas", foto: "zum-cat-empanadas", plural: "casas de empanadas"),
        Categoria(id: "super", nombre: "Súper", foto: "zum-cat-super", plural: "almacenes"),
        Categoria(id: "farmacia", nombre: "Farmacia", foto: "zum-cat-farmacia", plural: "farmacias"),
        Categoria(id: "kiosco", nombre: "Kiosco", foto: "zum-cat-kiosco", plural: "kioscos"),
        Categoria(id: "cafe", nombre: "Café", foto: "zum-cat-cafe", plural: "cafés"),
    ]

    // MARK: - Locales

    static func locales() -> [Local] {
        [varese(), lobo(), bahia(), kaiten(), medialuna(), faro(), perla(), rosa(), molo(), fugazza(), troncos(), mitre(), kiosco()]
    }

    private static func pr(_ id: String, _ n: String, _ d: String, _ precio: Centavos, _ foto: String, etiqueta: String? = nil,
                           unidad: String? = nil, grupos: [GrupoOpciones] = [], sinStock: Bool = false, vuelve: String? = nil,
                           espejo: Bool = false, receta: Bool = false) -> Producto {
        Producto(id: id, nombre: n, descripcion: d, precio: precio, foto: foto, etiqueta: etiqueta, unidad: unidad, grupos: grupos,
                 sinStock: sinStock, vuelve: vuelve, espejo: espejo, conReceta: receta)
    }

    private static func tamano(_ grande: Centavos, _ chica: Centavos) -> GrupoOpciones {
        GrupoOpciones(id: "tamano", nombre: "Tamaño", tipo: .unica, opciones: [
            Opcion(id: "grande", nombre: "Grande", detalle: "8 porciones", precio: grande, enCarrito: "Grande"),
            Opcion(id: "chica", nombre: "Chica", detalle: "4 porciones", precio: chica, enCarrito: "Chica"),
        ])
    }

    private static let sumalePizza = GrupoOpciones(id: "sumale", nombre: "Sumale", tipo: .extras, opciones: [
        Opcion(id: "faina", nombre: "Dos porciones de fainá", precio: 240_000, enCarrito: "con fainá"),
        Opcion(id: "aceitunas", nombre: "Aceitunas extra", precio: 90_000, enCarrito: "aceitunas extra"),
    ])

    private static let bebidas = Seccion(id: "bebidas", nombre: "Bebidas", productos: [
        Producto(id: "gaseosa", nombre: "Gaseosa cola 1,5 L", descripcion: "Bien fría.", precio: 320_000, foto: "plato-gaseosa"),
    ])

    static func varese() -> Local {
        Local(id: "varese", nombre: "Horno Varese", corto: "Varese", logo: LogoLocal(iniciales: "HV", fondo: 0x2E5B3A, frente: 0xFFF3E3),
              categorias: ["pizza"], foto: "local-pizzeria", estrellas: 4.8, opiniones: 2310, rubro: "Pizza a la piedra",
              direccion: "Güemes 2876", metros: 650, minutos: 30, minutosHasta: 40, envio: 190_000, repartePropio: true,
              destacado: "Más pedido en Güemes", favorito: true, secciones: [
                Seccion(id: "pizzas", nombre: "Pizzas", productos: [
                    pr("muzza", "Muzza grande", "Muzzarella, salsa de tomate, aceitunas y orégano. 8 porciones.", 1_450_000, "plato-muzza",
                       etiqueta: "El más pedido", grupos: [tamano(1_450_000, 980_000), sumalePizza]),
                    pr("fugazzeta", "Fugazzeta rellena", "Doble muzza adentro y cebolla dorada arriba. 8 porciones.", 1_790_000,
                       "plato-fugazzeta", grupos: [tamano(1_790_000, 1_120_000), sumalePizza]),
                    pr("napo", "Napolitana", "Muzza, rodajas de tomate, ajo y albahaca fresca.", 1_620_000, "plato-napolitana",
                       grupos: [tamano(1_620_000, 1_040_000), sumalePizza]),
                ]),
                Seccion(id: "empanadas", nombre: "Empanadas", productos: [
                    pr("emp-carne", "Empanada de carne", "Cortada a cuchillo, al horno de barro.", 190_000, "plato-empanadas"),
                    pr("emp-jyq", "Empanada de jamón y queso", "La de siempre, bien rellena.", 180_000, "plato-empanadas", espejo: true),
                ]),
                Seccion(id: "faina", nombre: "Fainá", productos: [
                    pr("faina", "Fainá", "Dos porciones, finita y crocante.", 240_000, "plato-faina"),
                ]),
                bebidas,
                Seccion(id: "postres", nombre: "Postres", productos: [
                    pr("helado-cuarto", "Helado ¼ kg", "Dulce de leche y chocolate, de Helados Bahía.", 580_000, "plato-helado"),
                ]),
              ])
    }

    static func lobo() -> Local {
        Local(id: "lobo", nombre: "Lobo Burger", corto: "Lobo", logo: LogoLocal(iniciales: "LB", fondo: 0x111111, frente: 0xF2B705),
              categorias: ["burgers"], foto: "local-hamburguesas", estrellas: 4.8, opiniones: 1240, rubro: "Hamburguesas",
              direccion: "Olavarría 2510", metros: 900, minutos: 25, minutosHasta: 35, envio: 240_000, repartePropio: false,
              destacado: nil, favorito: true, secciones: [
                Seccion(id: "burgers", nombre: "Burgers", productos: [
                    pr("doble", "Doble cheddar", "Dos medallones de 120 g, cheddar, cebolla y pepinos.", 1_590_000, "plato-burger",
                       etiqueta: "El más pedido", grupos: [GrupoOpciones(id: "punto", nombre: "Punto de la carne", tipo: .unica, opciones: [
                        Opcion(id: "jugosa", nombre: "Jugosa", precio: 1_590_000, enCarrito: "jugosa"),
                        Opcion(id: "cocida", nombre: "Bien cocida", precio: 1_590_000, enCarrito: "bien cocida"),
                       ])]),
                    pr("clasica", "Clásica con papas", "Medallón, lechuga, tomate y salsa de la casa. Con papas.", 1_340_000, "plato-burger",
                       espejo: true),
                    pr("sandwich-mila", "Sándwich de milanesa completo", "Lechuga, tomate, huevo y jamón en pan francés.", 1_190_000,
                       "zum-cat-milanesas"),
                ]),
                Seccion(id: "papas", nombre: "Papas", productos: [
                    pr("papas-cheddar", "Papas con cheddar", "Con panceta y verdeo.", 540_000, "plato-papas"),
                ]),
                bebidas,
              ])
    }

    static func bahia() -> Local {
        Local(id: "bahia", nombre: "Helados Bahía", corto: "Bahía", logo: LogoLocal(iniciales: "hb", fondo: 0xF7C6D0, frente: 0x7A1F3D),
              categorias: ["helado"], foto: "local-heladeria", estrellas: 4.9, opiniones: 3120, rubro: "Heladería artesanal",
              direccion: "Alem 3602", metros: 500, minutos: 15, minutosHasta: 25, envio: 0, repartePropio: false,
              destacado: "Envío gratis", favorito: true, secciones: [
                Seccion(id: "helado", nombre: "Helado", productos: [
                    pr("kilo", "Helado 1 kg", "Hasta 4 gustos. Artesanal, hecho en el día.", 2_140_000, "plato-helado", etiqueta: "El más pedido",
                       grupos: [
                        GrupoOpciones(id: "tam", nombre: "Tamaño", tipo: .unica, opciones: [
                            Opcion(id: "1kg", nombre: "1 kg", detalle: "Hasta 4 gustos", precio: 2_140_000, enCarrito: "1 kg"),
                            Opcion(id: "medio", nombre: "½ kg", detalle: "Hasta 3 gustos", precio: 1_280_000, enCarrito: "½ kg"),
                        ]),
                        GrupoOpciones(id: "gustos", nombre: "Gustos", tipo: .extras, opciones: [
                            Opcion(id: "ddl", nombre: "Dulce de leche granizado", precio: 0, enCarrito: "ddl granizado"),
                            Opcion(id: "choco", nombre: "Chocolate amargo", precio: 0, enCarrito: "chocolate"),
                            Opcion(id: "frutilla", nombre: "Frutilla a la crema", precio: 0, enCarrito: "frutilla"),
                            Opcion(id: "limon", nombre: "Limón", precio: 0, enCarrito: "limón"),
                            Opcion(id: "sambayon", nombre: "Sambayón", precio: 0, enCarrito: "sambayón"),
                        ], maximo: 4),
                       ]),
                ]),
              ])
    }

    static func kaiten() -> Local {
        Local(id: "kaiten", nombre: "Kaiten Mar", corto: "Kaiten", logo: LogoLocal(iniciales: "KM", fondo: 0x1C2B3A, frente: 0xF3E6D0),
              categorias: ["sushi"], foto: "local-sushi", estrellas: 4.7, opiniones: 860, rubro: "Sushi", direccion: "Bv. Marítimo 2280",
              metros: 1400, minutos: 40, minutosHasta: 50, envio: 240_000, repartePropio: true, destacado: nil, favorito: true, secciones: [
                Seccion(id: "combinados", nombre: "Combinados", productos: [
                    pr("c30", "Combinado 30 piezas", "Salmón, langostinos y philadelphia. Para dos.", 2_890_000, "plato-sushi", etiqueta: "Para compartir"),
                    pr("c15", "Combinado 15 piezas", "Rolls de salmón y palta.", 1_640_000, "plato-sushi", espejo: true),
                ]),
                bebidas,
              ])
    }

    static func medialuna() -> Local {
        Local(id: "medialuna", nombre: "La Medialuna del Puerto", corto: "Medialuna",
              logo: LogoLocal(iniciales: "MP", fondo: 0xF2B705, frente: 0x3A1F12), categorias: ["cafe"], foto: "local-cafe",
              estrellas: 4.8, opiniones: 1980, rubro: "Panadería y café", direccion: "12 de Octubre 3150", metros: 2100, minutos: 30,
              minutosHasta: 40, envio: 150_000, repartePropio: false, destacado: nil, favorito: true, abierto: false,
              horario: "Abre mañana a las 7", secciones: [
                Seccion(id: "facturas", nombre: "Facturas", productos: [
                    pr("docena", "Docena de medialunas", "De manteca, recién horneadas.", 780_000, "plato-medialunas"),
                    pr("cafe", "Café con leche", "En vaso de 350 ml.", 320_000, "zum-cat-cafe"),
                ]),
              ])
    }

    static func faro() -> Local {
        Local(id: "faro", nombre: "Bodegón Don Faro", corto: "Don Faro", logo: LogoLocal(iniciales: "DF", fondo: 0x7B2414, frente: 0xFBE6CC),
              categorias: ["milanesas"], foto: "local-milanesas", estrellas: 4.7, opiniones: 1530, rubro: "Bodegón",
              direccion: "Rawson 2190", metros: 1100, minutos: 35, minutosHasta: 45, envio: 210_000, repartePropio: false,
              destacado: nil, favorito: false, secciones: [
                Seccion(id: "milanesas", nombre: "Milanesas", productos: [
                    pr("mila-napo", "Milanesa napolitana con fritas", "De ternera, jamón, salsa y muzza gratinada. Para dos.", 1_650_000,
                       "plato-milanesa", etiqueta: "El más pedido"),
                    pr("mila-pollo", "Milanesa de pollo a caballo", "Con dos huevos fritos y puré de papas.", 1_420_000, "plato-milanesa",
                       espejo: true),
                ]),
                Seccion(id: "guarniciones", nombre: "Guarniciones", productos: [
                    pr("fritas", "Papas fritas", "Porción grande.", 480_000, "plato-papas"),
                ]),
              ])
    }

    static func perla() -> Local {
        Local(id: "perla", nombre: "Empanadas La Perla", corto: "La Perla", logo: LogoLocal(iniciales: "LP", fondo: 0xE7D2B4, frente: 0x5A2E14),
              categorias: ["empanadas"], foto: "local-empanadas", estrellas: 4.6, opiniones: 990, rubro: "Empanadas",
              direccion: "Brown 2730", metros: 800, minutos: 25, minutosHasta: 35, envio: 0, repartePropio: true,
              destacado: "Envío gratis", favorito: true, secciones: [
                Seccion(id: "empanadas", nombre: "Empanadas", productos: [
                    pr("docena-emp", "Docena surtida", "Carne, pollo, jamón y queso, verdura y humita.", 1_850_000, "plato-empanadas",
                       etiqueta: "El más pedido"),
                    pr("media-emp", "Media docena", "Elegís tres gustos.", 980_000, "plato-empanadas", espejo: true),
                ]),
              ])
    }

    static func rosa() -> Local {
        Local(id: "rosa", nombre: "Pastas Doña Rosa", corto: "Doña Rosa", logo: LogoLocal(iniciales: "DR", fondo: 0xC8402A, frente: 0xFFF3E3),
              categorias: ["pastas"], foto: "local-pastas", estrellas: 4.8, opiniones: 720, rubro: "Pastas caseras",
              direccion: "Moreno 2840", metros: 1300, minutos: 35, minutosHasta: 45, envio: 190_000, repartePropio: false,
              destacado: nil, favorito: false, secciones: [
                Seccion(id: "pastas", nombre: "Pastas", productos: [
                    pr("sorrentinos", "Sorrentinos de jamón y queso", "Con salsa fileto o crema. Para dos.", 1_290_000, "local-pastas"),
                    pr("spaghetti", "Spaghetti a la bolognesa", "Pasta fresca de la casa.", 1_080_000, "prod-fideos"),
                ]),
              ])
    }

    static func molo() -> Local {
        Local(id: "molo", nombre: "Molo Pizza", corto: "Molo", logo: LogoLocal(iniciales: "MO", fondo: 0xE8341C, frente: 0xFFF3E3),
              categorias: ["pizza"], foto: "plato-napolitana", estrellas: 4.5, opiniones: 610, rubro: "Al molde",
              direccion: "Av. Colón 2950", metros: 1500, minutos: 35, minutosHasta: 45, envio: 160_000, repartePropio: false,
              destacado: nil, favorito: false, secciones: [
                Seccion(id: "pizzas", nombre: "Pizzas", productos: [
                    pr("molo-napo", "Napolitana", "Al molde, alta y esponjosa.", 1_580_000, "plato-napolitana", grupos: [tamano(1_580_000, 990_000)]),
                    pr("molo-muzza", "Muzza", "La clásica de molde.", 1_320_000, "plato-muzza", grupos: [tamano(1_320_000, 860_000)]),
                ]),
              ])
    }

    static func fugazza() -> Local {
        Local(id: "fugazza", nombre: "La Fugazza de Chauvín", corto: "Fugazza", logo: LogoLocal(iniciales: "F", fondo: 0xF2B705, frente: 0x3A1F12),
              categorias: ["pizza"], foto: "plato-fugazzeta", estrellas: 4.6, opiniones: 740, rubro: "Al molde",
              direccion: "San Lorenzo 2380", metros: 1200, minutos: 35, minutosHasta: 45, envio: 0, repartePropio: false,
              destacado: "Envío gratis", favorito: false, secciones: [
                Seccion(id: "pizzas", nombre: "Pizzas", productos: [
                    pr("fug-fug", "Fugazzeta", "Cebolla, muzza y orégano.", 1_690_000, "plato-fugazzeta", grupos: [tamano(1_690_000, 1_080_000)]),
                    pr("fug-faina", "Fainá", "Dos porciones.", 220_000, "plato-faina"),
                ]),
              ])
    }

    static func troncos() -> Local {
        Local(id: "troncos", nombre: "Almacén Los Troncos", corto: "Los Troncos", logo: LogoLocal(iniciales: "LT", fondo: 0x3F6B4E, frente: 0xFFF3E3),
              tipo: .almacen, categorias: ["super"], foto: "zum-foto-almacen", estrellas: 4.7, opiniones: 540, rubro: "Almacén",
              direccion: "Garay 3380", metros: 950, minutos: 20, minutosHasta: 30, envio: 150_000, repartePropio: true,
              destacado: nil, favorito: false, secciones: [
                Seccion(id: "almacen", nombre: "Almacén", productos: [
                    pr("yerba", "Yerba mate con palo", "", 385_000, "prod-yerba", unidad: "500 g"),
                    pr("pan", "Pan francés", "", 290_000, "prod-pan", unidad: "por kilo"),
                    pr("fideos", "Spaghetti", "", 145_000, "prod-fideos", unidad: "500 g"),
                    pr("galletitas", "Galletitas rellenas", "", 120_000, "prod-galletitas", unidad: "118 g", sinStock: true,
                       vuelve: "Vuelve el lunes"),
                ]),
                Seccion(id: "lacteos", nombre: "Lácteos", productos: [
                    pr("leche", "Leche entera", "", 159_000, "prod-leche", unidad: "1 litro"),
                ]),
                Seccion(id: "verdu", nombre: "Frutas y verduras", productos: [
                    pr("tomate", "Tomate redondo", "", 220_000, "prod-tomate", unidad: "por kilo"),
                    pr("banana", "Banana", "", 190_000, "prod-banana", unidad: "por kilo"),
                ]),
                Seccion(id: "bebidas-alm", nombre: "Bebidas", productos: [
                    pr("agua", "Agua mineral", "", 120_000, "prod-agua", unidad: "2 litros"),
                    pr("gaseosa-alm", "Gaseosa cola", "", 320_000, "plato-gaseosa", unidad: "1,5 litros"),
                ]),
                Seccion(id: "bebes", nombre: "Bebés", productos: [
                    pr("panales", "Pañales talle G", "", 1_490_000, "prod-panales", unidad: "x 30"),
                ]),
              ])
    }

    static func mitre() -> Local {
        Local(id: "mitre", nombre: "Farmacia Plaza Mitre", corto: "Plaza Mitre", logo: LogoLocal(iniciales: "+", fondo: 0x1E7A5A, frente: 0xFFFFFF, cruz: true),
              tipo: .farmacia, categorias: ["farmacia"], foto: "zum-cat-farmacia", estrellas: 4.9, opiniones: 410, rubro: "Farmacia",
              direccion: "Mitre 1820", metros: 1600, minutos: 25, minutosHasta: 35, envio: 150_000, repartePropio: true,
              destacado: nil, favorito: false, horario: "Abierta hasta las 24", secciones: [
                Seccion(id: "libre", nombre: "Venta libre", productos: [
                    pr("ibuprofeno", "Ibuprofeno 400 mg", "", 390_000, "prod-ibuprofeno", unidad: "10 comprimidos"),
                    pr("protector", "Protector FPS 50", "", 1_850_000, "prod-protector", unidad: "200 ml"),
                    pr("alcohol", "Alcohol al 70 %", "", 290_000, "prod-alcohol", unidad: "Aerosol de 250 ml"),
                    pr("panales-f", "Pañales talle G", "", 1_490_000, "prod-panales", unidad: "x 30"),
                ]),
              ])
    }

    static func kiosco() -> Local {
        Local(id: "kiosco", nombre: "Kiosco Constitución 24", corto: "Kiosco 24", logo: LogoLocal(iniciales: "24", fondo: 0x2F4FB5, frente: 0xFFFFFF),
              tipo: .almacen, categorias: ["kiosco"], foto: "zum-cat-kiosco", estrellas: 4.5, opiniones: 330, rubro: "Kiosco 24 horas",
              direccion: "Av. Constitución 5120", metros: 1800, minutos: 20, minutosHasta: 30, envio: 120_000, repartePropio: true,
              destacado: nil, favorito: false, horario: "Abierto las 24 horas", secciones: [
                Seccion(id: "golosinas", nombre: "Golosinas", productos: [
                    pr("galle-k", "Galletitas rellenas", "", 120_000, "prod-galletitas", unidad: "118 g"),
                ]),
                Seccion(id: "bebidas-k", nombre: "Bebidas", productos: [
                    pr("agua-k", "Agua mineral", "", 120_000, "prod-agua", unidad: "2 litros"),
                    pr("gaseosa-k", "Gaseosa cola", "", 320_000, "plato-gaseosa", unidad: "1,5 litros"),
                ]),
              ])
    }

    // MARK: - Pedidos

    /// Los dos platos de la historia.
    static let itemsVarese: [ItemCarrito] = [
        ItemCarrito(id: "i-muzza", productoID: "muzza", nombre: "Muzza grande", foto: "plato-muzza", detalle: nil, unitario: 1_450_000, cantidad: 1),
        ItemCarrito(id: "i-fug", productoID: "fugazzeta", nombre: "Fugazzeta rellena", foto: "plato-fugazzeta", detalle: "Grande, con fainá",
                    unitario: 2_030_000, cantidad: 1),
    ]

    private static func viejo(_ id: String, _ local: String, _ dias: Int, _ items: [ItemCarrito], envio: Centavos, propina: Centavos,
                              resumen: String? = nil, grupo: Bool = false, hoy: Date) -> Pedido {
        let f = Fecha.hace(dias: dias, 21, 10, hoy: hoy)
        return Pedido(id: id, numero: String(4000 + dias * 13), localID: local, items: items, envio: envio, propina: propina, medio: .zas,
                      fecha: f, llegaDesde: f.addingTimeInterval(1800), llegaHasta: f.addingTimeInterval(2400), estado: .entregado,
                      repartidor: matias, direccion: "Alberti 2450, 3.º B", enGrupo: grupo, calificado: true, recorrido: 1, resumenFijo: resumen)
    }

    private static func item(_ n: String, _ foto: String, _ c: Centavos, _ id: String = UUID().uuidString, cant: Int = 1) -> ItemCarrito {
        ItemCarrito(id: id, productoID: id, nombre: n, foto: foto, unitario: c, cantidad: cant)
    }

    static func historial(hoy: Date = .now) -> [Pedido] {
        [
            viejo("h-varese", "varese", 6, itemsVarese, envio: 190_000, propina: 180_000, resumen: "Muzza grande, fugazzeta", hoy: hoy),
            viejo("h-bahia", "bahia", 10, [item("Helado 1 kg", "plato-helado", 2_140_000, "kilo")], envio: 0, propina: 0,
                  resumen: "1 kg, 4 gustos", hoy: hoy),
            viejo("h-mitre", "mitre", 14, [item("Ibuprofeno 400 mg", "prod-ibuprofeno", 390_000, "ibuprofeno"),
                                            item("Protector FPS 50", "prod-protector", 1_850_000, "protector")],
                  envio: 150_000, propina: 40_000, resumen: "Ibuprofeno, protector", hoy: hoy),
            viejo("h-kaiten", "kaiten", 18, [item("Combinado 15 piezas", "plato-sushi", 1_640_000, "c15")], envio: 60_000,
                  propina: 280_000, resumen: "En grupo, tu parte", grupo: true, hoy: hoy),
            viejo("h-troncos", "troncos", 27, [item("Yerba mate con palo", "prod-yerba", 385_000, "yerba", cant: 2),
                                                item("Leche entera", "prod-leche", 159_000, "leche", cant: 4),
                                                item("Pan francés", "prod-pan", 290_000, "pan"),
                                                item("Spaghetti", "prod-fideos", 145_000, "fideos", cant: 4),
                                                item("Tomate redondo", "prod-tomate", 220_000, "tomate", cant: 3),
                                                item("Pañales talle G", "prod-panales", 1_490_000, "panales")],
                  envio: 150_000, propina: 200_000, resumen: "14 productos", hoy: hoy),
        ]
    }

    /// Un pedido detenido en una etapa (capturas y pruebas: `-pantalla en-camino`).
    static func pedidoEnCurso(_ e: EstadoPedido, hoy: Date = .now) -> Pedido {
        let f = hoy.addingTimeInterval(-14 * 60)
        return Pedido(id: "p-vivo", numero: "4821", localID: "varese", items: itemsVarese, envio: 190_000, propina: 180_000, medio: .zas,
                      fecha: f, llegaDesde: f.addingTimeInterval(31 * 60), llegaHasta: f.addingTimeInterval(41 * 60), estado: e,
                      repartidor: matias, direccion: "Alberti 2450, 3.º B",
                      recorrido: e == .enCamino ? 0.12 : e >= .llego ? 1 : 0)
    }

    // MARK: - Grupo y chat

    static let participantes: [Participante] = [
        Participante(id: "vos", nombre: "Vos", iniciales: "VO", tono: 0, detalle: "Doble cheddar, papas con cheddar", monto: 2_130_000, estado: .pago),
        Participante(id: "tomi", nombre: "Tomi", iniciales: "TO", tono: 1, detalle: "Clásica con papas", monto: 1_340_000, estado: .pago),
        Participante(id: "sofi", nombre: "Sofi", iniciales: "SO", tono: 2, detalle: "Está eligiendo…", monto: 1_280_000, estado: .eligiendo),
        Participante(id: "juli", nombre: "Juli", iniciales: "JU", tono: 3, detalle: "Todavía no abrió el link", monto: nil, estado: .sinAbrir),
    ]

    static func chatInicial(retiro: Date) -> [Mensaje] {
        [
            Mensaje(id: "s1", deMi: false, texto: "Matías reparte para Horno Varese", hora: retiro.addingTimeInterval(-150), sistema: true, icono: "moto"),
            Mensaje(id: "m1", deMi: false, texto: "Buenas, soy Matías. Ya tengo tu pizza, salgo en un toque.", hora: retiro.addingTimeInterval(-120)),
            Mensaje(id: "s2", deMi: false, texto: "Matías retiró tu pedido · " + Fecha.hora(retiro), hora: retiro, sistema: true, icono: "bolsa"),
            Mensaje(id: "m2", deMi: false, texto: "¡Hola! Ya salí de Güemes. ¿El edificio es el de las rejas verdes?", hora: retiro.addingTimeInterval(120)),
        ]
    }
}
