import QtQuick
import "."
Item {
    id: c
    property var app
    property color tinta: Tema.texto
    property bool nombre: Tema.a.nombres === "si"
    signal toque()
    signal larga()
    height: nombre ? 74 + n.height : 78
    Accessible.role: Accessible.Button; Accessible.name: app ? app.nombre : ""
    IconoApp { id: i; app: c.app; anchors.horizontalCenter: parent.horizontalCenter }
    Texto { id: n; visible: c.nombre; anchors.top: i.bottom; anchors.topMargin: 6; width: parent.width - 4; x: 2; horizontalAlignment: Text.AlignHCenter; text: c.app ? c.app.nombre : ""; t: 14; font.weight: Font.Medium; color: c.tinta; maximumLineCount: 2; elide: Text.ElideRight }
    Toque { onToque: c.toque(); onPressAndHold: c.larga() }
}
