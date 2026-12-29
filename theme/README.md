# Tema Arcade Tokyo (módulo 14)

Escritorio KDE Plasma 6 con estética retro de 8 bits y colores Tokyo Night.

## Qué incluye

| Parte | Qué es |
| --- | --- |
| Fondo animado | Batalla espacial en perspectiva (video de 30 s en bucle, generado con `gen/video.py`) |
| Barra superior | Menú global, reproductor de música con ondas de audio en el centro, bandeja, reloj y apagado, cada uno en su cápsula flotante. En pantallas de menos de 1600 px va sin reproductor |
| Dock | Menú de aplicaciones y widget propio: iconos con zoom y miniatura en vivo de cada ventana, nave que sigue al ratón y dispara al hacer clic, menú contextual por programa. Cada pantalla muestra solo sus ventanas |
| HUD de escritorio | El mismo widget sobre el escritorio: gráficas de CPU y GPU, RAM, temperatura de cada componente y espacio de los discos (los detecta `gen/sensores.py`) |
| Reloj de escritorio | Día, fecha, hora y clima en grande |
| Ventanas | Pixel Wipe al abrir y cerrar, temblor, transparencia al mover y cubo de escritorios (Meta+C) |
| Apariencia | Esquema de colores, iconos Arcade (carpetas de Candy y programas de Papirus), cursor pixel art, marcos de doble línea neón y botones de ventana propios |
| Sonidos | 35 sonidos chiptune sintetizados: ventanas, notificaciones y eventos del sistema |
| Terminal | Colores, fuente pixel con símbolos Nerd Font, sin barras de botones y cartel con el estado del equipo |
| Arranque | Pantalla de Plymouth con marcianos y barra de progreso |

## Instalar

```bash
sudo bash modules/14-theme.sh
```

También entra en la instalación completa (`setup.sh --auto`). Para dejarlo fuera, pon
`INSTALL_THEME=false` en `configs/theme.conf`; ahí están además la ciudad del clima y los
interruptores de paneles, sonidos, visualizador y pantalla de arranque.

Si se ejecuta sin una sesión de Plasma abierta, los archivos se instalan igual y el tema se
activa solo en el siguiente inicio de sesión.

## Cómo funciona

- `modules/14-theme.sh` (root): instala paquetes, copia esta carpeta a
  `~/.local/share/arcade-tokyo/src`, lanza `aplicar.sh` como tu usuario y, para la pantalla de
  arranque, la genera en un directorio temporal de root y la instala con `instalar_arranque.sh`
  (nada de lo que corre como root sale de la carpeta personal). El menú de GRUB sigue el mismo
  camino: `gen/grub.py` lo genera (fondo, marco neón, iconos de invaders, fuente Press Start 2P) y
  `instalar_grub.sh` lo instala en `/boot/grub/themes/arcade`, con el tiempo de espera de
  `THEME_GRUB_TIMEOUT`. El login elige el monitor principal solo (el de más píxeles) o el de
  `THEME_LOGIN_MONITOR`.
- `aplicar.sh archivos`: descarga lo de terceros en una versión fijada, genera video, iconos,
  cursores, sonidos y esquemas, e instala el widget y el script de KWin. No necesita sesión.
- `aplicar.sh sesion`: activa colores, iconos, cursor, estilo, efectos y decoración, y crea
  los paneles con `paneles.js`, que cuenta las pantallas conectadas en ese momento: pone una
  barra y un dock en cada una y un único HUD en la primera. Se puede repetir sin duplicar nada;
  si más adelante conectas otro monitor, vuelve a ejecutarlo y solo se añaden los paneles de
  esa pantalla.

Nada pesado está en el repo: el video, los sonidos y los iconos ampliados se generan al instalar.

## De terceros

Se descargan fijados en `configs/theme.conf` (tag o SHA, y suma SHA-256 en las fuentes):

