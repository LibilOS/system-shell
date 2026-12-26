import QtQuick
import QtQuick.Shapes
import "."
// Piezas de azulejo del fondo.
Rectangle {
    id: f
    color: Tema.fondo
    readonly property int filas: Math.ceil((height + 44) / 131)
    function piezas(l) {
        const q = { a: (x, y) => `M${x} ${y + 131}a131 131 0 0 1 131 -131v131z`, b: (x, y) => `M${x} ${y}a131 131 0 0 1 131 131h-131z`, c: (x, y) => `M${x} ${y}h131a131 131 0 0 1 -131 131z`, d: (x, y) => `M${x} ${y}h131v131a131 131 0 0 1 -131 -131z` }
        let r = ""
        for (let j = 0; j < filas; j++) [...l[j % 7]].forEach((k, i) => { if (q[k]) r += q[k](i * 131, j * 131 - 44) })
        return r || "M0 0"
    }
    Repeater {
        model: [{ l: ["a.c", ".b.", "d.a", "b.d", ".c.", "a.b", ".d."], c: Tema.pieza1 }, { l: [".d.", "c.a", ".b.", ".a.", "d.b", ".c.", "b.a"], c: Tema.pieza2 }]
        Shape { required property var modelData; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer; ShapePath { strokeWidth: -1; strokeColor: "transparent"; fillColor: modelData.c; PathSvg { path: f.piezas(modelData.l) } } }
    }
}
