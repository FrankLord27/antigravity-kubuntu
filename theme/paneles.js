// Script de Plasma: fondo animado, barra superior y dock en cada pantalla conectada, y en la
// primera un reloj grande y un HUD del sistema.
// aplicar.sh sustituye las marcas @...@ antes de ejecutarlo.
//
// Se puede repetir sin duplicar nada:
//   • Cuenta las pantallas conectadas ahora mismo (una en un portátil solo, dos con monitor externo).
//   • Cada pantalla recibe una sola barra y un solo dock; la que ya tiene paneles no se toca.
//   • El HUD y el reloj existen una sola vez, en la primera pantalla.
//   • Un dock de la versión 1 del tema (sin la opción «view») se rehace con el diseño actual.
var HOME = "@HOME@";
var VIDEO = "file://@VIDEO@";
var REPLACE = @REPLACE@;
var CITY = "@CITY@";
var LAT = @LAT@;
var LON = @LON@;
var DISKS = @DISKS@;
var TEMPS = @TEMPS@;
var PILLS = @PILLS@;
var MUSIC = "plasmusic-toolbar";
var KICKOFF = "org.kde.plasma.kickoff";
var COLORIZER = "luisbocanegra.panel.colorizer";
var DECK = "com.frankf.arcadedeck";
var VIDEO_PLUGIN = "luisbocanegra.smart.video.wallpaper.reborn";
var LAUNCHERS = ["applications:systemsettings.desktop", "applications:org.kde.discover.desktop",
                 "preferred://filemanager", "preferred://browser", "applications:org.kde.konsole.desktop"];

function cfg(w, group, kv) {
    w.currentConfigGroup = group;
    for (var k in kv)
        w.writeConfig(k, kv[k]);
}

function viewOf(w) {
    w.currentConfigGroup = ["General"];
    return String(w.readConfig("view", ""));
}

function wave(panel, mirrored) {
    cfg(panel.addWidget(DECK), ["General"], {view: "wave", mirrored: mirrored});
}

// Cápsulas: sin fondo de panel y cada widget en su propio recuadro flotante, con los colores del tema.
function pills(panel) {
    if (panel.widgets(COLORIZER).length === 0)
        cfg(panel.addWidget(COLORIZER), ["General"], {globalSettings: JSON.stringify(PILLS), hideWidget: true});
}

// Menú de aplicaciones y, a su derecha, el dock.
function fillDock(panel, launchers) {
    cfg(panel.addWidget(KICKOFF), ["General"], {icon: HOME + "/.local/share/icons/arcade/invader.svg"});
    cfg(panel.addWidget(DECK), ["General"], {view: "dock", launchers: launchers});
}

function shapeDock(panel) {
    panel.height = 88;
    panel.hiding = "none";
    pills(panel);
}

// Barra: menú global · (ondas y reproductor en el centro) · bandeja, reloj y apagado.
function addPanels(screen) {
    var top = new Panel;
    top.screen = screen;
    top.location = "top";
    top.height = 40;
    top.floating = true;
    top.lengthMode = "fill";
    top.addWidget("org.kde.plasma.appmenu");
    top.addWidget("org.kde.plasma.panelspacer");
    if (screenGeometry(screen).width >= 1600) {     // en pantallas estrechas no caben junto al menú global
        wave(top, false);
        cfg(top.addWidget(MUSIC), ["General"], {showWhenNoMedia: true, noMediaText: "INSERT COIN", maxSongWidthInPanel: 220});
        wave(top, true);
    }
    top.addWidget("org.kde.plasma.panelspacer");
    top.addWidget("org.kde.plasma.systemtray");
    cfg(top.addWidget("org.kde.plasma.digitalclock"), ["Appearance"],
        {autoFontAndSize: false, fontSize: 11, showDate: true, dateDisplayFormat: "BesideTime", dateFormat: "custom", customDateFormat: "ddd d MMM"});
    cfg(top.addWidget("org.kde.plasma.lock_logout"), ["General"],
        {show_lockScreen: false, show_requestLogoutScreen: false, show_requestShutDown: true});
    pills(top);

    var deck = new Panel;
    deck.screen = screen;
    deck.location = "bottom";
    deck.floating = true;
    deck.lengthMode = "fit";
    deck.alignment = "center";
    fillDock(deck, LAUNCHERS);
    shapeDock(deck);
}

