# Diseño visual de EcoRuta

Guía del diseño del frontend: paleta, componentes, tema, navegación y reglas de rendimiento.

## Estilo

Moderno y suave: verdes pastel, fondos con degradado, tarjetas redondeadas con sombra suave.
No se usa estilo cristal, bordes brillantes, reflejos ni desenfoque. Las tarjetas y banners son de color sólido
(sin degradados) y apenas translúcidos (opacidad 0.9, `AppTheme.opacidadTarjeta`), así se ve levemente el fondo. Todo el texto cumple contraste mínimo 4.5:1
(lo verifica `test/core/theme_test.dart`).

## Paleta

Toda la paleta vive en `lib/core/theme/` (`app_theme.dart` y `eco_colors.dart`). Las pantallas solo leen
`Theme.of(context).colorScheme` o `context.eco`; no definen colores propios.

| Rol | Claro | Oscuro |
|---|---|---|
| Fondo (degradado arriba → abajo) | `#EDF8EF` → `#D4EBD9` | `#081510` → `#1F4A34` |
| Tarjetas (`surfaceContainerLow`, opacidad 0.9) | `#F6FBF6` | `#142B20` |
| Texto (`onSurface`) | `#15301F` | `#E3F2E7` |
| Texto secundario (`onSurfaceVariant`) | `#40584A` | `#B4CBBB` |
| Primario / texto sobre primario | `#266B45` / `#FFFFFF` | `#8FD3A8` / `#0B2A19` |
| Contenedor primario | `#C9EBD4` | `#245C3E` |
| Secundario | `#3B7A5E` | `#A3D4B6` |
| Terciario (lima suave) | `#55781F` | `#C5DE8C` |
| Banner (sólido, opacidad 0.9) | `#C9E8D2` | `#265B40` |
| Éxito (recolectado) | `#266B45` sobre `#C9EBD4` | `#8FD3A8` sobre `#245C3E` |
| Pendiente | `#8A5A00` sobre `#FBEBC2` | `#F0D27A` sobre `#5A4412` |
| Error | `#B3261E` | `#F2B8B5` |
| Logo (dos tonos, iguales en ambos modos) | `#96C232` claro y `#7FAC30` oscuro | igual |
| Paisaje (lejano / medio / cercano / camino) | `#E3F2E8` / `#DAEDE0` / `#CFE8D6` / `#E6F4EA` | `#1B3F2D` / `#21503A` / `#285C43` / `#336B50` |

El contraste de los textos sobre tarjetas se mide contra el extremo más desfavorable del degradado, con la opacidad aplicada.

## Componentes reutilizables (`lib/core/widgets`)

- `GradientBackground`: degradado de fondo más la ilustración del paisaje (ver abajo); se coloca una vez en `MaterialApp.builder`. Los `Scaffold` son transparentes.
- `ResponsiveShellScaffold`: cabecera con logo + navegación (ver abajo). Lo usan los portales de administrador y chofer.
- `EcoCard`: tarjeta redondeada con sombra suave (la forma y la sombra vienen del `CardTheme`).
- `EcoHeroBanner`: banner de cabecera de color sólido.
- `EcoInfoChip`: etiqueta con ícono y texto.
- `EcoStatusBadge`: insignia de estado (éxito o pendiente); además del color lleva texto.
- `EcoFadeSwitcher`: fundido corto al cambiar de sección; se desactiva con "reducir movimiento".
- `EcoLogo`: símbolo de reciclaje de tres flechas dibujado con `CustomPainter` (vectorial).
- `ErrorRetry`: mensaje de error con botón de reintento.

## Cambio de tema

1. `AppTheme.lightTheme` y `AppTheme.darkTheme` se construyen una sola vez (`static final`) con su `ColorScheme`
   y la extensión `EcoColors`.
2. `themeModeProvider` (`theme_mode_notifier.dart`) guarda el modo (`light`, `dark` o `system`) en
   SharedPreferences con la clave `theme_mode`. Lo lee de forma síncrona: `main()` carga las preferencias antes de
   `runApp`, así el tema correcto se aplica desde el primer cuadro. Sin valor guardado se sigue al sistema.
3. `EcoRutaApp` hace `ref.watch(themeModeProvider)` y lo pasa a `MaterialApp.themeMode`.
4. El selector (Claro / Oscuro / Sistema) está en Configuración (ícono de engranaje de la cabecera).
   El cambio es inmediato (`themeAnimationDuration: Duration.zero`).

## Fondo decorativo

`AraucaniaPainter` (en `gradient_background.dart`) dibuja, detrás de todo, una ilustración vectorial estática con capas:
cordillera y volcán, cerros intermedios y cercanos, cinco araucarias y un camino curvo que representa las rutas. Usa
tonos de verde apenas más claros que el fondo (colores `paisaje*` de `EcoColors`, distintos en claro y oscuro).
Se pinta sobre un lienzo de 1000 x 600 anclado abajo al centro y escalado para cubrir el ancho y al menos el 60 % del
alto: en celular se ve la parte central y en web todo el paisaje. Va dentro de un `RepaintBoundary`, sin animaciones
ni imágenes.

## Navegación

`ResponsiveShellScaffold` elige el patrón con `LayoutBuilder`:

- Ancho >= 850 px (web/escritorio): menú lateral `NavigationRail` en un panel redondeado (extendido desde 1080 px).
- Menos de 850 px (celular): barra inferior `NavigationBar`. No hay menú lateral ni botón de menú.

Secciones del administrador: Mapa, Rutas, KPI, Camiones, Choferes. Secciones del chofer: Mi ruta, Recolección.
Configuración y Cerrar sesión están como íconos en la cabecera.

## Reglas de rendimiento (gama baja)

- Solo `LinearGradient` y `RadialGradient`. Prohibido `BackdropFilter` e `ImageFilter.blur`.
- Sin fuentes descargadas en tiempo de ejecución (nada de `google_fonts`); se usa la fuente del sistema.
- Widgets `const` siempre que se pueda; listas con `.builder`/`ListView.separated`.
- Animaciones cortas (220 ms) y solo fundidos; se anulan si el sistema pide reducir movimiento
  (`MediaQuery.disableAnimationsOf`).
- Ripple clásico (`InkRipple`) en lugar del efecto con shaders.
- Un solo degradado de fondo para toda la app; sombras suaves y pocas.
- El logo es vectorial (sin imágenes que decodificar) y está dentro de un `RepaintBoundary`.

## Logo e íconos

El símbolo de reciclaje de tres flechas en dos tonos de verde (`#96C232` y `#7FAC30`, tomados de la referencia
`logo2.png`) está en `assets/images/logo_reciclaje.svg`, solo las flechas y con fondo transparente. `EcoLogo` lo
dibuja con `CustomPainter` (sin cargar imágenes). `tool/generar_iconos.py` genera el SVG y los íconos de Android, iOS y
web (incluido el favicon) con la misma geometría; imprime también los puntos que usa `EcoLogo`. Requiere
`rsvg-convert` (librsvg): `python3 tool/generar_iconos.py`.
