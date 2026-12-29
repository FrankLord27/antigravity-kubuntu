import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.pipewire as PipeWire
import org.kde.plasma.core as PlasmaCore
import org.kde.taskmanager as TaskManager
import "pal.js" as Pal

// Vista previa sobre un icono del dock: miniatura en vivo si hay ventana, o solo el nombre.
PlasmaCore.Dialog {
    id: preview
    property Item hovered: null         // icono bajo el ratón (null: fuera del dock)
    property Item cell: null            // icono que se está mostrando
    readonly property bool win: cell !== null && cell.isWindow
    signal activated(int row)
    signal closed(int row)

    type: PlasmaCore.Dialog.Tooltip
    location: PlasmaCore.Types.BottomEdge
    flags: Qt.WindowDoesNotAcceptFocus | Qt.ToolTip
    visualParent: cell

    function dismiss() { showTimer.stop(); visible = false; }
    onHoveredChanged: {
        if (hovered && visible)
            cell = hovered;             // ya abierta: cambia de icono al momento
        else if (hovered)
            showTimer.restart();
        else
            showTimer.stop();
    }
    onCellChanged: if (!cell) visible = false   // la ventana se cerró
    readonly property Timer showTimer: Timer {
        interval: 350
        onTriggered: { preview.cell = preview.hovered; preview.visible = preview.cell !== null; }
    }
    // margen para llevar el ratón del icono a la miniatura
    readonly property Timer hideTimer: Timer {
        interval: 300
        running: preview.visible && !preview.hovered && !over.hovered
        onTriggered: preview.visible = false
    }

    mainItem: Item {
        width: preview.win ? 260 : Math.min(260, name.implicitWidth + 12)
        height: preview.win ? 184 : 26

        HoverHandler { id: over }
        Text {
            id: name
            x: 6
            width: parent.width - (preview.win ? 36 : 12)
            height: 26
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: preview.cell ? (preview.win ? preview.cell.caption : preview.cell.title) : ""
            color: Pal.fg
        }
        Rectangle {
            visible: preview.win
            y: 28
            width: parent.width
            height: parent.height - 28
            color: Pal.well
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 64; height: 64
                visible: thumb.opacity === 0
                source: preview.cell ? preview.cell.icon : ""
            }
            PipeWire.PipeWireSourceItem {
                id: thumb
                anchors.fill: parent
                anchors.margins: 4
                // Opacidad y no «visible»: oculto no recibiría imagen. Las minimizadas se quedan con el icono.
                opacity: ready && nodeId > 0 ? 1 : 0
                nodeId: cast.nodeId
                TaskManager.ScreencastingRequest {
                    id: cast
                    uuid: preview.visible && preview.win && !preview.cell.isMinimized ? preview.cell.winId : ""
                }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: { preview.activated(preview.cell.row); preview.dismiss(); }
            }
        }
        Rectangle {
            visible: preview.win
            anchors.right: parent.right
            width: 24; height: 24
            color: closeArea.containsMouse ? Pal.pink : "transparent"
            PixText { anchors.centerIn: parent; text: "X"; color: closeArea.containsMouse ? Pal.bg : Pal.pink }
            MouseArea {
                id: closeArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: { preview.closed(preview.cell.row); preview.dismiss(); }
            }
        }
    }
}
