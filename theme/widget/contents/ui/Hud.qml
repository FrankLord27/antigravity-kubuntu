import QtQuick
import org.kde.ksysguard.sensors as Sensors
import "pal.js" as Pal

// HUD de escritorio: gráficas de CPU y GPU, memoria, temperatura de cada componente y discos.
// «disks» y «temps» son listas "sensor|nombre" que rellena aplicar.sh con lo que hay en el equipo.
Item {
    id: hud
    property var disks: []
    property var temps: []
    implicitWidth: 420
    implicitHeight: body.height + 36

    Sensors.Sensor { id: cpuTemp; sensorId: "cpu/all/averageTemperature"; updateRateLimit: 2000 }
    Sensors.Sensor { id: gpuTemp; sensorId: "gpu/gpu0/temperature"; updateRateLimit: 2000 }
    Sensors.Sensor { id: vramUsed; sensorId: "gpu/gpu0/usedVram"; updateRateLimit: 2000 }
    Sensors.Sensor { id: vramTotal; sensorId: "gpu/gpu0/totalVram"; updateRateLimit: 2000 }
    Sensors.Sensor { id: ramUsed; sensorId: "memory/physical/used"; updateRateLimit: 2000 }
    Sensors.Sensor { id: ramTotal; sensorId: "memory/physical/total"; updateRateLimit: 2000 }

    component Title: PixText { color: Pal.purple; topPadding: 6 }

    Rectangle { id: frame; width: parent.width; height: hud.implicitHeight; color: Pal.bg; opacity: 0.92 }
    Rectangle { anchors.fill: frame; color: "transparent"; border.width: 2; border.color: Pal.cyan }
    Rectangle { anchors.fill: frame; anchors.margins: 4; color: "transparent"; border.width: 1; border.color: Pal.purple }

    Column {
        id: body
        x: 18; y: 18
        width: parent.width - 36
        spacing: 10

        Graph {
            width: parent.width
            label: "CPU"; accent: Pal.cyan
            sensorId: "cpu/all/usage"
            temp: Pal.real(cpuTemp.value)
        }
        Graph {
            width: parent.width
            label: "GPU"; accent: Pal.green
            sensorId: "gpu/gpu0/usage"
            temp: Pal.real(gpuTemp.value)
            sub: Pal.num(vramTotal.value) > 0 ? "VRAM " + Pal.gb1(vramUsed.value) + "/" + Pal.gb(vramTotal.value) + "G" : ""
        }

        Title { text: "MEMORIA" }
        Gauge {
            width: parent.width
            label: "RAM"
            value: Pal.pct(ramUsed.value, ramTotal.value)
            tint: Pal.heat(value)
            text: Pal.gb1(ramUsed.value) + "/" + Pal.gb(ramTotal.value) + "G"
        }

        Title { text: "TEMPERATURAS"; visible: hud.temps.length > 0 }
        Repeater {
            model: hud.temps
            Gauge {
                required property string modelData
                readonly property real t: Pal.real(probe.value)
                width: body.width
                label: modelData.split("|")[1] || ""
                value: isNaN(t) ? 0 : t
                tint: Pal.heatC(t)
                text: isNaN(t) ? "--" : Math.round(t) + "°C"
                Sensors.Sensor { id: probe; sensorId: modelData.split("|")[0]; updateRateLimit: 2000 }
            }
        }

        Title { text: "DISCOS"; visible: hud.disks.length > 0 }
        Repeater {
            model: hud.disks
            Gauge {
                required property string modelData
                readonly property string uuid: modelData.split("|")[0]
                width: body.width
                label: modelData.split("|")[1] || ""
                value: Pal.pct(used.value, total.value)
                tint: Pal.heat(value)
                text: Pal.gb(used.value) + "/" + Pal.gb(total.value) + "G"
                Sensors.Sensor { id: used; sensorId: "disk/" + uuid + "/used"; updateRateLimit: 10000 }
                Sensors.Sensor { id: total; sensorId: "disk/" + uuid + "/total"; updateRateLimit: 10000 }
            }
        }
    }
}
