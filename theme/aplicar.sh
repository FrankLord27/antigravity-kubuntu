#!/usr/bin/env bash
# =============================================================================
#  Tema «Arcade Tokyo» — parte de usuario (se ejecuta SIN sudo, como tu usuario).
#
#    aplicar.sh archivos   Descarga, genera e instala los archivos del tema en tu carpeta
#                          personal. No necesita que Plasma esté abierto.
#    aplicar.sh sesion     Activa el tema y crea los paneles. Necesita una sesión de Plasma.
#    aplicar.sh todo       Las dos cosas (por defecto).
#
#  Se puede repetir: lo ya hecho se salta o se sobrescribe con el mismo resultado.
#  Lo llama modules/14-theme.sh; la configuración está en tema.conf (copia de configs/theme.conf).
# =============================================================================
set -uo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
export ARCADE_HOME="$DATA/arcade-tokyo"
CACHE="$ARCADE_HOME/cache"
VIDEO="$ARCADE_HOME/fondo.mp4"
FAILED=0

# shellcheck disable=SC1091
if [[ -f "$SRC/tema.conf" ]]; then source "$SRC/tema.conf"
elif [[ -f "$SRC/../configs/theme.conf" ]]; then source "$SRC/../configs/theme.conf"
else echo "No encuentro tema.conf"; exit 1; fi

ok()   { printf '  \e[32m✔\e[0m %s\n' "$*"; }
warn() { printf '  \e[33m!\e[0m %s\n' "$*"; }
# step "descripción" comando...  → ejecuta, informa y sigue aunque falle
step() {
    local desc="$1"; shift
    local out
    if out=$("$@" 2>&1); then ok "$desc"
    else warn "$desc — FALLÓ"; printf '%s\n' "$out" | tail -4 | sed 's/^/      /'; FAILED=$((FAILED + 1)); fi
}
py() { python3 -I "$@"; }  # -I: no carga módulos desde la carpeta actual

# descarga <url> <sha256> <destino>: solo se queda con el archivo si la suma coincide
download() {
    local url="$1" sha="$2" dest="$3" tmp
    [[ -f "$dest" ]] && echo "$sha  $dest" | sha256sum -c --quiet 2>/dev/null && return 0
    tmp="$(mktemp)"
    curl -fsSL --max-time 180 -o "$tmp" "$url" || { rm -f "$tmp"; echo "no se pudo descargar $url"; return 1; }
    echo "$sha  $tmp" | sha256sum -c --quiet || { rm -f "$tmp"; echo "suma SHA-256 distinta en $url"; return 1; }
    mkdir -p "$(dirname "$dest")" && mv "$tmp" "$dest"
}

# clona <repo> <ref> <carpeta> en una revisión exacta (tag o SHA)
clone_at() {
    local repo="$1" ref="$2" dir="$3"
    if [[ ! -d "$dir/.git" ]]; then rm -rf "$dir"; git init -q "$dir" && git -C "$dir" remote add origin "$repo" || return 1; fi
    git -C "$dir" fetch -q --depth 1 origin "$ref" && git -C "$dir" checkout -q FETCH_HEAD
}

kpackage() { # kpackage <tipo> <carpeta>: instala o actualiza
    kpackagetool6 -t "$1" -u "$2" >/dev/null 2>&1 || kpackagetool6 -t "$1" -i "$2"
}

