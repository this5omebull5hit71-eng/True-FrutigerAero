# True-Frutiger-Glass

Rice de escritorio con estética **Frutiger Aero + liquid glass** para Arch Linux con Hyprland.
Responde en español.

## Hardware (importante para el rendimiento)
- Intel Core i5 vPro de 8.ª generación, gráficos integrados (sin GPU dedicada)
- 16 GB de RAM
- Prioriza efectos baratos: evita animaciones infinitas, blur en exceso y redibujados continuos.

## Estructura del repo
- `hypr/` → config de Hyprland **en Lua** (API `hl.*`, no el formato `.conf` clásico).
  - `hyprland.lua` hace `require` de: Monitors, ENVs, Startup, Theme, Animations, Keybinds, WindowRules.
  - `scripts/gamemode.sh` → modo gaming (Super+G, se alterna): activa Feral GameMode (`gamemoded -r`), apaga blur/animaciones, cierra `waywallen-layer-shell` (el renderer se apaga solo), pausa la barra por IPC (`quickshell ipc call bar gamemode true|false`: cava, flotación y avisos). No pausa hypridle: suspender jugando dejaría la sesión sin bloquear. Estado en `$XDG_RUNTIME_DIR/hypr_gamemode.state`.
  - Ojo al matar procesos: usar `pgrep/pkill -x <nombre corto>` (máx. 15 letras, p. ej. `waywallen-layer`), nunca `-f`, que coincide con el propio comando.
- `quickshell/shell.qml` → la barra superior (Quickshell, QML). Es la barra activa.
- `waybar/` → barra antigua; **no se inicia** en Startup.lua.
- `rofi/` → lanzador antiguo, **sin atajo** (lo sustituye la burbuja de Quickshell; queda de reserva). `dunst/` → notificaciones antiguas, **sin uso** (ahora las hace Quickshell).
- `wlogout/` → menú de apagado antiguo, **sin uso** (lo sustituye la pradera, `quickshell/Meadow.qml`; queda de reserva).
- `hypr/hyprlock.conf` → bloqueo antiguo, de reserva (formato `.conf`, no Lua): solo se usa si Quickshell no está corriendo (el bloqueo es `quickshell/Lock.qml`). Para probarla sin contraseña: `hyprlock` y luego `pkill -USR1 -x hyprlock`; cada prueba así cuenta como intento fallido en `faillock` (3 bloquean la cuenta 10 min).
- `wallpapers/` → escenas de Wallpaper Engine extraídas (shaders waterripple/cursorripple), se muestran con waywallen.
  - waywallen arranca con `--no-ui` (Startup.lua): pone el fondo sin abrir su ventana. El usuario no quiere que la app se abra sola; para elegir otro fondo, abrirla a mano.
  - Es un flatpak: su config real es `~/.var/app/org.waywallen.waywallen/config/waywallen/config.toml` (no la de `~/.config/waywallen`), fuera del repo. Escenas: `[plugin.wescene-renderer]`, `fps = "24"` (antes 30). Se aplica con `flatpak kill org.waywallen.waywallen` y volver a lanzarlo. Dibujarlo a la medida de la pantalla (768p en vez de 1080p) no ahorró nada medible.
- `sddm/true-frutiger/` → pantalla de inicio propia (sección "Pantalla de inicio"). `sddm/qylock/` → pack de temas de login de terceros (muy pesado: vídeos .mp4).
- `grub/` → tema del menú de arranque (sección "GRUB").
- `zsh/`, `starship/`, `kitty/` → la terminal (sección "Terminal").

## Enlaces simbólicos
- `~/.config/hypr` → `~/True-Frutiger-Glass/hypr` (editar en el repo = editar la config real).

## Cómo probar cambios
- Hyprland: `hyprctl reload` y luego `hyprctl configerrors` (debe salir vacío).
  - Ojo: algunas claves del formato `.conf` no existen en la API Lua (p. ej. `misc.vfr` da error). Verifica siempre con `configerrors`.
- Quickshell: `pkill quickshell; quickshell` (o Super+R) y revisa los errores QML en la salida.
  - Recarga sola al guardar, pero deja de vigilar un archivo si git lo reemplaza (`git checkout`, `stash`): entonces hay que reiniciarla. A veces dice que recargó y sigue con el archivo viejo: para medir, reiniciar siempre. Comprobar que el registro dice "Reloading" antes de fiarse de una prueba.
- Capturas para revisar el look: `grim ~/captura.png` (o `grim -g "$(slurp)"`).

## Estado de la barra (quickshell/shell.qml)
- Estilo "dark aero · solo cian" (variante C elegida por el usuario): `GlassCapsule` = fondo oscuro ~30 % opaco + brillo cian abajo + borde neón + línea de reflejo fina arriba. Halos con el componente `Halo` (anillos de 1 px cada vez más transparentes; sin MultiEffect para no gastar GPU). Workspace activo y reloj con halo; puntitos tipo LED.
- Colores QML: `#AARRGGBB` (alfa delante; en CSS va detrás).
- El blur lo pone Hyprland con `hl.layer_rule` (namespace `quickshell`, `ignore_alpha = 0.1`): el fondo de las cápsulas debe tener opacidad > 0.1 o no se desenfoca. `blur.size = 1` en Theme.lua da el blur sutil que quiere el usuario (es global: subirlo afecta a todas las ventanas).
- En `hl.layer_rule` usar `ignore_alpha = 0.1`, nunca `true` (deja la capa sin blur). Namespaces: avisos = `quickshell-notif`, menú de apagado = `quickshell-pradera` (opaca, sin blur). Se ven con `hyprctl layers`.
- `mediaCapsule` (centro) va fuera del `RowLayout`, con `anchors.centerIn: parent`, para quedar centrada en la pantalla aunque los lados midan distinto.
- Las cápsulas no recortan (`clip`) para no cortar su halo; la central recorta solo su contenido.
- Iconos: JetBrainsMono Nerd Font vía `root.icon(0xF....)`, salvo los de la derecha.
- Iconos de la derecha (volumen, brillo, red, Bluetooth, campana, apagado): `OrbIcon.qml`, burbuja de cristal con dibujo propio (estilo A, elegido por el usuario; brillo pequeño, como lo pidió). Con el ratón encima tiembla la burbuja y el dibujo hace su gesto (ondas, sol que gira, rayas del WiFi por turnos, campana, círculo que se dibuja). Los relojes solo corren con el ratón encima: en reposo no gasta; encima, ~18 puntos. Muestra silencio, señal, cable y no molestar con `level` y `off`. Opción 3 del usuario: burbujas de 30 px con un aro de nivel (`ring`, volumen, brillo y señal; va hasta el valor con un muelle) y el dato exacto (`tip`) en una pastillita bajo la barra solo con el ratón encima (`PopupWindow` en un `LazyLoader`, deja pasar los clics). Ya no hay texto fijo en la barra.
- Workspaces: reales; 1-5 siempre y 6-9 solo si existen; puntito aqua si tienen ventanas (`toplevels`). El número activo flota sin parar (lo quiere así el usuario), a pasos de medio píxel con un `Timer` (~4 cambios por segundo): con una animación a 60 fps la barra gastaba ~17 % de CPU en reposo (redibujo + blur en cada fotograma); así, ~1-2 %. No volver a `NumberAnimation` infinitas en la barra. Se apaga en modo gaming (`ambientMotion`).
- Icono de IA personal (`aiCapsule`, a la izquierda de los workspaces; **Darwin**, `quickshell/assets/darwin.svg`: la cara de Gaster de la pantalla de inicio con los rasgos exagerados para leerse a 32 px; dibujo pedido por el usuario): solo visual por ahora. El usuario quiere convertirlo en su IA personal más adelante; los pasos están en un TODO en el QML.
- Visualizador (`Visualizer.qml` + `shaders/cava.frag`, pedido por el usuario: más grande, centrado y ligero): 28 barras en espejo, graves en el centro. Un solo shader las pinta y suaviza entre dato y dato. Ajustes: `side` (barras por lado, máx. 16), `barW`, `gap`, `rate`.
  - Lo caro no es pintar, sino los datos por segundo (`rate`): con 20 la música suma ~3 puntos de CPU (barra + cava); con 30, ~5. Con el título abierto se acerca a la hora si hay 7 workspaces o más: no ensanchar sin acortar `trackLabel` (172 px).
  - Tras tocar el `.frag`, compilar: `/usr/lib/qt6/bin/qsb --qt6 -o cava.frag.qsb cava.frag` (paquete `qt6-shadertools`; el `.qsb` va en el repo).
  - cava va con `exec setpriv --pdeathsig TERM ...` para que no queden huérfanos al reiniciar Quickshell.
  - Si cava se cierra, la barra lo relanza (`retry`: 1 s, 2, 4... hasta 30; no en modo gaming). Hace falta al encender: Quickshell puede salir antes que PipeWire y cava se rinde, y la barra se quedaba sin visualizador.
  - Probar sin que suene: `pactl load-module module-null-sink sink_name=prueba`, `source=prueba` en lugar de `auto` y `paplay --device=prueba`.
