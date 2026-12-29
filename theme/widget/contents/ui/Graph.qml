import QtQuick
import org.kde.ksysguard.sensors as Sensors
import "pal.js" as Pal

// Uso en porcentaje con su historial del último minuto: nombre, detalle, valor grande y gráfica.
Item {
    id: graph
    property string label
    property string sensorId
    property string sub
    property real temp: NaN
    property color accent: Pal.cyan
    readonly property real value: Pal.num(sensor.value)
    readonly property int cols: 60
    property var hist: []
    height: 92

    Sensors.Sensor { id: sensor; sensorId: graph.sensorId; updateRateLimit: 1000 }
    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: {
            const h = graph.hist.slice(1 - graph.cols);
            h.push(graph.value);
            graph.hist = h;
        }
    }

    PixText { text: graph.label; color: graph.accent }
    PixText { x: 56; text: graph.sub; color: Pal.mute }
    PixText {
        anchors.right: parent.right
        text: isNaN(graph.temp) ? "" : Math.round(graph.temp) + "°C"
        color: Pal.heatC(graph.temp)
    }

    Rectangle {
        id: area
        y: 20
        width: parent.width
        height: 72
        color: Pal.well
        Repeater { // líneas de 25, 50 y 75 %
            model: 3
            Rectangle { y: Math.round(area.height * (index + 1) / 4); width: area.width; height: 1; color: Pal.off }
        }
        Repeater {
            model: graph.cols
            Item {
                readonly property real v: graph.hist[index - (graph.cols - graph.hist.length)] ?? -1
                x: index * area.width / graph.cols
                width: area.width / graph.cols - 1
                height: area.height
                visible: v >= 0
                Rectangle {
                    id: bar
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(2, Math.round(parent.v / 100 * area.height))
                    color: graph.accent
                    opacity: 0.35
                }
                Rectangle { anchors.top: bar.top; width: parent.width; height: 2; color: graph.accent }
            }
        }
        PixText { x: 8; y: 8; text: Math.round(graph.value) + "%"; font.pixelSize: 20; style: Text.Outline; styleColor: Pal.bg }
    }
}