- [Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) — plugin de fondo de video.
- [Candy](https://github.com/EliverLara/candy-icons) — carpetas. El resto viene de Papirus (paquete de Debian).
- [PlasMusic Toolbar](https://github.com/ccatterina/plasmusic-toolbar) — reproductor de la barra.
- [Panel Colorizer](https://github.com/luisbocanegra/plasma-panel-colorizer) — cápsulas de la barra y el dock.
- [Burn My Windows](https://github.com/Schneegans/Burn-My-Windows) — efecto Pixel Wipe.
- Press Start 2P (Google Fonts) y Departure Mono Nerd Font — fuentes.
- La definición de interfaz de Konsole de su misma versión, para guardarla sin las barras de botones.

El clima sale de [open-meteo.com](https://open-meteo.com), sin cuenta ni clave.

## Login (SDDM)

Tema `arcade` en `theme/sddm/`: fondo con un fotograma del escritorio animado, reloj, caja con marco
neón, foto de perfil y botones de reiniciar y apagar. Desactiva el teclado virtual de Qt (tapaba media
pantalla) y trae uno propio, compacto, que solo sale con el botón `TECLADO`.

- La foto sale de `~/.face` y se copia a `/usr/share/sddm/faces/<usuario>.face.icon`, porque SDDM no
  puede leer tu carpeta personal.
- Se instala con el módulo 14 (`THEME_LOGIN=true` en `configs/theme.conf`) o a mano con
  `theme/instalar_login.sh`.
- El fondo y la fuente se generan al instalar (no hay imágenes binarias en el repo).

## Pantalla de carga

Tras escribir la clave en el login, Plasma muestra una pantalla de carga. El tema trae la suya
(`theme/splash/`, paquete Look and Feel): marciano animado, `CARGANDO...` y una barra de bloques que
avanza con las etapas de Plasma. Se activa con `THEME_LOAD_SPLASH=true`; con `false` se deja la de KDE.
Para quitarla del todo: `kwriteconfig6 --file ksplashrc --group KSplash --key Theme None`.

## Pantalla de bloqueo

Al suspender o dejar la PC sola sale el bloqueo de Plasma, que es distinto del login de SDDM. El tema
trae el suyo (`theme/lockscreen/`) con el mismo diseño del login: fondo, reloj, caja neón y foto.

- En Plasma 6 el bloqueo sale del paquete de «shell» que indica `PLASMA_DEFAULT_SHELL`, no del paquete de
  apariencia. El tema instala `com.frankf.arcadelock` en `~/.local/share/plasma/shells/` y crea el drop-in
  `~/.config/systemd/user/plasma-kwin_wayland.service.d/arcade-lock.conf`, que le da esa variable solo a
  KWin (quien lanza el bloqueo); plasmashell no la ve y sigue con su shell normal.
- Se activa en el próximo inicio de sesión. Si el bloqueo propio fallara, kscreenlocker vuelve al de KDE.
- Opción: `THEME_LOCKSCREEN` en `configs/theme.conf`. Quitarlo:
  `rm ~/.config/systemd/user/plasma-kwin_wayland.service.d/arcade-lock.conf` y volver a iniciar sesión.
- Probar sin bloquear: `/usr/lib/x86_64-linux-gnu/libexec/kscreenlocker_greet --testing --shell com.frankf.arcadelock`.

## Límites conocidos

- Probado en Debian 13 con Plasma 6.3 sobre Wayland y GPU NVIDIA. La creación de paneles en
  una instalación limpia y la pantalla de arranque no se han probado todavía en una máquina real.
- El medidor de red lee `network/all/download` y `network/all/upload` (suma de todas las interfaces).
- El zoom del dock llega hasta el alto del panel: Plasma no deja que un widget se salga de él.
- Chrome y otras apps que no son de KDE no siguen el estilo de los marcos ni de los botones.

## Deshacer

- Paneles: antes de crearlos se guarda una copia en
  `~/.local/share/arcade-tokyo/appletsrc.antes-del-tema`.
- Pantalla de arranque: `sudo bash theme/instalar_arranque.sh --quitar` (desde el repo).
- Menú de GRUB: `sudo bash theme/instalar_grub.sh --quitar`; si un tema fallara, GRUB muestra su
  menú de texto y sigue arrancando. El respaldo de `/etc/default/grub` queda en
  `/etc/default/grub.respaldo-grub-arcade`.
- Login: `sudo bash theme/instalar_login.sh --quitar <usuario>`; si SDDM no arranca, borra
  `/etc/sddm.conf.d/arcade.conf` desde una TTY (Ctrl+Alt+F3).
- Lo demás se cambia desde Preferencias del sistema (colores, iconos, cursores, estilo de
  Plasma, decoración de ventanas, guiones de KWin).