- **Cava en el escritorio** (`DesktopCava.qml`, pedido por el usuario, como en el bloqueo): barras grandes sobre el fondo y detrás de las ventanas (capa Bottom, `quickshell-cava`). Usa los datos de `Visualizer.qml` y el shader del bloqueo (`lockcava.frag`) con `neon: 1` (cuerpo oscuro y borde cian: el cristal claro se perdía sobre el agua). Solo vive con un reproductor MPRIS sonando y el workspace sin ventanas o con solo flotantes (`deskCava`); no en modo gaming ni bloqueado. Suma ~6 puntos de CPU. Ajustes: `part` (0.28: con 0.46 le ocupaban mucha pantalla), `strength`.
- Reloj: real (`SystemClock`, precisión de minutos). La hora va en su propia cápsula (`clockPill`), aparte, a la izquierda, al lado de los workspaces y sin juntarse con ellos (pedido por el usuario). La hojita se queda a la derecha; su calendario cae igual desde la hora. Imita a `GlassCapsule` pero no lo es: su borde se parte para la cascada (`pillUp: 0` en AquariumPanel).
- Bluetooth (`btMouse`, Quickshell.Bluetooth): burbuja entre el WiFi y la campana. Clic izq. = blueman con gota (si está apagado, lo enciende), clic der. = encender o apagar. Con un aparato conectado: dos puntos, aro con su batería si la dice, y su nombre debajo. En este portátil, bloqueado por rfkill el adaptador desaparece: `btProc` quita el bloqueo y espera a que vuelva.
  - blueman tarda ~1,2 s en salir: la gota lo lanza antes (`lead` 1.1, cuarto dato de `toggleApp`). Al cerrarlo se lleva sus procesos, salvo que se mate a la fuerza.
  - Al probar, dejarlo como estaba (`rfkill list bluetooth`).
- Fecha: hojita de calendario (`CalendarLeaf.qml`, opción 2 del usuario), al final de la cápsula derecha: mes y día, tiembla con el ratón y saca la fecha entera debajo (salvo con el calendario abierto); al cambiar de día pasa la hoja. Clic = calendario.
- Volumen: real (Quickshell.Services.Pipewire, `root.volText`, que sale en la pastillita del icono).
- Brillo: real (`root.briPct`). Se lee con `FileView` vigilando `/sys/class/backlight/intel_backlight/brightness` (sin sondeo) y se cambia con scroll sobre el icono → `brightnessctl` (un proceso a la vez). 120 de delta = 5 %; mínimo `briMin` = 5 %.
- WiFi: real (Quickshell.Networking, `root.netText`; muestra "ETH" si hay cable).
- Canción: real (Quickshell.Services.Mpris, `root.trackText`; el reproductor que suena; si ninguno suena, el último que sonó).
- Botón de encendido (`powerCapsule`, extremo derecho): abre la pradera (`Meadow.qml`) con `root.openPowerMenu()`. Antes, "gota grande" (pedida por el usuario): cae sobre el botón, lo aplasta, salen anillos y la onda recorre la barra hacia la izquierda (todas las `GlassCapsule` leen `slamX/slamY`, un reloj `slamMs`, como la onda de los workspaces); la pradera sale a los `slamOpen` ms. Ajustes: `slamSpeed`, `slamPush`. En modo gaming se abre sin onda.

## Servicios de arranque (hypr/Startup.lua)
- Agente de permisos: `polkit-kde-authentication-agent-1`, lanzado sin `QT_STYLE_OVERRIDE` (con `kvantum` las apps QtQuick fallan: "module kvantum is not installed"). Probar: `pkexec true`.
- `hypridle` (hypr/hypridle.conf): solo bloquea al suspender o con `loginctl lock-session`; no hay tiempo de inactividad.
- Portapapeles: `wl-paste --watch cliphist store` + `quickshell/ClipMenu.qml` (Super+Shift+V). `hypr/scripts/clipboard.sh` es la versión antigua con rofi. Requiere el paquete `cliphist`. Historial sin cifrar en `~/.cache/cliphist`.

## Burbuja: buscador de apps y portapapeles (quickshell/BubbleMenu.qml)
- Pedido por el usuario: sube desde el borde de abajo como una burbuja a punto de despegarse, pero queda pegada por un cuello. No cambiarla por un deslizamiento ni un popin.
- La forma está en `BubbleShape.qml`, compartida por las dos; un cambio ahí afecta a ambas (salvo lo de `glass`). Toda sale de `rise` (lo que ha subido): hasta `bodyH` es una cúpula; lo que sobra estira el cuello. Ajustes: `restGap` (largo del cuello), `neckHalf` (grosor), `belly` (panza) y `spring/damping` (rebote).
- `AppMenu.qml` (Super+D, `quickshell:apps`): ordena por uso (`Quickshell.statePath("apps.json")`, copiado de rofi la primera vez). `ClipMenu.qml` (Super+Shift+V, `quickshell:clipboard`): cliphist; el texto va siempre como argumento, nunca dentro del comando.
- **Racimo de burbujas** (`AppCluster.qml`, elegido por el usuario entre cuatro maquetas): sustituye a la lista solo en el buscador de apps (`customView` en BubbleMenu; la vista da `count`, `move`, `next`, `turn` y `choose`). El portapapeles sigue con lista.
  - Cada app, una burbuja; más grande cuanto más se usa (`sizes`), la primera en el centro. `pack()` las coloca solas, pegadas y lo más cerca del centro. 15 por página (`perPage`); de la segunda en adelante, todas iguales (`flatSize`).
  - Al escribir, las que no coinciden revientan (`BubblePop` con `circle`) y las demás se juntan. Al pasar de página solo se encogen (`turning`).
  - Teclas: flechas (la más cercana hacia ese lado; en el borde pasa de página), Tab una a una, Re/Av Pág, rueda o touchpad, Enter o clic abre.
  - Abierto suma ~18 puntos de CPU (flotan a 30 pasos por segundo; a 60, ~32); cerrado, nada. En modo gaming, quietas y sin estallido.
  - `WheelHandler` ignora el touchpad si no se pone `acceptedDevices`.
  - Contenedor de cristal (pedido por el usuario: la línea neón con fondo liso le parecía "cutre" al lado de las burbujas): `glass: true` en BubbleShape → `shaders/bubbleglass.frag` pinta borde grueso irisado, reflejos y agua con rayos, cáusticas y burbujitas. La silueta le llega en 24 puntos (`dots`), sacados de los mismos que usa el trazo (`half`). Más redondo (`corner` 96, `belly` 100) y con la caja de búsqueda más corta para que quepa. No suma gasto apreciable. El portapapeles sigue con la línea neón.
- En reposo no gasta nada extra. No usar `count` como `id` dentro de una lista: tapa el `count` del ListView.
- Para probar el portapapeles, poner `cliphist` y `wl-copy` falsos en el PATH y no capturar el real.

## Rofi (rofi/config.rasi) — de reserva
- Mismo estilo cian que la barra.
- `@theme "/dev/null"` es imprescindible: sin él rofi mezcla su tema de fábrica (filas crema, texto oscuro).
- Movimiento: lo pone Hyprland (`layersIn` con el muelle `gota` + `animation = "popin 1%"` en la regla `blur-rofi`), no rofi. El modo gaming lo apaga.
- `reflejo` (línea fina de arriba) es una caja vacía de 1 px con degradado; el resto va en `contenido`.
- Para probar el portapapeles sin mostrar lo copiado de verdad, poner un `cliphist` falso delante en el PATH.

## Apps Qt: Dolphin y ventana de permisos (kvantum/, qt/)
- Tema propio `kvantum/TrueFrutiger` (derivado de KvAdaptaDark, GPL-3.0): `.kvconfig` = colores y transparencia (`reduce_window_opacity`: más alto = más transparente), `.svg` = formas. La selección, los menús y los botones son piezas propias al final del SVG (esquinas de 6 px = `frame.*` en el kvconfig).
- `qt/`: `TrueFrutiger.colors` (colores KDE; las carpetas de Breeze se tiñen con el acento de `kdeglobals`), `qt6ct.conf` (iconos breeze-dark, fuente) y `TrueFrutiger-qt6ct.conf` (paleta para apps sin Kvantum, p. ej. el agente de permisos).
- Enlaces: `~/.config/Kvantum` → `kvantum/`; `~/.config/kdeglobals`, `~/.config/qt6ct/qt6ct.conf` y `~/.local/share/color-schemes/TrueFrutiger.colors` → `qt/`. En `~/.config/dolphinrc`: `[UiSettings] ColorScheme=TrueFrutiger` (no está en el repo).
- **Dolphin = oficina Frutiger Aero de noche** (pedido por el usuario con una foto de referencia: nubes de luz azul y lima en el techo, muebles brillantes, escultura de cristal; "no tan acuático, que sea una oficina"). Solo Dolphin usa `TrueFrutigerOficina` (`kvantum/kvantum.kvconfig`, `[Applications]`); las demás apps siguen con `TrueFrutiger`.
  - El fondo es una escena 3D propia con luz calculada: `kvantum/oficina/oficina.cpp` (las órdenes están en su cabecera; ~15-20 min a tamaño final, probar a 683x384 con 90 muestras, ~1,5 min) → `oficina.jpg`. `python3 kvantum/oficina/crear.py` la oscurece, la mete en el tema y hace los botones, la selección y los menús. Ajustes: `LUZ` (cuánto se ve), `PANEL`, `TRANSPARENCIA`. Los `.svg/.kvconfig` de `TrueFrutigerOficina` se generan: no editarlos a mano; un cambio en `TrueFrutiger` pide volver a lanzar `crear.py`.
  - `min_width/min_height` de `[Window]` = tamaño de la imagen: en ventanas más pequeñas se recorta en vez de aplastarse (en una pantalla mayor de 1366x768 se estiraría). Kvantum no anima. Los diálogos van lisos (`[Dialog]`). Gasto medido contra el tema anterior: quieto, nada; moviendo el ratón por los archivos, ~2 puntos más.
  - Las franjas de la vista de lista salen de `[Colors:View] BackgroundAlternate` en `TrueFrutiger.colors` (cuarto número = opacidad), no de Kvantum.
