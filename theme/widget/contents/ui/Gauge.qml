import QtQuick
import "pal.js" as Pal

// Una fila: nombre, barra segmentada y valor a la derecha.
Item {
    id: gauge
    property string label
    property string text
    property real value: 0          // 0-100
    property color tint: Pal.green
    readonly property int segs: 14
    height: 14

    PixText { anchors.verticalCenter: parent.verticalCenter; width: 128; elide: Text.ElideRight; text: gauge.label }
    Row {
        x: 136
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Repeater {
            model: gauge.segs
            Rectangle {
                width: 8
                height: 10
                color: index < Math.ceil(gauge.value / 100 * gauge.segs - 0.01) ? gauge.tint : Pal.off
            }
        }
    }
    PixText { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: gauge.text; color: gauge.tint }
}