# Pantalla de bloqueo (al suspender o dejar la PC sola). En Plasma 6 sale del paquete de «shell»
# que indica PLASMA_DEFAULT_SHELL, no del paquete de apariencia. Esa variable se le da solo a KWin
# (quien lanza el bloqueo) con un drop-in de systemd: así plasmashell sigue con su shell normal.
# Si el bloqueo propio fallara, kscreenlocker vuelve solo al de KDE. Se activa en el próximo inicio de sesión.
_lockscreen() {
    local dest="$DATA/plasma/shells/com.frankf.arcadelock" dropin="$CONFIG/systemd/user/plasma-kwin_wayland.service.d"
    if [[ "${THEME_LOCKSCREEN:-true}" != true ]]; then
        rm -rf "$dest" "$dropin/arcade-lock.conf"; systemctl --user daemon-reload; return 0
    fi
    rm -rf "$dest"; mkdir -p "$dest" "$dropin" || return 1
    cp -r "$SRC/lockscreen/." "$dest/" || return 1
    ffmpeg -v error -y -ss 12 -i "$VIDEO" -frames:v 1 "$dest/contents/lockscreen/fondo.png" || return 1
    printf '[Service]\nEnvironment=PLASMA_DEFAULT_SHELL=com.frankf.arcadelock\n' > "$dropin/arcade-lock.conf" || return 1
    systemctl --user daemon-reload
}

# ─── FASE 1: ARCHIVOS ────────────────────────────────────────────────────────
_fonts() {
    download "$THEME_FONT_PIXEL_URL" "$THEME_FONT_PIXEL_SHA256" "$DATA/fonts/PressStart2P-Regular.ttf" || return 1
    download "$THEME_FONT_TERM_URL" "$THEME_FONT_TERM_SHA256" "$CACHE/DepartureMono.zip" || return 1
    unzip -o -q "$CACHE/DepartureMono.zip" DepartureMonoNerdFont-Regular.otf DepartureMonoNerdFontMono-Regular.otf -d "$DATA/fonts" || return 1
    fc-cache -f
}

_video() {
    [[ -s "$VIDEO" ]] && return 0
    (cd "$ARCADE_HOME" && py "$SRC/gen/video.py" "$VIDEO.tmp.mp4") && mv "$VIDEO.tmp.mp4" "$VIDEO"
}

# Carpetas de Candy; todo lo demás se hereda de Papirus (paquete papirus-icon-theme).
_icons() {
    [[ -d /usr/share/icons/Papirus-Dark ]] || { echo "falta el paquete papirus-icon-theme"; return 1; }
    clone_at "$THEME_CANDY_REPO" "$THEME_CANDY_REF" "$CACHE/candy" || return 1
    py "$SRC/gen/iconos.py" "$CACHE/candy" "$DATA/icons/arcade-icons"
}

_invader_icon() { # icono del menú de aplicaciones
    mkdir -p "$DATA/icons/arcade"
    py - "$DATA/icons/arcade/invader.svg" <<'EOF'
import sys
rows = ("00100000100", "00010001000", "00111111100", "01101110110", "11111111111", "10111111101", "10100000101", "00011011000")
r = "".join(f'<rect x="{c + 0.5}" y="{y + 2}" width="1" height="1"/>' for y, row in enumerate(rows) for c, v in enumerate(row) if v == "1")
open(sys.argv[1], "w").write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 12 12" shape-rendering="crispEdges" fill="#bb9af7">{r}</svg>')
EOF
}

_cursors() {
    py "$SRC/gen/cursores.py" || return 1
    # Plasma busca los cursores del usuario en ~/.icons
    mkdir -p "$HOME/.icons" && ln -sfn "$DATA/icons/ArcadePixel" "$HOME/.icons/ArcadePixel"
}

_video_plugin() {
    clone_at "$THEME_VIDEO_PLUGIN_REPO" "$THEME_VIDEO_PLUGIN_REF" "$CACHE/video-wallpaper" || return 1
    kpackage Plasma/Wallpaper "$CACHE/video-wallpaper/package"
}

_music_widget() {
    download "$THEME_MUSIC_URL" "$THEME_MUSIC_SHA256" "$CACHE/plasmusic.plasmoid" || return 1
    kpackage Plasma/Applet "$CACHE/plasmusic.plasmoid"
}