- **Iconos propios** (`icons/crear.py` → tema `TrueFrutiger`): carpetas de archivo de cristal con neón, hojas con banda de color por tipo, cajas, portarretratos, discos, papelera. Lo que falta sale de breeze-dark. Enlace: `~/.local/share/icons/TrueFrutiger` → `icons/TrueFrutiger`. El tema se elige en dos sitios: `qt/kdeglobals` (`[Icons]`, el que usa Dolphin) y `qt/qt6ct.conf`. En pequeño (panel lateral) se usan los trazos de Breeze.
- Probar Dolphin sin tocar lo del usuario: `XDG_STATE_HOME` aparte y una carpeta de prueba. Ojo: el modo de vista (iconos/lista) se guarda aun así en un atributo de `~/.local/share/dolphin/view_properties/global`; si se cambia, devolverlo.
- No sumar `opacity` de Hyprland: la transparencia ya la pone el tema. Probar: `kvantumpreview`. Los cambios se ven al reabrir la app.

## Terminal: kitty, zsh y starship
- Elegido por el usuario entre tres maquetas: cápsulas de cristal + bienvenida, con **Fede en píxeles** (el de los avisos) en lugar de una imagen.
- Enlaces: `~/.zshrc` → `zsh/.zshrc`, `~/.config/kitty/kitty.conf` → `kitty/kitty.conf`. Starship no necesita enlace: `.zshrc` pone `STARSHIP_CONFIG`.
- `zsh/bienvenida.zsh`: función `fede` (se puede llamar a mano). Sale al abrir kitty si hay sitio (68 columnas, 20 líneas); no en una terminal dentro de otra ni por SSH. Lee `/proc` y `/sys`, sin fastfetch. No ensancharla: si pasa de ~68 columnas, al partir la pantalla kitty dobla las líneas y Fede sale a rodajas.
- `zsh/funciones.zsh`: moverse, equipo (`actualizar`, `revisar`, `apagar`...) y teclas. El usuario casi solo apaga y actualiza, pero quiere aprender más y algo más técnico: cada función enseña el comando real que lanza (`_paso`). Nada que cambie el sistema se salta la confirmación de pacman/yay. `apagar` y `reiniciar` se niegan si existe `db.lck`.
  - `chuleta [palabra]` lista `zsh/chuleta.txt` (`tema | comando | qué hace`, comando de 34 letras como mucho); con fzf, el elegido queda escrito sin ejecutarse. Una función nueva = su línea ahí.
  - fzf, zoxide, eza, bat y fd son opcionales: cada bloque mira si están. Instalación nueva: `sudo pacman -S --needed fzf zoxide eza bat fd`.
  - Probar sin apagar ni actualizar: definir antes funciones falsas `systemctl`, `yay`, `sudo`, `flatpak` y `gio`.
- `zsh/capsulas.zsh` (pedido por el usuario: las pastillas de color plano no le parecían liquid glass): en kitty cambia las puntas U+E0B6/U+E0B4 del prompt por espacios y pone debajo una cápsula de cristal transparente (protocolo de imágenes, `z=-1`); el blur es el de Hyprland. El color sale del borde (`_caps_color`: si se cambia un `*1` en la paleta de starship, cambiarlo ahí). Las dibuja `rsvg-convert` la primera vez en `~/.cache/zsh/capsulas`: al tocar el dibujo, borrar esa carpeta. Van enteras, no en trozos (se veían las uniones). El prompt pasa de ~5 a ~11 ms. Fuera de kitty salen las pastillas de color.
- `zsh/pez.py` (elegido por el usuario entre cuatro maquetas): un pez que come burbujas en lugar de `[###---]` en pacman y yay. Corre el programa en un pty y solo cambia el dibujo de la barra; lo lanzan las funciones `sudo` (solo para `pacman -S/-U/-R`) y `yay`. Sin él: `SIN_PEZ=1` o `command sudo pacman ...`. Como cada vez es un pty nuevo, sudo puede volver a pedir la contraseña aunque se acabe de escribir.
  - Probar sin instalar nada: `fakeroot pacman` con `--config/--root/--dbpath/--cachedir` propios, `DisableSandbox` y un repo local hecho con `repo-add` sobre paquetes de `/var/cache/pacman/pkg`.
- `zsh/agua.py`: escribir `cava` abre la **pecera musical** (primero eligió las barras y luego cambió a esta): la música es la superficie del agua, con los graves en el centro, y nadan en píxeles los peces con diadema del reproductor. Tecla b o espacio = barras con reflejo; q, Esc o Ctrl+C = salir. El cava de siempre: `command cava`. cava solo manda los datos.
  - Peces y arrecife: `peces.json`, hecho por `zsh/crear-peces.py`. Ajustes en la clase `Pecera`: `CALMA`, `SALTO` (bajos a propósito: con 0.60 y 0.34 le pareció muy arriba), `NADAN` (pez, velocidad, hondura), `FPS`.
  - Solo se escriben las letras que cambian, y los peces se recalculan un dibujo sí y otro no: sin eso gastaba ~32 puntos; ahora ~17 con música y ~6 en silencio.
  - Probar con `CAVA_FUENTE=<altavoz falso>`, con algo sonando en él: si cava no lo encuentra, se va al micrófono.
- `zsh/crear-fede.py` dibuja a Fede en 28x26 y escribe `fede.ans` (medios bloques: dos píxeles por letra). Cada píxel mide 9x10, por eso `ALTO`.
- `starship/starship.toml`: una pastilla por dato, con el lado del icono más claro. Ámbar = cambios sin guardar; flecha roja = el comando falló. Los bordes redondos son U+E0B6 y U+E0B4: al editar, comprobar que no se pierden.
- `kitty.conf`: `transparent_background_colors #000000@0.55` mantiene el cristal en btop, que pinta su fondo de negro. `cursor_trail` = estela del cursor.
- Abrir zsh: 24 ms antes, 47 ms ahora con Fede. Probar sin tocar el historial del usuario: `ZDOTDIR` con un `.zshrc` que cargue el del repo y cambie `HISTFILE`.

## Modo lectura (hypr/scripts/lectura.sh, Super+N)
- Pedido por el usuario. Pantalla cálida con `hyprsunset` (paquete; no gasta), barra y borde en ámbar suave, borde quieto y fondo en pausa (D-Bus de waywallen: `Pause`/`Resume`). Barra + Hyprland + fondo bajan de ~37 a ~9 puntos de CPU y la gráfica de 58 % a 16 %.
- El libro de la barra (`readMouse`) solo sale con el modo puesto, como la bandeja (pedido por el usuario: no lo quiere fijo). Scroll = más o menos cálida (2500-6000 K, se recuerda en `~/.local/state/true-frutiger/lectura`); clic = quitarlo.
- **Luciérnagas** (`Fireflies.qml`, elegidas por el usuario entre cuatro maquetas, `maquetas/lectura.html`): al encender entran por los bordes, cada una calienta su trozo y se juntan en el libro; al apagar salen de él y enfrían la pantalla.
  - `hyprsunset` calienta toda la pantalla a la vez, así que se toma una foto (`ScreencopyView`), se pinta encima cambiada por zonas (`shaders/fireflies.frag`) y el modo cambia de verdad por debajo. La pantalla queda congelada ~1,6 s; el teclado y los clics siguen pasando.
  - El guion pregunta a la barra (`bar fireflies`); si dice "si", ella lo vuelve a llamar con `ya` (cambiar el modo) y `luz` (calentar). El guion avisa con `lightGo` y el shader va quitando su tono mientras Hyprland funde el suyo (`ramp` = 0,5 s, `ctm_animation`).
  - El recorrido está dos veces, en `path()` y en `shaders/flyfield.frag` (la luz, en pequeño): cambiar los dos a la vez. En modo gaming, bloqueado o sin barra, cambia sin animación. Suma ~45 puntos de CPU durante ~2,5 s; después, nada.
- Estado en `$XDG_RUNTIME_DIR/hypr_lectura.state`: lo miran Theme.lua y Animations.lua al recargar, y la barra al arrancar. Se puede combinar con el modo gaming.
- **Paleta central** (`quickshell/Paleta.qml`): los colores se escriben como siempre (noche) y pasan por `Paleta.c("#...")`, que los funde según el modo. Hecho en la barra (shell.qml, OrbIcon, CalendarLeaf, AppGlyph, MiniWindow, visualizador); los paneles aún no. Es la base del modo claro (2.0): todo color nuevo, con `Paleta.c`.
- Las capturas de `grim` no muestran lo cálido de la pantalla (se aplica al final), solo los colores de la barra y el borde.

## Cursor y apps GTK (cursor/, gtk/, hypr/ENVs.lua, hypr/Startup.lua)
- Cursor: **Gota de cristal** (`TrueFrutiger-Gota`, 32 px), dibujo propio elegido por el usuario (probó Chrome Glass Remastered, plateado, y no le gustó). Todo sale de `cursor/crear.py`: dibuja 25 formas y las instala en `~/.local/share/icons/` como hyprcursor (Hyprland) y Xcursor (apps). Tarda ~25 s; en una instalación nueva hay que ejecutarlo una vez. Ver cambios: `python3 cursor/crear.py` y `hyprctl setcursor TrueFrutiger-Gota 32`.
- Al añadir una forma, poner en `CURSORES` la punta (cuadrícula de 32) y los otros nombres con que la piden las apps. Capturar con cursor: `grim -c`.
- El nombre del cursor está en ENVs.lua, Startup.lua y los dos `settings.ini`.
- Apps GTK: Adwaita oscuro por `gsettings` (Startup.lua) + `gtk/gtk-3.0/gtk.css` y `gtk/gtk-4.0/gtk.css` con los colores cian. Enlaces: `~/.config/gtk-3.0` y `~/.config/gtk-4.0` → `gtk/`.
- Probar: `pavucontrol` (GTK4), `zenity --question --text hola` (libadwaita), `cpu-x` (GTK3; pinta parte de sus colores).

