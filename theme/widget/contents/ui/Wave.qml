import QtQuick
import "pal.js" as Pal

// Onda de audio para la barra. Usa los datos del servicio arcade-cava (HTTP local).
Item {
    id: wave
    property bool mirrored: false
    property var bars: []
    property bool busy: false
    property bool quiet: true
    implicitWidth: 170

    function poll() {
        if (busy)
            return;
        busy = true;
        const x = new XMLHttpRequest();
        x.timeout = 1000;
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE)
                return;
            wave.busy = false;
            const a = x.status === 200 ? x.responseText.split(";").map(Number) : [];
            const silent = !a.some(v => v > 0);
            if (silent && wave.quiet && wave.bars.length)
                return;     // ya está dibujada plana
            wave.quiet = silent;
            wave.bars = a;
            canvas.requestPaint();
        };
        x.open("GET", "http://127.0.0.1:47821/");
        x.send();
    }
    // en silencio se consulta poco para no gastar CPU
    Timer { interval: wave.quiet ? 500 : 50; running: true; repeat: true; onTriggered: wave.poll() }

    Canvas {
        id: canvas
        anchors.fill: parent
        anchors.margins: 8     // queda dentro de su cápsula
        transform: Scale { origin.x: canvas.width / 2; xScale: wave.mirrored ? -1 : 1 }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const g = getContext("2d");
            g.clearRect(0, 0, width, height);
            const n = wave.bars.length || 2;
            const step = width / (n - 1);
            const y = i => height - 1 - Math.min(15, wave.bars[i] || 0) / 15 * (height - 3);
            const paint = g.createLinearGradient(0, 0, width, 0);
            paint.addColorStop(0, Pal.cyan);
            paint.addColorStop(1, Pal.purple);
            g.beginPath();
            g.moveTo(0, y(0));
            for (let i = 1; i < n; i++) {   // curva suave por los puntos medios
                const px = (i - 1) * step;
                g.quadraticCurveTo(px, y(i - 1), px + step / 2, (y(i - 1) + y(i)) / 2);
            }
            g.lineTo(width, y(n - 1));
            g.strokeStyle = paint;
            g.lineWidth = 2;
            g.stroke();
            g.lineTo(width, height);
            g.lineTo(0, height);
            g.closePath();
            g.globalAlpha = 0.35;
            g.fillStyle = paint;
            g.fill();
            g.globalAlpha = 1;
        }
    }
}
