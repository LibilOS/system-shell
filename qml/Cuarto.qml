import QtQuick
import QtQuick.Shapes
import "."
// Cuarto de círculo con centro en la esquina superior derecha, recortado por la esquina redonda del icono.
Shape {
    id: c
    property real lado: 34
    property real esquina: 22
    property color color
    width: lado; height: lado; preferredRendererType: Shape.CurveRenderer
    ShapePath { strokeWidth: -1; strokeColor: "transparent"; fillColor: c.color; PathSvg { path: `M0 0H${c.lado - c.esquina}A${c.esquina} ${c.esquina} 0 0 1 ${c.lado} ${c.esquina}V${c.lado}A${c.lado} ${c.lado} 0 0 1 0 0z` } }
}