## Ventanas (hypr/Keybinds.lua, sección 4)
- Super + clic izq. arrastra, + clic der. cambia tamaño. Super + flechas = foco; +Shift mueve, +Ctrl tamaño, +Alt intercambia.
- Super+F completa, Shift+F maximiza, V flota, C centra, P fija (C y P solo flotantes), J gira la división, Alt+Tab ventana siguiente.
- Super+T grupo (pestañas), Super+Tab pestaña siguiente. Super+S cajón (workspace especial `cajon`), Super+Alt+S envía la ventana allí sin abrirlo.
- Super + rueda y 3 dedos en el touchpad cambian de workspace. Ocupados: Super+M sale de la sesión al instante.
- Reglas de ventana: `hl.window_rule({ name, match = { class/title }, float, center, pin, opacity = "0.80 0.70", size/move = { "(monitor_w*0.5)", ... } })`. El formato `windowrulev2` en texto se ignora.
- Probar una acción: `hyprctl dispatch 'hl.dsp.window.center()'`.

## Borde "luz viva" (elegido por el usuario para la Beta)
- Theme.lua: degradado blanco-cian-azul de 3 px, esquinas de 14 px y `decoration.glow`. Máximo ~10 colores por degradado (con más salen colores basura).
- Animations.lua: `borderangle` en bucle, una vuelta cada 6 s. Se para al recargar; un `hl.on("config.reloaded")` re-enfoca la ventana activa para arrancarlo y devuelve el cursor a su sitio.
- Gasta: ~17 puntos de CPU (Hyprland) y ~10 de GPU mientras gira, también en un workspace vacío si hay ventanas en otro. El modo gaming lo apaga.

## Movimiento "gota de agua" (elegido por el usuario para la Beta)
- Muelles en Animations.lua: `gota` (abrir), `gotaSuave` (mover, tamaño, cajón) `ola` (casi sin rebote) y `choque` (workspaces, rebote corto). Cerrar usa `easeInOutCubic`, sin rebote. Reutilizar esta idea en la barra, rofi y menús.
- Abrir/cerrar es una fusión pedida por el usuario: `popin 1%` (nace de un punto) + fundido (`fadeIn/fadeOut`) + rebote. Estilos que acepta esta versión para ventanas: `popin N%`, `slide [top|bottom|left|right]`, `gnomed`.
- `decoration.wobble` en Theme.lua: la ventana se deforma al moverla. Suma ~10 puntos de CPU solo mientras se mueve, nada en reposo. El modo gaming lo apaga.
- Cambio de workspace = choque de burbuja (pedido por el usuario): `slide` con el muelle `choque` (Animations.lua): el nuevo llega, se pasa un poco y vuelve. Sin fundido: con `slidefade` se veía el escritorio o la otra app un instante y no le gustó. No cambiar el tamaño de la ventana para animar (se probó encogerla con pseudo-mosaico: la app se reconfigura y le pareció raro). Más rebote: bajar `dampening` de `choque` (con mucho, toda la pantalla oscila).
- Para ver una animación: `grim -l 0` en bucle sobre una ventana de prueba en el workspace 8.

## Movimiento y panel del reproductor (quickshell/)
- Muelles compartidos: `Gota.qml` (paneles; misma física que la curva `gota` de Hyprland, valores / 62.5) y `Gotita.qml` (piezas pequeñas, más rebote). Usarlos en todo lo nuevo; al cerrar, `InOutCubic` de 180 ms sin rebote.
- `MediaPanel.qml`: clic izquierdo en la cápsula central (clic derecho = título dentro de la cápsula). Carátula, progreso con salto y botones por MPRIS. `LazyLoader`: cerrado no existe.
- `CalendarPanel.qml`: clic en la hojita o en la hora. Semana desde el lunes, nombres en español (`Qt.locale("es_ES")`). Va dentro de `AquariumPanel.qml` (sección "Calendario acuario").
- `DropPanel.qml` (pedido por el usuario: "como una burbuja"): base del reproductor. Gota que cuelga de la cápsula central por un cuello; hermana de `BubbleMenu.qml`. Todo sale de `fall`. Ajustes: `restGap` (largo del cuello), `neckHalf` (grosor), `shoulder`/`corner` (redondeces) y `spring/damping` (rebote). `mouth` no debe pasar de la parte recta de la cápsula (98).
- **Reproductor de agua** (pedido por el usuario): la gota es de cristal irisado y está llena de agua. La carátula es un disco que gira dentro de una burbuja, los botones son burbujas y el progreso es el tubo de agua viva del antiguo indicador de volumen (`shaders/watertube.frag`). Tuvo un chorro que caía de la cápsula y lo quitó: no quiere más textura ahí.
  - Sin música, la gota flota tranquila (`sway`). Con música crece por abajo (`room`) y entran seis peces con **diadema** (auriculares, en el español del usuario) que bailan. Añadir uno = otra línea en el `model` de MediaPanel. Son las fotos de `assets/bloqueo` con la diadema puesta por `assets/musica/crear.py`.
  - Cada golpe de grave sacude el agua (`kick` en DropPanel: muelle `swell` y dos olas `rings` que corren desde el centro). Los golpes los oye `graves.py` (parec a 2000 Hz, filtro de ~105 Hz): cava no sirve, alisa los graves y pierde más de la mitad. Solo corre con el panel abierto y sonando; gasta ~0,1 % de CPU.
  - Probar el oído sin sonido: `ffmpeg ... -ar 2000 -ac 1 -f s16le - | python3 graves.py -` (escribe segundo y fuerza). Probar el panel en silencio: altavoz falso `prueba` y arrancar con `QS_GRAVES=prueba.monitor quickshell`.
  - `shaders/dropglass.frag` lo pinta todo. La silueta le llega en 24 puntos (`dots`, medidos desde abajo) y la distancia al borde está en `shaders/silhouette.glsl`, compartida con `bubbleglass.frag`: al tocarla, compilar los dos. Lo que se mueve sin parar va por `stretch` en el shader: recalcular `dots` en cada paso costaba ~17 puntos más.
  - Sonando suma ~15 puntos de CPU; cerrado, nada. En modo gaming, quieto, sin peces ni oído.
- Unión cápsula-gota sin corte (pedida por el usuario): `MouthGlow.qml`, dentro de la cápsula y detrás de las barras, sube el color del cuello (`water` en DropPanel) apagándose. No pintarlo en la ventana de la gota: su blur borra lo que haya debajo en la barra.
- El borde también va fundido: el blur borra la línea de la cápsula bajo la gota, así que `DropPanel` la copia (`rim`) y `dropglass.frag` enciende poco a poco su propio contorno (`on`, `away`; `shaders/mouth.frag` hace lo mismo en `FallingDrop`). Por eso la capa es `quickshell-drop`, con `ignore_alpha = 0.3` (con 0.1 los halos activan el blur y sale un escalón). Para revisarlo, ampliar con el ratón encima de la cápsula, que es como lo ve el usuario.
- En los paneles, la `mask` lleva medidas fijas: con `item: panel` los clics los atravesaban.
- Sin música: un reproductor MPRIS falso por D-Bus (`org.mpris.MediaPlayer2.prueba`) permite probar botones y progreso.
- Probar: `quickshell ipc call bar media` y `... bar calendar` (alternan). Una captura no basta: hay que comprobar los clics de verdad (p. ej. con `zwlr_virtual_pointer_v1`). Los textos del reproductor van en `Text.PlainText`: los pone la web.

## Calendario acuario (quickshell/AquariumPanel.qml)
- Idea del usuario, con una lámina Frutiger Aero de referencia: la cápsula se parte por abajo, cae una cascada y llena una pecera con peces, burbujas y arrecife (aquí sí hay colores vivos, no solo cian). El calendario aparece a medida que sube el agua (`clip` en `level`).
- Todo sale de un reloj (`t`). Ajustes: `tBreak`, `tFall`, `tFill`. Los textos llevan contorno oscuro para leerse con un pez detrás.
- `shaders/aquarium.frag` pinta rotura, cascada, agua, rayos, burbujas y cristal. La cascada nace dentro de la cápsula de la hora, que también se rompe (pedido por el usuario), y se funde con su color para que no se vea un corte. Sus bordes van en el cian de la cápsula, no en blanco, y la pastilla se llena entera de agua del mismo color (`shaders/pill.frag`; ambas cosas pedidas por el usuario). El hueco del borde de la pastilla lo abre `shaders/gap.frag` (`pillEdge` en shell.qml, `gap` en AquariumPanel). El ancho de la cascada sale del tramo recto de la pastilla (`mouth` = medio ancho − radio, en shell.qml): si la rotura entra en la parte curva, las líneas no se unen. Si cambia la pastilla, la cascada se ajusta sola. `shaders/swim.frag` mueve las colas y las algas.
- `Fish.qml`: un pez. Añadir uno = otro `Swimmer` en AquariumPanel. Dibujos propios en `assets/acuario/*.svg`, mirando a la derecha; usar `mask`, que Qt no entiende `clipPath`.
- Abierto suma ~23 puntos de CPU (de un núcleo); cerrado, nada (`LazyLoader`). En modo gaming aparece lleno y quieto. Capa `quickshell-drop`.

## Indicador de volumen y brillo (quickshell/Osd.qml)
- Dos escenas que suben desde el borde de abajo y se funden con la pantalla (idea del usuario). Antes fueron un tubo de agua y una cápsula con la ciudad (en git): la cápsula le pareció "un sticker pegado a la pantalla". No volver a meterlas en un recuadro con borde.
  - **Brillo** (`OsdWorld.qml`, `shaders/osdworld.frag`): un mundo que asoma y sale más cuanto más brillo, hasta medio planeta. Es `tierra.jpg` teñida (mar turquesa, tierra verde); con poco brillo es de noche, con ciudades encendidas, y al subir amanece. Aurora y burbujas alrededor. Ajustes: `cap` (lo que asoma), `radius`.
  - **Volumen** (`OsdMeadow.qml`, `shaders/osdland.frag`): pradera de lado a lado que se llena de vida. Cada cosa sale a partir de su nivel (`at`): flores y luciérnagas, lomas, árboles, mariposas, pájaros y palomas. Añadir un animal = otra línea en su `model`. Silenciado: la pradera se hunde y se apaga.
  - El número va en una burbuja de cristal con un aro de nivel, que flota sobre la escena (`crest`). Todo sale de `level` y `rise`.
  - Fotos pequeñas en `assets/osd/` para que salga al instante; las flores van ya teñidas (`flor-0` a `flor-7`) y las alas con `sourceClipRect`, para que se pinten en grupo: con un shader por flor gastaba ~10 puntos más.
  - Mientras se ve suma ~22 puntos de CPU (brillo) y hasta ~44 (volumen alto, cambiando sin parar); escondido, nada.
