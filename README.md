# zum · iOS (cliente)

Maqueta navegable de alta fidelidad de zum, el delivery de Grupo Vimo en Mar del Plata, del lado de quien pide (SwiftUI, iOS 17+, sólo iPhone y vertical, crema primero y oscuro chocolate). No tiene backend: todo corre en memoria con los datos de las pantallas (`propuestas/delivery/pantallas`, c01…c27) y la marca (`propuestas/delivery/marca`). La historia es una sola: Ana, de Chauvín (Alberti 2450, 3.º B), pide en Horno Varese una muzza ($ 14.500) y una fugazzeta grande con fainá ($ 20.300); con envío $ 1.900 y propina $ 1.800 paga $ 38.500 con zas y le quedan $ 9.700. Matías se lo lleva. Va a TestFlight sólo al grupo interno «Equipo».

## Generar y compilar

```sh
brew install xcodegen          # una vez
xcodegen generate              # crea Zum.xcodeproj (no se versiona)
xcodebuild -project Zum.xcodeproj -scheme Zum -derivedDataPath build/dd \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build-for-testing
```

Los tests (humo de cada pantalla en claro y en oscuro, la cuenta de la historia, los errores y el avance del pedido) corren en GitHub dentro de `testflight.yml`, en Release. Para cuidar el Xcode 26.3 de GitHub, compilá con `OTHER_SWIFT_FLAGS='-Xfrontend -warn-long-expression-type-checking=1000'` y partí lo que pase de un segundo (las cadenas largas con `+` y `??` van con interpolación).

Capturas: `./capturar.sh` (o `./capturar.sh carrito en-camino.oscuro`). Lee `pantallas.txt` y deja todo en `capturas/`. En esta Mac, antes de usar el simulador: `until mkdir ~/Trabajo/vimo/.sim-lock 2>/dev/null; do sleep 10; done` y al final `rmdir ~/Trabajo/vimo/.sim-lock`. Sólo el simulador «Prueba Corredor».

Para abrir una pantalla directo: `-pantalla <nombre>` (ver `Arranque` en `App/ZumApp.swift` y `pantallas.txt`), `-cuentaNueva YES`, `-sinConexion YES` y `-oscuro YES`. Adentro de la app, Cuenta › Probar estados cambia a cuenta nueva, zas con poco saldo, tarjeta rechazada, sin conexión, sin cobertura y pedidos en cada etapa.

## Qué hay

- Entrada: bienvenida con Apple / Google simulados y entrar con el número (el SMS llega solo), dirección con mapa que se arrastra y buscador, sin cobertura (Sierra de los Padres) y recorrido de tres pasos.
- Inicio con rubros, pedido en curso, promos, pedir de nuevo, favoritos y cerca tuyo (y los primeros pasos con la cuenta nueva); categoría con filtros; búsqueda con platos / locales y filtros.
- Local con secciones fijas que siguen al scroll, plato con opciones y extras, súper con góndolas, farmacia con receta (foto simulada o digital) que revisa la farmacéutica.
- Carrito con «Hoy pagás», propina y zas / tarjeta / efectivo; cobro rechazado (sin saldo o tarjeta) con tres salidas; confirmado.
- Seguimiento en vivo sobre un mapa dibujado de Mar del Plata: en el horno, en camino (la moto recorre la ruta), en la puerta con el código; chat con el repartidor; entregado con calificación y propina extra.
- Pedir en grupo: link, cierre, envío entre todos y carrito compartido que se va pagando.
- Pedidos con repetir y detalle, cuenta, direcciones, medios de pago, agregar tarjeta, ayuda con caso y chat con una persona, avisos, tus datos (AAIP).

## Estructura

- `Zum/App`: entrada, raíz (bienvenida → dirección → app), pestañas Inicio · Buscar · Pedidos · Cuenta, rutas y flujos (`Navegacion.swift`), `Arranque`.
- `Zum/Tema`: colores de app.css (crema, papel, chocolate, tomate #E8341C / botones #D72F18 / texto #C42A14, mostaza decorativa; oscuro con la paleta «noche») y Nunito / Nunito Sans variables (UIAppFonts, peso por el eje wght).
- `Zum/Componentes`: íconos de trazo del diseño (los SVG de app.js), botones, chips, etiquetas, tarjeta de local, fila de plato, ticket y «Hoy pagás», mapa de Mar del Plata con ruta y moto animada, pines.
- `Zum/Nucleo`: modelos, el protocolo `Datos`, `DatosDeMuestra` (actor en memoria que simula red, errores y el avance del pedido), `Muestras` (el contenido) y `Estado` (`@Observable`), lo único que leen las pantallas.
- `Zum/Pantallas`: Entrada, Inicio, Buscar, Local, Pedido, Pedidos y Cuenta.

## Conectar datos reales

1. Escribí otra implementación de `Datos` (`Nucleo/Datos.swift`), por ejemplo `DatosApi` contra el backend de zum: panel, búsqueda, direcciones y cobertura, pagar (zas / tarjeta / efectivo), el pedido al día, chat, calificar, grupo, recetas y medios.
2. Pasala al crear el estado: en `ZumApp`, `Estado(datos: DatosApi())`. El avance del pedido hoy se pregunta cada segundo y medio (`Estado.seguir`); con push alcanza con actualizar el pedido.

Las pantallas no cambian. La plata va siempre en centavos (`Int`). Regla: nunca uses `async let`, porque cierra la app en Release; las llamadas van una detrás de otra.

## TestFlight

`.github/workflows/testflight.yml` (a mano: `gh workflow run testflight -R grupovimo/zum-ios`) compila, corre los tests en Release, firma con el perfil `ar.com.zum.app App Store` (equipo M6935MSNQB, certificado 6G78MCHSKK) y sube con número de build AAMMDDhhmm. Necesita los secretos `ASC_KEY_P8`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `DIST_P12`, `DIST_P12_CLAVE` y `PERFIL_APP`. Sólo grupo interno «Equipo»: nunca Socios ni externos.
