import QtQuick
import "."
// Zona táctil con respuesta visible.
MouseArea {
    id: zona
    property Item efecto: parent
    signal toque()
    anchors.fill: parent
    onClicked: toque()
    states: State { when: zona.pressed && zona.enabled; PropertyChanges { target: zona.efecto; opacity: 0.65 } }
    transitions: Transition { NumberAnimation { property: "opacity"; duration: Tema.quieto ? 1 : 90 } }
}