- `showOsd` en shell.qml lo saca con cualquier cambio, salvo con el ratón sobre ese icono de la barra. `LazyLoader`, deja pasar los clics, capa `quickshell-osd` (sin blur: sus luces son suaves y el blur marcaría un escalón). `stay` = tiempo en pantalla. En modo gaming sale solo la burbuja, sin animación, para no tapar el juego.
- Teclas de brillo en Keybinds.lua (sección 6) con `brightnessctl`, mínimo 5 %.
- Probar con teclas simuladas (códigos evdev: volumen 114/115, mute 113, brillo 224/225) y devolver los valores del usuario.

## Gota de los workspaces (`wsDrop` en shell.qml)
- Elegida por el usuario: una sola pastilla que viaja. El borde de delante (`lead`) lleva un muelle rápido y el de atrás (`trail`) uno lento, por eso se estira; al estirarse adelgaza. Menos `c` = más rebote.
- Onda (pedida por el usuario): al llegar (`waveTimer`) la gota se hincha, salen dos anillos y los demás números se aprietan hasta que el último choca con el borde; luego todo vuelve. `wall` = recorrido del último, `squeeze` = cuánto se juntan. Es un empujón horizontal: los números no saltan.
- Fluidez (la pidió el usuario: "parecía una secuencia de imágenes"): todo sale de un reloj (`waveMs`) y una curva continua (`bump`). No encadenar NumberAnimation + pausa + muelle: cada unión es un tirón. `SpringAnimation` avanza a pasos de 16 ms y pierde la velocidad al interrumpirla; en la gota lo sustituye un `FrameAnimation` (`dropClock`).
- Tamaño en escala (pedido por el usuario; primero probó una diferencia sutil y no le bastó): 22 px el elegido y 15, 12, 10 y 9 los demás según lo lejos que estén. Sale de `numSize`, con la distancia a la gota, así que no necesita animación propia. Ajustes: `sizeMax`, `sizeMin`, `sizeStep`. `near` abre el hueco de la gota.
- Bajo cada número (pedido por el usuario): el elegido, nada; a 1 o 2 puestos, iconos de sus apps (`showIcons`); más lejos, un punto (`showDot`). Una app = su icono, dos = los dos, tres o más = tres ventanitas (`MiniWindow.qml`). Cuenta apps distintas (`wsApps`), no ventanas.
- Siluetas de luz (`AppGlyph.qml`, elegidas por el usuario entre cuatro estilos: los iconos reales salen borrosos a 14 px): letras de la Nerd Font (variante Propo, para que queden centradas). Para una app nueva, añadir una línea a `known`; si no está, sale una según su tipo (`kinds`) y, si no, una ventanita. `CurveRendering` evita un hilo naranja en los bordes.
- Números en Cantarell ExtraBold (`numFam`, elegido por el usuario entre seis estilos; paquete `cantarell-fonts`).
- Los números van en un `ScriptModel`: con una lista normal se recrean todos al aparecer uno y la gota pierde la referencia.

## Bandeja de apps (quickshell/TrayCluster.qml)
- Racimo elegido por el usuario entre tres maquetas: las apps abiertas sin ventana (Steam, Discord, OBS) cuelgan de una burbuja con contador (`trayMouse`, la primera de la cápsula derecha), que solo sale si hay alguna. Clic izq. = abrir, der. = su menú, central = acción secundaria, Esc o clic fuera = cerrar. Al salir de una app, su burbuja revienta. Probar: `quickshell ipc call bar tray`.
- `trayItems` (shell.qml) quita las "Passive", blueman y waywallen (el fondo: estaría siempre).
- El menú lo dibujamos nosotros (`QsMenuOpener`), con uno por nivel: si se suelta el de arriba, el submenú sale vacío.
- `iconOf`: un icono que falta saldría como un cuadro morado; se busca el de la app instalada y, si no, va la inicial.
- Abierta suma ~6 puntos de CPU; cerrada, nada. Probar con `quickshell/pruebas-bandeja.py` (app de mentira).

## Clics en la barra
- Workspace: izq. = ir, der. = btop (`barra-btop`, flotante y sin tomar el foco). Volumen: izq. = pavucontrol, der. = silenciar, scroll = ±5 %. Red: nmtui (`barra-nmtui`). Bluetooth: izq. = blueman, der. = encender o apagar. Fecha: calendario. Centro: reproductor.
- Gota que abre la app (idea del usuario): `AppDrop.qml`. Cae (reutiliza `FallingDrop`), bota, sube al centro y se hincha hasta ser la ventana. Al crecer usa la misma fórmula que la curva `gota` de Animations.lua (220/21): si se cambia allí, cambiarla en `grown`. La app se lanza `lead` segundos antes de llegar (tardan 0,24-0,27 s en salir); si tarda más, la burbuja espera, y a los `patience` segundos se apaga. No toma el foco ni los clics. En modo gaming, o si ya hay otra gota en el aire, la app se abre sin ella.
  - Para otra app: pasar a `toggleApp/toggleTerm` el tercer dato, `root.midX(pieza)`. La ventana debe abrirse centrada.
- `root.toggleApp/toggleTerm` en shell.qml: una ventana por app; otro clic la cierra. Tamaños en WindowRules.lua (reglas `barra-*`). nmtui se colorea con `NEWT_COLORS`.

## Navegador: burbuja con un mundo (quickshell/WebBubble.qml)
- Idea del usuario: Super+B saca del borde de abajo una burbuja con un mundo dentro (como el icono de un navegador), se despega, sube girando y se hincha hasta ser la ventana de Zen. Atajo → `quickshell ipc call bar browser`; si Quickshell no está, abre Zen sin más. En modo gaming, sin burbuja.
- `shaders/webbubble.frag` pinta todo: la silueta es una sola curva tangente a la burbuja (`shape`; uniendo formas sueltas salían picos) y el mundo es una esfera con el mapa `assets/mundo/mapa.png` (dibujo propio, `crear.py`), con meridianos de luz.
- Ajustes: `radius`, `gap` (largo del cuello), `tSnap` (se despega), `tOpen` (cuándo debe salir la ventana), `whirl` (giro) y `leadCold/leadWarm` (lo que tarda Zen: 1,2 s cerrado y 0,55 s abierto; se lanza con esa antelación). Si tarda más, el mundo sigue girando hasta `patience`.
- Más Frutiger Aero y **nada marino** (pedido por el usuario): caen margaritas de colores (alrededor y dentro de la burbuja, como en un globo de nieve), otras brotan en los continentes y giran con el mundo, cuatro palomas le dan la vuelta por delante y por detrás, y hay mariposas. Dentro del cristal hay cielo con sol y luz verde de pradera, no agua. Son las fotos de `assets/osd/`. Al abrirse, todo sale volando hacia fuera (`burst`). Añadir una paloma, una mariposa o una flor del mundo = otra línea en su `model`.
- Va hacia el sitio real de la ventana (`box`), aunque quede en media pantalla. La clase de Zen es `app.zen_browser.zen`. Mientras gira suma ~45 puntos de CPU (casi todo, las ~60 piezas que se mueven); cerrada, nada.
- Probar sin tocar el perfil del usuario: `QS_NAVEGADOR="flatpak run app.zen_browser.zen --profile <carpeta>" quickshell`; volver a arrancarla normal al terminar.

