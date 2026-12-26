import QtQuick
import "."
// Barra de gestos: tocar o deslizar vuelve al inicio; mantener abre las apps recientes.
Item {
    id: p
    property var sh
    property color tinta: Tema.texto
    height: 32
    signal inicio()
    signal recientes()
    signal previa()
    signal empieza()
    Rectangle { id: b; anchors.horizontalCenter: parent.horizontalCenter; y: (parent.height - 5) / 2; width: 128; height: 5; radius: 3; color: p.tinta }
    MouseArea {
        id: m
        anchors { fill: parent; topMargin: p.height > 24 ? -12 : 0 }
        property real x0; property real y0; property bool hecho; property real yMin
        preventStealing: true
        onPressed: e => { x0 = e.x; y0 = e.y; yMin = e.y; hecho = false; quieto.restart(); p.empieza() }
        onPositionChanged: e => {
            if (hecho) return
            b.y = (p.height - 5) / 2 + Math.max(-14, Math.min(0, (e.y - y0) / 4))
            if (y0 - e.y > 90 && Math.abs(e.y - yMin) < 3) return
            yMin = e.y; quieto.restart()
        }
        onReleased: e => {
            quieto.stop(); b.y = Qt.binding(() => (p.height - 5) / 2)
            if (hecho) return
            const dx = e.x - x0, dy = y0 - e.y
            if (Math.abs(dx) > 60 && Math.abs(dx) > Math.abs(dy)) p.previa(); else p.inicio()
        }
        onCanceled: { quieto.stop(); b.y = Qt.binding(() => (p.height - 5) / 2) }
        // Detenerse a medio gesto, o dejar pulsada la barra, abre recientes.
        Timer { id: quieto; interval: 450; onTriggered: { m.hecho = true; p.recientes() } }
    }
}
