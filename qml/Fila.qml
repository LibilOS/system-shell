import QtQuick
import "."
Item {
    id: f
    property string titulo; property string detalle: ""; property string icono: ""; property string fin: ""
    property bool interruptor: false; property bool valor: false; property bool flecha: false
    signal toque()
    width: parent ? parent.width : 0; height: Math.max(66, c.height + 20)
    Accessible.role: Accessible.Button; Accessible.name: titulo + (detalle ? ", " + detalle : "")
    Trazo { id: i; visible: f.icono; x: 16; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; d: f.icono }
    Column { id: c; anchors { left: parent.left; leftMargin: f.icono ? 58 : 18; right: der.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        Texto { width: parent.width; text: f.titulo; t: 18; font.weight: Font.DemiBold } Texto { visible: text; width: parent.width; text: f.detalle; t: 15; color: Tema.suave } }
    Item { id: der; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } height: 32; width: f.interruptor ? 54 : f.fin ? ft.width : f.flecha ? 20 : 0
        Texto { id: ft; visible: f.fin; anchors.verticalCenter: parent.verticalCenter; text: f.fin; t: 16; color: Tema.suave; wrapMode: Text.NoWrap }
        Trazo { visible: f.flecha; anchors.centerIn: parent; width: 20; height: 20; d: "M9 5l7 7-7 7"; grueso: 2.2; color: Tema.suave }
        Pieza { visible: f.interruptor; anchors.fill: parent; r: 14; color: f.valor ? Tema.encendido : Tema.campo; border.width: 2; border.color: f.valor ? Tema.encendido : Tema.suave
            Pieza { r: 9; border.width: 0; width: 20; height: 20; y: 6; x: f.valor ? 28 : 6; color: f.valor ? Tema.sobreEncendido : Tema.suave; Behavior on x { NumberAnimation { duration: Tema.corto } } } } }
    Toque { onToque: f.toque() }
}