## Menú de apagado "pradera de noche" (quickshell/Meadow.qml)
- Elegido por el usuario (idea 3 de cinco). Lo quiere Frutiger Aero **realista, que no parezca un dibujo, y de noche** por el modo oscuro. Sus referencias: praderas Aero de día (lomas verdes, árbol, burbujas, mariposas) y una noche con luna, planeta y burbujas. Con dibujos o shaders salía "de dibujos animados": por eso la base son **fotos reales**. No volver a dibujos planos ni a cielo de día.
- Fotos en `assets/pradera/`: `pradera.jpg` (lomas, árbol y lago; Unsplash), `tierra.jpg` (Wikimedia, NASA; `luna.jpg` ya solo la usa el bloqueo), `tele.png` y `mariposa.png` (pngimg, sin fondo). El usuario dijo que no importa la licencia porque hará el repo privado.
- `shaders/night.frag` pasa la foto de día a noche (oscurece, enfría, filo de luna en las crestas) y la pinta **una sola vez** (`ShaderEffectSource` con `live: false`): `part` 0 = cielo nocturno con estrellas, nubes, un planeta de cristal con anillos (`world.glsl`, el del historial; sustituyó a la luna realista, a petición del usuario; al tocarlo, compilar los dos) y la Tierra transparente; `part` 1 = la foto sin su cielo (lo detecta por el color: `skyAt`), con el lago reflejando la noche (`WATER`). Una ciudad con rascacielos asoma detrás de las lomas (`city`, `CITY_X`, `CITY_Y`; pedida por el usuario), con su base tapada por la foto. La quiere grande y cercana: una versión pequeña y lejana no le gustó. Posiciones en constantes del shader (`MOON`, `EARTH`, `TV`).
- Lago animado (pedido por el usuario): `shaders/lake.frag`, una capa encima del lago de la foto que sí se mueve. Ondas alargadas que avanzan hacia quien mira, reflejo estirado de lomas, ciudad y cielo (lee las dos fotos de la escena) y chispas de la luna en las crestas. `shore` en Meadow.qml debe ser igual que `WATER` en night.frag.
- `shaders/tv.frag`: el televisor de la foto, oscurecido, con la pantalla encendida (luz cian que se mueve, rayas, parpadeo). La pantalla es un cuadrilátero medido en `tele.png`; si se cambia la foto, volver a medirlo. Si se mueve el televisor, mover también `TV` en night.frag (su luz en la hierba).
- Encima se mueven: estrellas, una estrella fugaz cada 7 s, pájaros en V, burbujas, luciérnagas, una bandada de mariposas (cada ala es media `mariposa.png`, recortada con `clip`) y tres esferas de cristal flotando en el lago (`dew.frag` con `sphere: 1`). Lo pegado al paisaje usa `groundShift` para subir con él.
- Cinco briznas con una gota de rocío colgando = Bloquear, Cerrar sesión, Suspender, Reiniciar y Apagar (`actions`). Van bajas (`tipY`) para no tapar el árbol. Dentro de la gota se ve la escena del revés (`shaders/dew.frag`).
- Con el ratón encima, la brizna pesa más y la gota crece. Caída realista (pedida por el usuario: la de antes, un óvalo y siete círculos, le parecía simple):
  - la gota pesa, su cuello se estira y se rompe (`tPinch`, `sag`; `len`, `neck` y `thin` en dew.frag) y queda una perlita en la punta; cae temblando (`gravity`) y se achica porque se aleja (`farR`);
  - al tocar el lago (`hitT` = 0), `shaders/splash.frag` traza en 3D una corona que suelta gotitas y luego un chorro central con su gota; `lake.frag` abre los anillos (`rings`) torciendo el reflejo, y las esferas cabecean. `PITCH` (0.26) debe ser igual en los dos;
  - la acción se hace `tShow` s después del choque. En total, ~2 s desde el clic, a 60 fps.
- Teclas L E U R S (como en wlogout), ← → y Enter. Para salir: Esc o clic en el cielo.
- Todo sale de un reloj (`t`). Ajustes: `dropR`, `tipX/tipY`, `fadeTime`. Fuentes: Cantarell.
- Abierto suma ~40 puntos de CPU (las piezas que se mueven; el paisaje pintado no gasta); cerrado, nada (`LazyLoader`). En modo gaming aparece quieto, y la acción se hace sin caída.
- Bloquear sin corte (pedido por el usuario): la pradera se funde a negro (`lockFade`), entonces bloquea y sigue en negro `lockHold` s; el bloqueo (`Lock.qml`) nace del negro en 0,8 s.
- Probar sin apagar nada: arrancar con `QS_PRADERA_PRUEBA=1 quickshell`; las acciones solo se escriben en el registro (`PRADERA ACCION ...`). `QS_PRADERA_PULSA=4` pulsa sola una gota (0-4) y `QS_PRADERA_RITMO=0.2` la pone a cámara lenta. Se abre con `quickshell ipc call bar power`. Volver a arrancarla normal al terminar.

## Bloqueo "ciudad y acuario de noche" (quickshell/LockScene.qml)
- Pedido por el usuario: su lámina Frutiger Aero (ciudad, hierba con margaritas, agua cortada con peces y burbujas, palomas, mariposas), con **fotos reales, animado y de noche**. hyprlock no anima el fondo, así que el bloqueo será de Quickshell (`WlSessionLock`); hyprlock queda de reserva. Es el bloqueo en uso: lo abren hypridle (`lock_cmd`, al suspender o con `loginctl lock-session`) y el botón Bloquear de la pradera, con `quickshell ipc call bar lock || pidof hyprlock || hyprlock` (si Quickshell no está, la llamada falla y entra hyprlock).
- Segunda versión, también a petición suya: más fauna y flora, lomas de más calidad, mejor agua y un cielo menos simple.
- Fotos en `assets/bloqueo/`: `ciudad.jpg` y `agua.jpg` (Unsplash), peces, `paloma.png` y `margarita.png` (pngimg, sin fondo). Reutiliza `luna.jpg`, `mariposa.png`, `bird.svg`, `firefly.svg` y las lomas de `pradera.jpg`.
- `shaders/lockscene.frag` pinta lo quieto una vez:
  - la ciudad, centrada al 85 % y en espejo a los lados (`CITY_O`, `CITY_S`);
  - su cielo, cambiado por vía láctea, estrellas en capas y nubes finas;
  - una luna grande de fondo (`MOON`, `MOON_R`), pedida por el usuario como la esfera de su referencia y sin tapar la ciudad: solo se pinta en el cielo, así que edificios, lomas y árbol quedan delante. No debe parecer una foto pegada (el usuario lo dijo de la versión realista): es una esfera de cristal lejana con el dibujo de los mares suave y azulado (textura pequeña, poco contraste), translúcida y con el borde fundido, brillo arriba, **sin aura ni halo** (el usuario lo pidió quitar); las estrellas y la vía láctea siguen hasta ella y se ven un poco a través, y la parte de abajo perdida en la bruma del horizonte (`haze`). Las nubes pasan por delante. Si se mueve, mover también `MOON_X` en lockwater.frag (camino de luz y rayos) y el hueco de las estrellas que titilan en LockScene.qml;
  - las lomas y el árbol de la pradera, pasados a noche (`HILL_O`, `HILL_S`). Van en espejo a los lados: `HILL_O.x` deja el árbol fuera del espejo. Envolver la foto en vez de reflejarla deja un escalón de luz.
- `shaders/lockwater.frag` es lo que se mueve en el agua:
  - juncos en las orillas;
  - superficie, corte ondulado con menisco (`SHORE` = orilla de la foto, `CUT`);
  - el agua por dentro (foto) pasada a noche, con rayos de luna, cáusticas y plancton;
  - rocas al fondo (las algas se quitaron: el usuario las veía como césped en el agua);
  - burbujas de cristal en tres tamaños que suben haciendo eses y revientan en la superficie con un anillo (`bubbleField`).
  Los juncos solo miran los vecinos de cada punto, no todos.
- `shaders/sprite.frag` pasa los recortes a noche (`tint`) y mueve colas y tallos (`wiggle`, `tail`).
- Burbujas grandes (pedidas por el usuario, estilo Frutiger): `shaders/glassbubble.frag`, casi transparentes, con borde de arcoíris y brillos. Tres flotan (una en el corte) y seis suben bajo el agua y revientan arriba (`pop`).
- En QML: peces (los pequeños más hondos y azules), banco de pececitos, palomas, pájaros en V, mariposas, luciérnagas, margaritas (las pequeñas más lejos), estrellas que titilan, estrella fugaz.
- Va a 25 fps (Timer): lo que gasta es actualizar las piezas en cada fotograma, no los shaders (a 15 fps gasta la mitad). Abierto (fondo + delante) suma ~25 puntos de CPU. En modo gaming, quieto.
- En QML no llamar `top` a una propiedad: choca con una de Qt y tumba toda la barra ("Cannot override FINAL property").
- Delante (`LockFront.qml`, mosaico 5 elegido por el usuario: "la cascada es la música"; idea suya de su lámina: un cristal roto que vierte una cascada al agua):
  - todo con **fotos reales** (el usuario lo pidió: el globo y la cascada dibujados parecían dibujos), de pngimg en `assets/bloqueo/`: `pecera.png`, `chorro.png` (ya girado), `salpicadura.png` (sin la marca de agua), `burbuja.png` (recortada en círculo) y `nube.png`. Originales en el scratchpad, no en el repo;
  - pecera de cristal rota e inclinada (`shaders/lockbowl.frag`: lo blanco de la foto se vuelve cristal transparente, agua dentro hasta `level`, hombro derecho roto con `brokenV`) con la contraseña como burbujas en su agua (pedidas más visibles por el usuario: 20 px, halo cian, nacen abajo y suben a su sitio con un rebote; `charBorn`). De la rotura sale el chorro (`shaders/lockstream.frag`: la forma es la foto; por dentro corre y brilla a lo largo del arco `C/RAD`, igual que `arcX/arcY` en QML: cambiar los dos a la vez). Cae con una corona de salpicadura que late. Cada letra baja una gota por el chorro. Enter: el agua llena la pecera (`flood`). Para que no se vea simple (pedido por el usuario): el cristal hace de lente con el fondo quieto (`scene.baked`, invertido y aumentado), el agua de dentro es `agua.jpg` con burbujitas, flotan trozos del cristal (`shaders/shard.frag`, recortes de la misma foto con `sourceClipRect`), saltan gotas de la rotura y de la caída, hay una segunda corona a destiempo y luz en la hierba y bruma (`shaders/softglow.frag`). `shaders/photoglass.frag` pasa a noche las fotos transparentes (lo oscuro se vuelve transparente);
  - con música el chorro late: `beat` = nivel medio de cava (`level` en Visualizer.qml). Junto a la cascada, la burbuja de la música (`music`, pedida más notoria por el usuario): carátula que gira como un disco mientras suena (`spin`), cristal encima, halo que late, aro con lo que lleva la canción y una pastilla oscura con "SONANDO", barritas, título y artista. Los botones son burbujas en el agua (MPRIS, `root.player`);
  - cava de fondo (pedida por el usuario): con música, las barras de la barra superior, grandes y de cristal, en el cielo y detrás de la ciudad y las lomas (`shaders/lockcava.frag`). Lee los datos de `Visualizer.qml` (`bars`), sin otro cava. La máscara del cielo sale de `lockscene.frag` con `part: 1` y se pinta una vez. Sin música se funde y no se pinta;
  - hora, fecha y una frase propia por día (`phrases`); clima real en una nube junto a la luna (Open-Meteo con curl, sin cuenta; ciudad en `city/lat/lon`, Bogotá por la zona horaria; último dato en `statePath("clima.json")`); tiempo en uso en una burbuja grande en el cielo, a la derecha, con las horas en grande (pedido por el usuario más visible; reloj monótono: sin contar la suspensión).