// Escritorios de las pantallas conectadas. Plasma recuerda también los de monitores que ya no
// están (pantalla -1) y puede tener varios por pantalla (actividades): se toma uno por pantalla.
var ds = desktops();
var screens = {};
var hasHud = false, hasClock = false;
for (var i = 0; i < ds.length; i++) {
    // fondo animado en todos (se puede repetir sin efecto)
    ds[i].wallpaperPlugin = VIDEO_PLUGIN;
    cfg(ds[i], ["Wallpaper", VIDEO_PLUGIN, "General"], {
        VideoUrls: JSON.stringify([{filename: VIDEO, enabled: true, loop: true}]),
        FillMode: 2,
        BackgroundColor: "#1a1b26"
    });
    var own = ds[i].widgets(DECK);
    for (var j = 0; j < own.length; j++) {
        var view = viewOf(own[j]);
        if (view === "hud")
            hasHud = true;
        else if (view === "clock")
            hasClock = true;
        else
            own[j].remove();        // HUD de la versión 1
    }
    if (ds[i].screen >= 0 && screens[ds[i].screen] === undefined)
        screens[ds[i].screen] = ds[i];
}

var old = panels();
var panelsOn = {};      // pantalla -> cuántos paneles tiene
var themed = false;     // ¿hay ya algún dock arcade?
for (var i = 0; i < old.length; i++) {
    panelsOn[old[i].screen] = (panelsOn[old[i].screen] || 0) + 1;
    var docks = old[i].widgets(DECK);
    for (var j = 0; j < docks.length; j++)
        if (viewOf(docks[j]) === "dock")
            themed = true;
}
// Se conservan las apps que ya estuvieran ancladas en el primer dock o gestor de tareas.
if (!themed) {
    for (var i = 0; i < old.length; i++) {
        var bars = old[i].widgets(DECK).concat(old[i].widgets("org.kde.plasma.icontasks"));
        var pinned = [];
        if (bars.length > 0) {
            bars[0].currentConfigGroup = ["General"];
            pinned = String(bars[0].readConfig("launchers", "")).split(",").filter(function (l) { return l !== ""; });
        }
        if (pinned.length > 0) {
            LAUNCHERS = pinned;
            break;
        }
    }
}

// Paneles del tema creados antes de las cápsulas: se actualizan una sola vez.
if (themed)
    for (var i = 0; i < old.length; i++) {
        if (old[i].widgets(COLORIZER).length > 0)
            continue;
        if (old[i].location === "top" && old[i].widgets("org.kde.plasma.appmenu").length > 0) {
            old[i].widgets(KICKOFF).forEach(function (w) { w.remove(); });      // pasa al dock
            pills(old[i]);
        }
        else if (old[i].widgets(DECK).some(function (w) { return viewOf(w) === "dock"; })) {
            // el orden no se puede cambiar por script: se rehace el dock con sus mismos lanzadores
            var dock = old[i].widgets(DECK)[0];
            dock.currentConfigGroup = ["General"];
            var kept = String(dock.readConfig("launchers", "")).split(",").filter(function (l) { return l !== ""; });
            old[i].widgets(KICKOFF).concat([dock]).forEach(function (w) { w.remove(); });
            fillDock(old[i], kept.length > 0 ? kept : LAUNCHERS);
            shapeDock(old[i]);
        }
    }

var created = 0;
var count = 0;
var first = null;
for (var s in screens) {
    var n = Number(s);
    count++;
    if (first === null || n < first)
        first = n;
    // Primera vez: se crean en todas. Después: solo en una pantalla nueva que no tenga ningún panel.
    if (!themed || !panelsOn[n]) {
        addPanels(n);
        created++;
    }
}

// aplicar.sh los coloca con el id y el tamaño de pantalla que se imprimen aquí.
if (first !== null) {
    var g = screenGeometry(first);
    if (!hasHud && g.width >= 1600) {
        var hud = screens[first].addWidget(DECK, 0, 0, 420, 700);
        cfg(hud, ["General"], {view: "hud", disks: DISKS, temps: TEMPS});
        print("HUD=" + hud.id + " " + screens[first].id + " " + g.width + " " + g.height + "\n");
    }
    if (!hasClock) {
        var big = screens[first].addWidget(DECK, 0, 0, 860, 260);
        cfg(big, ["General"], {view: "clock", city: CITY, latitude: LAT, longitude: LON});
        print("RELOJ=" + big.id + " " + screens[first].id + " " + g.width + " " + g.height + "\n");
    }
}

// Los paneles que había antes del tema se quitan solo en la primera instalación, y al final:
// si algo falla antes, el escritorio no se queda sin ninguno.
if (!themed && REPLACE)
    for (var i = 0; i < old.length; i++)
        old[i].remove();

print("PANELES=" + (created > 0 ? "creados" : "ya-instalados") + " PANTALLAS=" + count + " NUEVAS=" + created + "\n");