_pills_widget() {
    download "$THEME_PILLS_URL" "$THEME_PILLS_SHA256" "$CACHE/panel-colorizer.plasmoid" || return 1
    kpackage Plasma/Applet "$CACHE/panel-colorizer.plasmoid"
}

_wipe_effect() {
    local dir="$CACHE/pixel-wipe"
    download "$THEME_WIPE_URL" "$THEME_WIPE_SHA256" "$CACHE/pixel-wipe.tar.gz" || return 1
    rm -rf "$dir"; mkdir -p "$dir" && tar xzf "$CACHE/pixel-wipe.tar.gz" -C "$dir" || return 1
    kpackage KWin/Effect "$dir"
}

_units() {
    mkdir -p "$CONFIG/systemd/user"
    cat > "$CONFIG/systemd/user/arcade-cava.service" <<'EOF'
[Unit]
Description=Visualizador de audio para Arcade Deck (cava por HTTP local)
After=pipewire.service

[Service]
ExecStart=/usr/bin/python3 -I %h/.local/share/arcade-tokyo/arcade_cava.py
Restart=on-failure
RestartSec=5

[Install]
WantedBy=default.target
EOF
    cat > "$CONFIG/systemd/user/arcade-sound@.service" <<'EOF'
[Unit]
Description=Sonido arcade: %i

[Service]
Type=oneshot
ExecStart=/usr/bin/pw-play --volume 0.6 %h/.local/share/sounds/arcade/wav/%i.wav
LogLevelMax=warning
EOF
}

_konsole() {
    local dir="$DATA/konsole" profile name
    mkdir -p "$dir"
    # se reutiliza el perfil predeterminado si existe; si no, se crea uno
    name="$(kreadconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile 2>/dev/null)"
    if [[ -z "$name" || ! -f "$dir/$name" ]]; then
        name="Arcade Tokyo.profile"
        [[ -f "$dir/$name" ]] || printf '[General]\nName=Arcade Tokyo\nParent=FALLBACK/\n' > "$dir/$name"
        kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile "$name"
    fi
    profile="$dir/$name"
    kwriteconfig6 --file "$profile" --group Appearance --key ColorScheme TokyoNightArcade
    # Departure Mono trae los símbolos Nerd Font que usa el prompt de Powerlevel10k
    kwriteconfig6 --file "$profile" --group Appearance --key Font "DepartureMono Nerd Font,12.5,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    kwriteconfig6 --file "$profile" --group General --key TerminalMargin 12
    kwriteconfig6 --file "$profile" --group "Cursor Options" --key CursorShape 0
    kwriteconfig6 --file "$profile" --group "Cursor Options" --key UseCustomCursorColor true
    kwriteconfig6 --file "$profile" --group "Cursor Options" --key CustomCursorColor "125,207,255"
    kwriteconfig6 --file "$profile" --group "Terminal Features" --key BlinkingCursorEnabled true
}

# Quita las dos barras de botones de Konsole: sus funciones ya están en el menú de la barra superior.
# Konsole lleva la interfaz incrustada, así que se baja la de su misma versión y se guarda sin las barras.
_konsole_toolbars() {
    local ver f dest="$DATA/kxmlgui5/konsole"
    # dpkg-query no necesita pantalla (konsole --version puede fallar desde una TTY o por SSH)
    ver="$(dpkg-query -W -f='${Version}' konsole 2>/dev/null | sed -E 's/^[0-9]+://; s/[-+~].*//')"
    [[ -n "$ver" ]] || return 1
    mkdir -p "$dest" "$CACHE/konsole-$ver"
    for f in konsoleui.rc sessionui.rc; do
        if [[ ! -s "$CACHE/konsole-$ver/$f" ]]; then  # a un temporal: una descarga cortada no deja un archivo a medias
            curl -fsSL --max-time 30 -o "$CACHE/konsole-$ver/$f.tmp" "https://raw.githubusercontent.com/KDE/konsole/v$ver/desktop/$f" \
                && mv "$CACHE/konsole-$ver/$f.tmp" "$CACHE/konsole-$ver/$f" || { rm -f "$CACHE/konsole-$ver/$f.tmp"; return 1; }
        fi
        py - "$CACHE/konsole-$ver/$f" "$dest/$f" <<'EOF' || return 1
import re, sys
text = open(sys.argv[1]).read()
new, n = re.subn(r"[ \t]*<ToolBar name=\"\w+\">.*?</ToolBar>\n", "", text, flags=re.S)
if n != 1 or "<gui " not in text:
    sys.exit("formato inesperado en " + sys.argv[1])
open(sys.argv[2], "w").write(new)
EOF
    done
}