- La hora: letras de cristal Aero (pedidas por el usuario): 24 franjas de texto recortadas con un degradado blanco-cian y corte de brillo (`glassAt`), canto claro y halo cian. Un `ShaderEffect` o `MultiEffect` con máscara sobre un `Text` con `layer` lo pintaba más pequeño: por eso son franjas.
- Teclas de música en el bloqueo: Espacio con la contraseña vacía pausa o sigue (con texto es un espacio más). Las teclas multimedia (Play/Pause/Next/Prev, Keybinds.lua con `locked = true`) van por IPC (`bar playPause|next|previous`, el reproductor de la barra) o, sin Quickshell, por playerctl; funcionan bloqueado o no.
- Bloqueo real (`Lock.qml`, `quickshell ipc call bar lock`, Super+L): `WlSessionLock` + `PamContext` con la config de hyprlock (`/etc/pam.d/hyprlock` → login: cuenta en faillock). `LockFront`: Enter → `submitted`; `success()` llena la pecera y luego `opened`; `fail()` hace temblar la pecera, vacía el texto y avisa (también los avisos de PAM, p. ej. faillock).
  - Probarlo sin la contraseña real: arrancar con `QS_BLOQUEO_PRUEBA=permitir quickshell` (o `=denegar`): usa `quickshell/pam-prueba/` y se desbloquea solo a los 40 s. Volver a arrancarla normal al terminar.
  - Si Quickshell se cae bloqueado: `misc.allow_session_lock_restore` (Theme.lua) permite volver a bloquear con él. Desde otra TTY (Ctrl+Alt+F3): `quickshell` de nuevo y `quickshell ipc call bar lock`, o `hyprlock`.
- Probar sin bloquear: `quickshell ipc call bar lockpreview` (alterna; `LockPreview.qml`). Esc cierra; Enter con cualquier texto hace la animación y cierra (no comprueba nada). Para los botones, un reproductor MPRIS falso (ver "Movimiento y panel del reproductor").

## Notificaciones (quickshell/Notif*.qml)
- Los que saltan los presenta **Fede** (`FedeToast.qml`, pedido por el usuario como el meme "fede p dice: hola"): ventanita clara de mensajero de los 2000 abajo a la derecha, sube desde el borde con el muelle `Gota`; en la foto siempre está Fede (la silueta del meme en 3D, dibujo propio en `assets/fede-cuerpo.svg` y `fede-cabeza.svg`; pedido por el usuario). Al llegar el aviso da dos saltitos y saluda con la cabeza una sola vez (`hi`) y se queda quieto, en un marco verde, rojo si es urgente; el icono de la app o la imagen del aviso va en chiquito en la esquina; "Fede dice:", título, texto y "desde <app>". Dibujo propio, sin logos de Microsoft. El marco con Fede es `FedeAvatar.qml` (`busy` = rojo, `hi` = saludo). En el historial (`NotifPanel`), Fede va arriba con su estado de mensajero (verde "Disponible" o rojo "No molestar"), saluda al abrirse y al cambiar "no molestar", cada tarjeta (`NotifCard`) dice "Fede dice · <app>" y vacío sale "Fede dice: nada nuevo por aquí". Al borrar un aviso del historial revienta como una burbuja (`BubblePop.qml`, pedido por el usuario: se hincha, anillo y gotitas; todo sale de `p`); "Borrar todo" los revienta uno tras otro (`clearAll`).
- `NotifStore` (servidor, historial en memoria de 50, no molestar), `NotifPopups` (los que saltan, máx. 4), `NotifPanel` (historial), `NotifCard` (tarjeta común). Campana en la barra: izq. = historial, der. = no molestar. IPC: `bar notifs`.
- **Pradera del historial** (`NotifMeadow.qml`; el usuario sentía que se estaba tirando demasiado por el agua y pidió pradera y ciudad): la gota de la campana riega el suelo y brota una cúpula de cristal con la ciudad de noche, las lomas con su árbol y un planeta con anillos, clavada en una loma con margaritas y luciérnagas. Con las fotos del bloqueo y de la pradera de apagar.
  - `shaders/notifscene.frag` pinta el paisaje una vez, al doble de tamaño (bordes sin dientes) y medido desde el suelo, así sirve para cualquier alto; con `part: 1`, la loma de delante. `shaders/notifglass.frag` pone el cristal y hace titilar ventanas y estrellas. El alfa del paisaje le dice al cristal dónde no titilar (planeta y lomas).
  - El planeta (`world()` en `world.glsl`, ajustes `WORLD`, `WORLD_R`, `TILT`) sustituye a la luna realista, a petición del usuario: en Frutiger Aero el cielo es fantástico, grande y de colores, no de telescopio. Las fotos reales siguen para la ciudad y la pradera.
  - Todo sale de `rise`. Las tarjetas del historial van en noche y verde hierba (`inPanel` en NotifCard), no en cian. Abierto suma ~7 puntos de CPU; cerrado, nada.
- Los avisos que saltan, aparte; los urgentes en rojo suave y no caducan. En modo gaming no salta ninguno: van al historial.
- Gota que cae (idea del usuario): al pulsar la campana, `FallingDrop.qml` suelta una gota que se despega, cae al fondo y salpica; al tocar, brota la pradera con los avisos. Todo sale de un reloj (`t`, en segundos): no encadenar animaciones. Ajustes: `size`, `reach` (cuánto se estira), `tForm`, `tFall`. El cuello usa `shaders/mouth.frag` para no marcar un corte en la cápsula. Capa `quickshell-drop`. En modo gaming no hay gota: la pradera aparece sin más, quieta.
- dunst está enmascarado (`systemctl --user mask --now dunst.service`): si no, D-Bus lo arranca solo y le quita el puesto a Quickshell. Hay que repetirlo en una instalación nueva. Volver a dunst: `unmask` y quitar `NotifStore` de shell.qml.
- Seguridad: los textos van en `PlainText` y solo se cargan imágenes locales; un aviso nunca descarga nada. `expireTimeout` llega en milisegundos.
- Probar clics en un workspace vacío (8): si la zona de clic falla, atraviesan a la ventana de debajo.

## Capturas de pantalla (quickshell/ShotMenu.qml)
- Super+Shift+S (`quickshell:shot`): clic = ventana, arrastrar = zona, Enter = pantalla, Esc o clic der. = salir. Impr Pant (`quickshell:shotfull`): todo, sin preguntar. Le encanta que lo que elige se tome directamente: no añadir pasos.
- Diseño 1.0 elegido con maquetas (`maquetas/capturas.html`): **la cámara de la 2 y la pradera de la 3**. El puntero es un lente (`shaders/lens.frag`, también la lupa al arrastrar); el obturador se cierra (`shutter.frag`), salta el flash (`flare.frag`) y sale una foto que se revela; dos palomas se la llevan a una lomita, abajo a la derecha. Al guardar, la foto se planta y nace una margarita con ella dentro.
- Todo sale de dos relojes: `tt` (desde el disparo; `tShut`, `tLift`, `tFly`, `tLand`) y `ts` (desde que se guarda). No encadenar animaciones.
- `grim` hace una foto, se enseña congelada y se recorta en QML (`grabToImage`). El PNG se escribe con el obturador cerrado, donde el tirón no se nota. Se copia sola; en disco (`Imágenes/Capturas`) solo queda con "Guardar". Temporales en `$XDG_RUNTIME_DIR/captura-*`, se borran al cerrar.
- "Enmarcar" = la pradera de fondo con flores en dos esquinas (`framePad` = margen); sustituye a la copiada. La foto espera `cardSeconds` y se para con el ratón encima.
- `assets/captura/`: `lomita.png` (recorte de la pradera, `crear.sh`) y `hoja.svg`. Palomas, flores y mariposas, de `assets/osd/`.
- Animando suma ~43 puntos de CPU (unos 3 s) y ~21 mientras la foto espera; cerrada, nada. En modo gaming aparece todo ya puesto y quieto.
- Probar en el workspace 8 con `wl-copy` y `xdg-user-dir` falsos delante en el PATH: así no toca el portapapeles ni la carpeta del usuario.

## Menú de atajos (Super+H, quickshell/KeysMenu.qml)
- Lee `hyprctl binds -j` al abrirse: todo atajo nuevo debe llevar `description = "Categoría: qué hace"` en Keybinds.lua y aparece solo. Sin descripción sale en "Otros".
- Categorías, orden e iconos en `catInfo`; los gestos (no salen en `hyprctl binds`) van a mano en `extras`.
- Lo abre `hl.dsp.global("quickshell:keys")` → `GlobalShortcut` en shell.qml. Probar: `hyprctl dispatch 'hl.dsp.global("quickshell:keys")'` (alterna).
- Va en un `LazyLoader`: cerrado no existe. Sin animación en modo gaming. Capa `quickshell-keys`.

