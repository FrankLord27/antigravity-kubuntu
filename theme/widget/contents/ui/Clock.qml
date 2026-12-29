import QtQuick
import "pal.js" as Pal

// Reloj grande de escritorio: día, fecha, hora y clima (open-meteo).
Item {
    id: clock
    property string city: ""
    property real latitude: 0
    property real longitude: 0
    property date now: new Date()
    property real temp: NaN
    property int code: -1
    property bool isDay: true
    readonly property var es: Qt.locale("es_ES")
    implicitWidth: 860
    implicitHeight: col.height

    Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }

    function refresh() {
        const x = new XMLHttpRequest();
        x.timeout = 10000;
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE || x.status !== 200)
                return;
            try {
                const c = JSON.parse(x.responseText).current;
                clock.temp = c.temperature_2m;
                clock.isDay = c.is_day === 1;
                clock.code = c.weather_code;
            } catch (e) {
                console.warn("arcadedeck: clima ilegible", e);
            }
        };
        x.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + clock.latitude + "&longitude=" + clock.longitude
               + "&current=temperature_2m,weather_code,is_day&timezone=auto");
        x.send();
    }
    // las coordenadas llegan justo después de crear la vista
    Timer { interval: 2000; running: true; onTriggered: clock.refresh() }
    Timer { interval: 15 * 60 * 1000; running: true; repeat: true; onTriggered: clock.refresh() }

    component Neon: PixText {
        anchors.horizontalCenter: parent.horizontalCenter
        style: Text.Outline
        styleColor: Pal.bg
    }

    Column {
        id: col
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 18
        Item {
            width: day.width; height: day.height
            anchors.horizontalCenter: parent.horizontalCenter
            PixText { x: 5; y: 5; text: day.text; font.pixelSize: day.font.pixelSize; color: Pal.pink }  // sombra dura de 8 bits
            PixText { id: day; text: clock.now.toLocaleDateString(clock.es, "dddd").toUpperCase(); font.pixelSize: 80; color: Pal.cyan }
        }
        Neon { text: clock.now.toLocaleDateString(clock.es, "d 'DE' MMMM yyyy").toUpperCase(); font.pixelSize: 24; color: Pal.fg }
        Neon { text: "- " + Qt.formatTime(clock.now, "hh:mm AP") + " -"; font.pixelSize: 32; color: Pal.purple }
        Neon {
            visible: clock.code >= 0
            text: visible ? clock.city.toUpperCase() + "  " + Math.round(clock.temp) + "°C  " + Pal.weather(clock.code, clock.isDay)[1] : ""
            font.pixelSize: 14
            color: Pal.yellow
        }
    }
}