_zshrc() { # cartel con el estado del equipo al abrir Konsole; va en la primera línea, antes del instant prompt de p10k
    local rc="$HOME/.zshrc"
    [[ -f "$rc" ]] || { echo "no existe ~/.zshrc: ejecuta antes el módulo 7 (zsh)"; return 1; }
    grep -q "banner.zsh" "$rc" && return 0   # ya está (también vale una instalación anterior)
    sed -i --follow-symlinks '1i [[ -o interactive \&\& -n $KONSOLE_VERSION \&\& -r ~/.local/share/arcade-tokyo/banner.zsh ]] \&\& source ~/.local/share/arcade-tokyo/banner.zsh' "$rc"
}

phase_files() {
    echo "Tema Arcade Tokyo — archivos"
    mkdir -p "$ARCADE_HOME" "$CACHE"
    step "Copiar cartel de terminal y servidor del visualizador" cp "$SRC/banner.zsh" "$SRC/arcade_cava.py" "$ARCADE_HOME/"
    step "Fuentes pixel (Press Start 2P, Departure Mono)" _fonts
    step "Fondo animado (se genera aquí; tarda alrededor de un minuto)" _video
    step "Esquemas de color Tokyo Night" py "$SRC/gen/colores.py"
    step "Iconos Arcade (Candy + Papirus)" _icons
    step "Icono del menú" _invader_icon
    step "Cursores pixel art" _cursors
    step "Estilo de Plasma (marcos neón)" py "$SRC/gen/tema_plasma.py"
    step "Decoración de ventanas" py "$SRC/gen/ventanas.py"
    step "Sonidos chiptune" py "$SRC/gen/sonidos.py"
    step "Plugin de fondo de video" _video_plugin
    step "Reproductor de música para la barra (PlasMusic)" _music_widget
    step "Cápsulas para los paneles (Panel Colorizer)" _pills_widget
    step "Animación de ventanas Pixel Wipe" _wipe_effect
    step "Widget Arcade Deck" kpackage Plasma/Applet "$SRC/widget"
    step "Script de sonidos de ventanas" kpackage KWin/Script "$SRC/kwin-sonidos"
    step "Pantalla de carga arcade" kpackage Plasma/LookAndFeel "$SRC/splash"
    step "Pantalla de bloqueo arcade" _lockscreen
    step "Servicios de usuario" _units
    step "Perfil de Konsole" _konsole
    step "Konsole sin barras de botones" _konsole_toolbars
    step "Cartel en ~/.zshrc" _zshrc
}

