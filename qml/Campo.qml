import QtQuick
import "."
Pieza {
    id: c
    property string valor: ""
    property string pista: ""
    property bool secreto: false
    property bool ver: false
    property bool frase: false
    property string icono: ""
    signal aceptar()
    readonly property bool foco: Teclado.campo === c
    r: 22; color: Tema.campo; implicitHeight: Math.max(56, t.implicitHeight + 24)
    border.width: foco ? 2 : Tema.linea; border.color: foco ? Tema.encendido : Tema.borde
    Accessible.role: Accessible.EditableText; Accessible.name: pista
    Trazo { id: ic; visible: c.icono; d: c.icono; x: 16; anchors.verticalCenter: parent.verticalCenter; color: Tema.suave }
    Texto {
        id: t
        anchors { left: parent.left; leftMargin: c.icono ? 52 : 18; right: ojo.visible ? ojo.left : parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        text: c.valor ? (c.secreto && !c.ver ? "•".repeat(c.valor.length) : c.valor) + (c.foco ? "|" : "") : (c.foco ? "|" : c.pista)
        t: 18; color: c.valor ? Tema.texto : Tema.suave; wrapMode: Text.WrapAnywhere
    }
    MouseArea { anchors.fill: parent; onClicked: Teclado.abrir(c) }
    Texto { id: ojo; visible: c.secreto; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: c.ver ? "Ocultar" : "Ver"; t: 16; font.weight: Font.DemiBold; MouseArea { anchors.fill: parent; anchors.margins: -16; onClicked: c.ver = !c.ver } }
    Component.onDestruction: if (foco) Teclado.cerrar()
}
