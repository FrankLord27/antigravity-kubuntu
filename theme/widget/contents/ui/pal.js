.pragma library
var bg = "#1a1b26", fg = "#c0caf5", mute = "#565f89", off = "#2a2e42", well = "#16161e", lip = "#3b3f5c";
var cyan = "#7dcfff", purple = "#bb9af7", green = "#9ece6a", yellow = "#e0af68", pink = "#f7768e", orange = "#ff9e64", blue = "#7aa2f7";
var neon = [pink, yellow, purple, green, orange, cyan, blue];
function num(v) { var n = Number(v); return isNaN(n) ? 0 : n; }
function heat(p) { return p < 60 ? green : (p < 85 ? yellow : pink); }
var ship = ["0000001000000", "0000011100000", "0000011100000", "0100111110010", "0101111111010", "1111101011111", "1111111111111", "1011011101101", "1010011100101"];
// código WMO de open-meteo -> [icono, texto, color]
function weather(code, isDay) {
    if (code === 0) return isDay ? ["sun", "DESPEJADO", yellow] : ["moon", "DESPEJADO", fg];
    if (code <= 2) return isDay ? ["sun", "POCAS NUBES", yellow] : ["moon", "POCAS NUBES", fg];
    if (code === 3) return ["cloud", "NUBLADO", fg];
    if (code <= 48) return ["fog", "NIEBLA", mute];
    if (code <= 67) return ["rain", "LLUVIA", cyan];
    if (code <= 77) return ["cloud", "NIEVE", fg];
    if (code <= 82) return ["rain", "AGUACERO", cyan];
    return ["storm", "TORMENTA", pink];
}
// lectura de un sensor; NaN si todavía no hay dato
function real(v) { return v === undefined || v === null || v === "" ? NaN : Number(v); }
function heatC(t) { return isNaN(t) ? mute : (t < 60 ? green : (t < 80 ? yellow : pink)); }
function pct(used, total) { return num(total) > 0 ? num(used) / num(total) * 100 : 0; }
function gb(v) { return Math.round(num(v) / 1073741824); }
function gb1(v) { return (num(v) / 1073741824).toFixed(1); }