# ─── FASE 2: SESIÓN ──────────────────────────────────────────────────────────
_kwin() {
    local kv
    for kv in kwin6_effect_pixel_wipeEnabled=true glideEnabled=false fallapartEnabled=false scaleEnabled=false \
              wobblywindowsEnabled=true magiclampEnabled=true squashEnabled=false translucencyEnabled=true \
              "arcadesonidosEnabled=${THEME_WINDOW_SOUNDS:-true}"; do
        kwriteconfig6 --file kwinrc --group Plugins --key "${kv%=*}" "${kv#*=}" || return 1
    done
    # Cubo para cambiar de escritorio (Meta+C): necesita al menos 3 escritorios virtuales
    if [[ -d /usr/share/kwin/effects/cube ]]; then
        kwriteconfig6 --file kwinrc --group Plugins --key cubeEnabled true
        while (( $(qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count) < 4 )); do
            qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.createDesktop 99 "" || break
        done
    fi
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__ArcadeTokyo
    kwriteconfig6 --file kdeglobals --group WM --key activeFont "Press Start 2P,7,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    kwriteconfig6 --file kdeglobals --group Sounds --key Theme arcade
    qdbus6 org.kde.KWin /KWin reconfigure || return 1
    # un efecto recién instalado o recién desactivado no siempre cambia con reconfigure
    for kv in glide fallapart; do qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect "$kv"; done
    [[ -d /usr/share/kwin/effects/cube ]] && qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect cube
    qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect translucency
    qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect kwin6_effect_pixel_wipe >/dev/null
}

_icon_theme() {
    local tool
    tool="$(find /usr/lib /usr/libexec -name plasma-changeicons 2>/dev/null | head -1)"
    [[ -n "$tool" ]] || { echo "no encuentro plasma-changeicons"; return 1; }
    "$tool" arcade-icons
}

_services() {
    systemctl --user daemon-reload || return 1
    if [[ "${THEME_AUDIO_VISUALIZER:-true}" == true ]]; then systemctl --user enable --now arcade-cava.service
    else systemctl --user disable --now arcade-cava.service 2>/dev/null; true; fi
}

_panels() {
    local rc="$CONFIG/plasma-org.kde.plasma.desktop-appletsrc" script out sensors disks temps pills id desk w h moves=() key geo
    # una sola copia: la del escritorio tal como estaba antes del tema
    [[ -f "$rc" && ! -f "$ARCADE_HOME/appletsrc.antes-del-tema" ]] && cp "$rc" "$ARCADE_HOME/appletsrc.antes-del-tema"
    [[ "$THEME_LAT" =~ ^-?[0-9]+(\.[0-9]+)?$ && "$THEME_LON" =~ ^-?[0-9]+(\.[0-9]+)?$ ]] || { echo "THEME_LAT/THEME_LON deben ser números"; return 1; }
    local city="${THEME_CITY//[^[:alnum:] .,-]/}"   # va dentro de una cadena de JavaScript
    esc() { printf '%s' "$1" | sed 's/[&|\\]/\\&/g'; }   # caracteres especiales del reemplazo de sed
    sensors="$(py "$SRC/gen/sensores.py")" || return 1
    disks="$(py -c 'import json,sys; print(json.dumps(json.loads(sys.argv[1])["disks"]))' "$sensors")" || return 1
    temps="$(py -c 'import json,sys; print(json.dumps(json.loads(sys.argv[1])["temps"]))' "$sensors")" || return 1
    # Preajuste «Carbon» de Panel Colorizer, que usa los colores del sistema. El margen
    # ensancha cada cápsula 4 px por lado para que el texto no toque el borde.
    pills="$(py - "$DATA/plasma/plasmoids/luisbocanegra.panel.colorizer/contents/ui/presets/Carbon/settings.json" <<'EOF'
import json, sys
cfg = json.load(open(sys.argv[1]))["globalSettings"]
pill = cfg["widgets"]["normal"]
pill["spacing"] = 12
pill["margin"]["side"].update(left=4, right=4)
print(json.dumps(cfg))
EOF
)" || return 1
    script="$(sed -e "s|@PILLS@|$(esc "$pills")|g" -e "s|@DISKS@|$(esc "$disks")|g" -e "s|@TEMPS@|$(esc "$temps")|g" -e "s|@HOME@|$(esc "$HOME")|g" -e "s|@VIDEO@|$(esc "$VIDEO")|g" -e "s|@CITY@|$(esc "$city")|g" \
                  -e "s|@LAT@|$THEME_LAT|g" -e "s|@LON@|$THEME_LON|g" \
                  -e "s|@REPLACE@|$([[ "${THEME_REPLACE_PANELS:-true}" == true ]] && echo true || echo false)|g" "$SRC/paneles.js")"
    out="$(qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$script")" || { echo "$out"; return 1; }
    echo "$out"
    # evaluateScript devuelve los errores del script como texto y con código 0
    grep -q '^PANELES=' <<<"$out" || { echo "paneles.js no terminó"; return 1; }
    # El script no puede elegir la posición: se corrige en el archivo con el shell parado.
    # HUD arriba a la derecha; reloj centrado arriba (o en el hueco que deja el HUD si se tocarían).
    read -r _ desk w h < <(sed -nE 's/^(HUD|RELOJ)=//p' <<<"$out") || return 0   # no se añadió ninguno
    id="$(sed -nE 's/^HUD=([0-9]+) .*/\1/p' <<<"$out")"
    [[ -n "$id" ]] && moves+=("$id:$((w - 432 - 16)),16,432,608")
    id="$(sed -nE 's/^RELOJ=([0-9]+) .*/\1/p' <<<"$out")"
    [[ -n "$id" ]] && moves+=("$id:$(( w >= 1600 && w < 1756 ? (w - 448 - 860) / 2 : (w - 860) / 2 )),$((h / 9)),860,260")
    systemctl --user stop plasma-plasmashell.service || { echo "no se pudo parar plasmashell: los widgets quedan arriba a la izquierda"; return 0; }
    sleep 2
    # Plasma guarda la posición con retraso: se escribe siempre, esté ya o no la suya.
    for key in "ItemGeometries-${w}x${h}" ItemGeometriesHorizontal; do
        geo="$(kreadconfig6 --file "$rc" --group Containments --group "$desk" --key "$key")"
        for id in "${moves[@]}"; do
            geo="$(sed -E "s/Applet-${id%%:*}:[^;]*;//g" <<<"$geo")Applet-$id,0;"
        done
        kwriteconfig6 --file "$rc" --group Containments --group "$desk" --key "$key" "$geo"
    done
    systemctl --user start plasma-plasmashell.service   # siempre se vuelve a arrancar, falle o no el cambio
}

