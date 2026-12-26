import QtQuick
import QtQuick.Shapes
import "."
// Figura de cuatro piezas, siempre la misma para el mismo nombre.
Pieza {
    id: a
    property string nombre: ""
    property real lado: 52
    width: lado; height: lado; r: lado * 0.35; color: "#1B3A9E"; clip: true
    readonly property var f: {
        let h = 7; for (const x of nombre) h = (h * 31 + x.codePointAt(0)) >>> 0
        const K = [(x, y) => `M${x} ${y + 100}a100 100 0 0 1 100 -100v100z`, (x, y) => `M${x} ${y}a100 100 0 0 1 100 100h-100z`, (x, y) => `M${x} ${y}h100a100 100 0 0 1 -100 100z`, (x, y) => `M${x} ${y}h100v100a100 100 0 0 1 -100 -100z`]
        return [0, 1, 2, 3].map(i => ({ d: K[(h >>> (i * 3)) % 4]((i % 2) * 100, i > 1 ? 100 : 0), c: Tema.piezasAvatar[(h + i * (1 + h % 3)) % 5] }))
    }
    Item { width: 200; height: 200; anchors.centerIn: parent; scale: a.lado * 0.78 / 200
        Repeater { model: a.f; Shape { required property var modelData; preferredRendererType: Shape.CurveRenderer; ShapePath { strokeWidth: -1; strokeColor: "transparent"; fillColor: modelData.c; PathSvg { path: modelData.d } } } }
    }
}
