import QtQuick
import "."
Pieza {
    id: b
    property string texto: ""
    property string icono: ""
    property color tinta: Tema.sobreEncendido
    signal toque()
    r: 22; color: Tema.encendido
    implicitHeight: Math.max(56, e.implicitHeight + 20); implicitWidth: e.implicitWidth + 40
    opacity: enabled ? 1 : 0.45
    Accessible.role: Accessible.Button; Accessible.name: texto
    Row {
        anchors.centerIn: parent; spacing: 10
        Trazo { visible: b.icono; d: b.icono; color: b.tinta; width: 24; height: 24; anchors.verticalCenter: parent.verticalCenter }
        Texto { id: e; visible: b.texto; text: b.texto; t: 18; font.weight: Font.Bold; color: b.tinta; wrapMode: Text.NoWrap }
    }
    Toque { onToque: b.toque() }
}
