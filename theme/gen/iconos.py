"""Crea el tema «arcade-icons»: todas las carpetas iguales (turquesa rellena de Candy, cada una
con su símbolo). Los programas y todo lo demás se heredan de Papirus.

Uso: iconos.py <repo de candy-icons> <carpeta de destino>
"""
import re
import shutil
import sys
from pathlib import Path

DARK, LIGHT = "#50c9c3", "#96deda"      # degradado de folder.svg
COLORS = {"black", "blue", "brown", "cyan", "green", "grey", "magenta", "orange", "red", "violet", "yellow"}
COLOR = r"#[0-9a-fA-F]{6}|rgb\([^)]*\)"
NEUTRAL = {"#ffffff", "#000000", "rgb(255,255,255)", "rgb(0,0,0)"}     # símbolo y sombra
MONITOR = ('<path d="M26 27h15a1.5 1.5 0 0 1 1.5 1.5v8.5a1.5 1.5 0 0 1-1.5 1.5h-15a1.5 1.5 0 0 1-1.5-1.5v-8.5'
           'a1.5 1.5 0 0 1 1.5-1.5zM33.5 38.5v3.5M29.500 42h8" fill="none" stroke="#ffffff" '
           'stroke-width="1.8" stroke-linecap="round"/>')
ALIASES = {     # nombre que piden Dolphin y Plasma -> carpeta que se usa
    "folder-home": "user-home",
    "document-open-recent": "folder-recent",
    "folder-open-recent": "folder-recent",
    "user-trash": "folder-trash",
    "user-trash-full": "folder-trash",
    "drive-harddisk": "folder-database",
    "drive-harddisk-root": "folder-database",
    "org.kde.dolphin": "folder",
    "system-file-manager": "folder",
}


def neutral(color):
    return color.lower().replace(" ", "") in NEUTRAL


def turquoise(svg):
    def stop(match):
        offset = re.search(r'offset="([\d.]+)(%?)"', match[0])
        at = float(offset[1]) / (100 if offset[2] else 1) if offset else 0
        return re.sub(COLOR, lambda c: c[0] if neutral(c[0]) else (LIGHT if at > 0.5 else DARK), match[0])

    svg = re.sub(r"<stop\b[^>]*>", stop, svg)
    return re.sub(rf'(fill(?::|="))({COLOR})', lambda m: m[0] if neutral(m[2]) else m[1] + DARK, svg)


def main():
    source, dest = Path(sys.argv[1]) / "places/48", Path(sys.argv[2])
    shutil.rmtree(dest, ignore_errors=True)
    out = dest / "places/scalable"
    out.mkdir(parents=True)
    for file in source.glob("*.svg"):
        name = file.stem
        if name.startswith("start-here"):       # el icono del menú lo pone el tema
            continue
        svg = file.read_text()
        # folder-red y compañía se eligen a mano en Dolphin: conservan su color
        (out / file.name).write_text(svg if name.removeprefix("folder-") in COLORS else turquoise(svg))
    desktop = (out / "folder.svg").read_text().replace("</svg>", MONITOR + "</svg>")
    for name in ("user-desktop", "folder-desktop", "desktop"):
        (out / f"{name}.svg").write_text(desktop)
    for name, target in ALIASES.items():
        shutil.copyfile(out / f"{target}.svg", out / f"{name}.svg")
    (dest / "index.theme").write_text(
        "[Icon Theme]\nName=Arcade Icons\nComment=Carpetas de Candy y programas de Papirus\n"
        "Inherits=Papirus-Dark,breeze-dark,hicolor\nDirectories=places/scalable\n\n"
        "[places/scalable]\nSize=48\nMinSize=8\nMaxSize=512\nContext=Places\nType=Scalable\n")


main()
