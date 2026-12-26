import QtQuick
import "."
// Pantalla interior: estado, título con Atrás, contenido desplazable y barra de gestos.
Rectangle {
    id: h
    property var sh
    property string titulo: ""
    property bool conAtras: true
    default property alias contenido: col.data
    property alias pie: pieL.data
    property real hueco: 14
    color: Tema.hojaSolida
    Estado { id: e; sh: h.sh; width: parent.width; onToque: h.sh.panel = true }
    Item {
        id: cab; anchors.top: e.bottom; width: parent.width; height: Math.max(60, tt.height + 16)
        Item { id: at; visible: h.conAtras; x: 8; width: 48; height: 48; anchors.verticalCenter: parent.verticalCenter; Accessible.name: "Atrás"
            Trazo { anchors.centerIn: parent; width: 28; height: 28; d: "M14.5 5.5L8 12l6.5 6.5"; grueso: 2.2 } Toque { onToque: h.sh.atras() } }
        Texto { id: tt; x: h.conAtras ? 60 : 24; width: parent.width - x - 20; anchors.verticalCenter: parent.verticalCenter; text: h.titulo; t: 26; font.weight: Font.Bold }
    }
    Flickable {
        id: fl
        anchors { top: cab.bottom; bottom: pieL.top; left: parent.left; right: parent.right }
        clip: true; contentHeight: col.height + 24; boundsBehavior: Flickable.StopAtBounds
        Column { id: col; x: 16; y: 4; width: parent.width - 32; spacing: h.hueco }
    }
    Item { id: pieL; anchors { left: parent.left; right: parent.right; bottom: barra.top } height: childrenRect.height }
    Pildora { id: barra; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: Teclado.abierto ? Teclado.alto : 32; sh: h.sh; onInicio: h.sh.inicio(); onRecientes: h.sh.ir("recientes") }
}
