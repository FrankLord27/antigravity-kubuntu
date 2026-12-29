import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// Un solo widget con cuatro vistas, según la opción «view»:
//   dock (panel), wave (panel, ondas de audio), hud (escritorio, sistema) y clock (escritorio, reloj).
// Sin «view» se usa dock en un panel y hud en el escritorio.
PlasmoidItem {
    id: root
    readonly property bool desk: Plasmoid.formFactor === PlasmaCore.Types.Planar
    readonly property string view: Plasmoid.configuration.view || (desk ? "hud" : "dock")
    readonly property var files: ({ dock: "Dock.qml", wave: "Wave.qml", hud: "Hud.qml", clock: "Clock.qml" })
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: desk ? PlasmaCore.Types.NoBackground : PlasmaCore.Types.DefaultBackground

    fullRepresentation: Item {
        readonly property int w: loader.item ? loader.item.implicitWidth : 16
        Layout.minimumWidth: w
        Layout.preferredWidth: w
        Layout.maximumWidth: root.desk ? -1 : w
        Layout.minimumHeight: root.desk && loader.item ? loader.item.implicitHeight : 0
        Layout.preferredHeight: root.desk && loader.item ? loader.item.implicitHeight : -1

        Loader {
            id: loader
            anchors.fill: parent
            source: root.files[root.view] || "Hud.qml"
        }
        Connections {
            target: root.view === "dock" ? loader.item : null
            ignoreUnknownSignals: true
            function onLaunchersEdited(list) { Plasmoid.configuration.launchers = list; }
        }
        // Cada vista recibe solo las opciones que declara.
        Repeater {
            model: ({
                dock: ["launchers"],
                wave: ["mirrored"],
                hud: ["disks", "temps"],
                clock: ["city", "latitude", "longitude"]
            })[root.view] || []
            Item {
                required property string modelData
                Binding {
                    target: loader.item
                    property: modelData
                    value: Plasmoid.configuration[modelData]
                    when: loader.status === Loader.Ready
                }
            }
        }
        Binding {
            target: loader.item
            property: "screenGeometry"
            value: Plasmoid.containment.screenGeometry
            when: root.view === "dock" && loader.status === Loader.Ready
        }
    }
}