# Pantalla que sale tras escribir la clave en el login (la de KDE por defecto o la arcade).
_splash() {
    if [[ "${THEME_LOAD_SPLASH:-true}" == true ]]; then
        kwriteconfig6 --file ksplashrc --group KSplash --key Theme com.frankf.arcadesplash
    else
        kwriteconfig6 --file ksplashrc --group KSplash --key Theme org.kde.breeze.desktop
    fi
}

phase_session() {
    echo "Tema Arcade Tokyo — sesión"
    if ! qdbus6 org.kde.plasmashell /PlasmaShell >/dev/null 2>&1; then
        warn "No hay una sesión de Plasma abierta: esta parte se aplicará al iniciar sesión."
        exit 3   # código propio: el módulo deja un arranque automático
    fi
    step "Colores Tokyo Night Arcade" plasma-apply-colorscheme TokyoNightArcade
    step "Iconos Arcade" _icon_theme
    step "Cursor Arcade Pixel" plasma-apply-cursortheme ArcadePixel
    step "Estilo de Plasma Arcade Tokyo" plasma-apply-desktoptheme ArcadeTokyo
    step "Pantalla de carga al iniciar sesión" _splash
    step "Efectos, decoración y sonidos de ventanas" _kwin
    step "Servicio del visualizador de audio" _services
    step "Fondo animado, paneles, reloj y HUD" _panels
}

case "${1:-todo}" in
    archivos) phase_files ;;
    sesion)   phase_session ;;
    todo)     phase_files; phase_session ;;
    *) echo "Uso: aplicar.sh [archivos|sesion|todo]"; exit 2 ;;
esac
(( FAILED == 0 )) || { warn "$FAILED paso(s) con error"; exit 1; }
