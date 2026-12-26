import QtQuick
import QtQuick.Shapes
import "."
// Dibujo de línea de 24 x 24.
Item {
    id: r
    property string d: ""
    property color color: Tema.texto
    property real grueso: 1.8
    property bool relleno: false
    implicitWidth: 24; implicitHeight: 24
    Shape {
        width: 24; height: 24; scale: r.width / 24; transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: r.relleno ? "transparent" : r.color; strokeWidth: r.relleno ? -1 : r.grueso; fillColor: r.relleno ? r.color : "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: r.d } }
    }
}