## Pantalla de inicio (sddm/true-frutiger, SDDM en Qt 6)
- Diseño elegido con maquetas (`maquetas/entrada-gaster.html`): Darwin gigante detrás de los cuatro logos. Solo **Frutiger Aero** se puede abrir; los otros tres salen dormidos, con candado, "como personajes bloqueados" (idea del usuario): al tocarlos tiemblan y Darwin dice que duermen. Se abren cuando exista su escritorio: `abiertos` en `theme.conf` y pasar su paisaje desde la maqueta (los shaders `hac`, `pix`, `fut`, y sus estilos de mano ya están en `mano.frag`).
- `Main.qml`: un reloj (`tick`) mueve todo; medidas en 1366x768 escaladas. `Capa.qml` = dibujo aparte que solo se rehace al pedirlo; Darwin y el mundo se redibujan por turnos. Al tocar un shader o `comun.glsl`: `shaders/compilar.sh`.
- Luna del mundo Frutiger (`shaders/night.frag`): la esfera de cristal del bloqueo, a petición del usuario; lejana, suave, con estrellas a través, sin aura ni aro ni destellos de lente. `MOON`, `MOON_R`; si se mueve, cambiar `moonX` en Main.qml. La suavidad sale del tamaño pequeño de `luna.jpg` (`sourceSize`).
- Escribir directamente entra en Frutiger Aero con esa letra. ← → y Enter eligen, Esc vuelve. Botones de suspender, reiniciar y apagar abajo a la derecha.
- Tras 90 s sin tocarla baja a 10 dibujos por segundo (`calmaTras`). Gasto: ~21 % de un núcleo y ~22 ms de GPU por dibujo con el mundo abierto (~45 fps).
- `sddm/probar.sh [denegar]` la abre en una ventana sin comprobar contraseñas. `sddm/instalar.sh` la copia al sistema (SDDM no lee la carpeta personal: repetir tras cada cambio); `sddm/instalar.sh volver` regresa a la anterior (respaldo en `/etc/sddm-tema-anterior.conf`). No dejar copias en `/etc/sddm.conf.d`: SDDM lee todos los archivos de esa carpeta, también un `.antes`, y gana el último.
- Para capturarla sin molestar: `hyprctl output create headless PRUEBA`, una regla que mande allí `sddm-greeter.*`, y al acabar `output remove` y `hyprctl reload`. El registro sale en `journalctl --user`, no en la terminal.

## GRUB (grub/)
- Elegido por el usuario entre cuatro maquetas (`maquetas/grub.html`): "en la penumbra". Imagen fija y sencilla: Gaster (Darwin) enorme saliendo de lo negro, menú abajo a la izquierda con un punto de luz.
- `darwin/` = el tema. `crear.sh` lo rehace desde `fuente/` (`fondo.html` = la cara de `darwin.frag` con una máscara; `letras.html` = Cantarell Bold a BDF, porque GRUB solo admite letras de un bit y `grub-mkfont` no lee la negrita). Colores y sitios, en `darwin/theme.txt`.
- `instalar.sh` (pide contraseña; repetir tras cada cambio) y `instalar.sh volver`. No rehace `grub.cfg`: le mete el tema entre dos marcas y pasa los nombres al español. Motivo: el equipo arranca con GRUB 2.14 y el paquete es 2.16; además `grub-mkconfig` 2.16 añadiría un "Windows Boot Manager" que ya no existe en el disco. Tras un `grub-mkconfig`, repetirlo. Respaldos: `/boot/grub/grub.cfg.antes-darwin` y `/etc/default/grub.antes-darwin`.
- Probar sin tocar el equipo: `RAIZ=<carpeta> instalar.sh` y arrancar esa carpeta con qemu + OVMF (`fat:rw:`), con un `grub-mkstandalone` de cada versión. GRUB usa 1360x768 en este portátil. `/boot` solo lo lee root.

## Pendientes conocidos
- **Lo que falta** (propuesto al usuario el 20/12/26, en este orden; la IA de la barra, Darwin, se hará con la instalación de Hermes):
  1. Pantalla de inicio de sesión (SDDM): hecha, instalada y probada en un arranque real (21/12/26).
     - Idea del usuario (20/12/26): **cuatro escritorios** (Frutiger Aero, hacker, pixel art, futurista) y elegir uno al encender, con el logo de Arch en la estética de cada uno. GRUB no anima: el selector va en SDDM, con una sesión por escritorio.
     - Decidido: primero terminar Frutiger Aero entero; los otros tres, después. El bloqueo se queda como está (SDDM solo sale al encender, reiniciar o cerrar sesión).
     - Lo quiere muy animado: al acercar el ratón a un logo, crece y su mundo se va construyendo (ciudad, lluvia de código, píxeles, edificios con humo); con las flechas, igual de fluido, sin cortes.
     - **Elegida la opción 1, "cuatro logos"**, con **Darwin** gigante detrás de los logos, como un planeta: `maquetas/entrada-gaster.html` (abrir en el navegador; la anterior, con otra cara, es `entrada-darwin.html`). En reposo, fondo de espacio. Mira hacia el logo elegido y sale en el cielo de cada mundo a su manera (letras en el hacker, píxeles en pixel art, entre edificios en el futuro). Las manos cuelgan desde arriba, como para coger algo, y van **siempre detrás de los logos** (pedido por el usuario): la del lado del ratón lo sigue y, al llegar a un logo, se cierra sobre su punta; con flechas va sola. Cara y manos cambian de material con el mundo: cristal con agua, letras, píxeles y metal con luz naranja. Para que vaya fluida, Darwin y el mundo se redibujan por turnos. Ya es un tema de SDDM (sección "Pantalla de inicio"). Las otras: `entrada-animada.html` y `encendido.html`.
     - Darwin es el nombre de la IA personal del usuario (`aiCapsule` en la barra), con la imagen de Gaster (Undertale), **fiel al videojuego** (sprite "mysteryman") y con el ambiente oscuro de los fanarts que eligió: ojo izquierdo caído con grieta hacia arriba, ojo derecho ovalado con grieta hasta la boca, pupilas = **un punto** (no una estrella), cara alargada y **boca muy abierta** en media luna negra (`boca` en el shader; con la boca cerrada no le convencía) y barbilla corta, estrecha y pegada a la boca (con quijada larga le pareció "jetón"), cuello vendado, abrigo negro, manos sueltas con un agujero en la palma. El icono de la barra ya lleva esta cara (`quickshell/assets/darwin.svg`).
  2. Instalador y README: no hay; los enlaces, paquetes y ajustes están repartidos por este archivo.
  3. Luz nocturna, grabar pantalla con el estilo de las capturas y, al final, GRUB (hecho, instalado y arrancado de verdad el 21/12/26).
  4. Pedido por el usuario (21/12/26): agregarle cosas a SDDM. La animación de apagar ya está rehecha.
  - **Versión 1.0 = modo oscuro/noche** en todo. El modo claro será la **2.0** y cambiará casi todo, también SDDM: no mezclarlo ahora.
  - Sueltos: las carpetas se abren con VSCodium en vez de Dolphin (`xdg-mime query default inode/directory`); 18 GB de paquetes en caché; el repo de GitHub sigue público y el usuario lo quería privado.
  - Sin probar con lo real: Bluetooth con un aparato conectado, la bandeja con Steam y Discord, el pez de las descargas con `sudo` y `yay`.
- Medidas en reposo (workspace vacío, sin música, % de un núcleo): antes, barra 17,6 + Hyprland 21,8 + fondo ~16 y GPU ocupada 62 %; con el número a pasos y el fondo a 24 fps, barra 1,9 + Hyprland 20 + fondo ~13 y GPU 51 %. Quitando efectos de uno en uno, con una ventana quieta (total ~38 % de CPU, GPU 60 %): fondo animado ~19 puntos de CPU y ~50 de GPU; borde que gira ~17 y ~10; blur ~4 y ~14; glow casi nada. Sin fondo ni borde en movimiento: ~2 % y ~2 %. Dejar el ratón quieto sobre un icono de la barra suma ~18 (su gesto va en bucle): al medir, apartar el puntero. La GPU se mide con `rc6_residency_ms` en `/sys/class/drm/card1/gt/gt0/` (no hay `intel_gpu_top`).
- Revisión de rendimiento (21/12/26, una ventana quieta, sin música): total 49 % de un núcleo y gráfica al 61 %. Con borde y fondo quietos, 6 % y 3 %. Lo propuesto, medido y aún **sin aplicar**:
  - Borde a pasos (**descartado**: el usuario lo probó el 21/12/26 y volvió al de siempre; no proponerlo otra vez): apagar `borderangle` y girar el ángulo con `hl.timer` cada 100 ms, 6° por paso (misma vuelta de 6 s). Hyprland baja de 22,7 a 11,1 con el fondo en marcha, y de 18,7 a 5,6 con el fondo parado. Hoy gasta ~12 puntos aun en un workspace vacío.
  - Fondo: `any_window = "pause"` en `[global.auto_replay]` de waywallen lo para con una ventana delante y vuelve solo al quedar vacío (probado): ~20 puntos de CPU y ~30-50 de gráfica.
  - Sonido (**hecho** el 21/12/26): cava solo corre si alguna app tiene sonido abierto (`soundOn` en shell.qml; espera 4 s al callar) y el fondo ya no usa audio (`enable_audio` y `audio_capture_enabled` en `false`, en la config de waywallen, fuera del repo; la escena no suena). Así la tarjeta de sonido duerme.
  - `intel-media-driver` (VAAPI): instalado el 21/12/26. Sin él, el vídeo de las apps nativas va por CPU (1080p60: ~50-67 % de un núcleo; con él, ~10 %). OBS graba con x264: ~156 % contra ~32 % con VAAPI. Zen (flatpak) trae el suyo.
  - `MAKEFLAGS="-j$(nproc)"` en `/etc/makepkg.conf` y `GRUB_TIMEOUT=2` en `/etc/default/grub`: puestos el 21/12/26 (lo de GRUB, sin confirmar en un arranque).
  - No hace falta tocar: memoria (2,3 de 16 GB), servicios, zsh (46 ms).
- Hibernar no está en el menú: solo hay swap en zram. Haría falta swap en disco y configurar el arranque (resume).
- El historial de git pesa ~590 MB por `sddm/qylock` (vídeos). Valorar submódulo o dejar solo el tema usado.

## Antes de probar en pantalla
- Mirar si el usuario está grabando (`pgrep -x obs`, `pw-link -l | grep OBS`): las pruebas abren ventanas y cambian de workspace, y saldrían en su vídeo.

## Git
- Rama `main`, remoto en GitHub. Haz commits pequeños y descriptivos.
