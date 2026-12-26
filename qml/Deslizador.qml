import QtQuick
import "."
Pieza {
    id: d
    property string icono
    property string nombre
    property real valor: 0
    property real propio: -1
    readonly property real v: propio >= 0 ? propio : valor
    signal cambio(real v)
    height: 60; r: 26; color: Tema.apagado
    Accessible.role: Accessible.Slider; Accessible.name: nombre
    onValorChanged: if (!zona.pressed) propio = -1
    Trazo { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; d: d.icono }
    Item { id: v; anchors { left: parent.left; leftMargin: 60; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } height: 60
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 8; radius: 4; color: Tema.borde; opacity: 0.6 }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * d.v / 100; height: 8; radius: 4; color: Tema.encendido }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; x: (parent.width - 0) * d.v / 100 - 12; width: 24; height: 24; topLeftRadius: 9; topRightRadius: 9; bottomRightRadius: 9; bottomLeftRadius: 3; color: Tema.encendido }
        MouseArea { id: zona; anchors { fill: parent; leftMargin: -12; rightMargin: -12 } preventStealing: true
            function mover(e) { d.propio = Math.max(0, Math.min(100, (e.x - 12) / v.width * 100)); if (!freno.running) { d.cambio(d.propio); freno.start() } }
            onPressed: e => mover(e); onPositionChanged: e => mover(e); onReleased: { d.cambio(d.propio); suelta.restart() } }
        Timer { id: freno; interval: 120 }
        Timer { id: suelta; interval: 2500; onTriggered: d.propio = -1 }
    }
}
