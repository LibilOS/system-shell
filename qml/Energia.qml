import QtQuick
import "."
// Menú del botón de encendido. Se ve también bloqueado y no muestra nada personal.
Rectangle {
    id: p
    property var sh
    property bool abierto: false
    property real prog: abierto ? 1 : 0
    Behavior on prog { NumberAnimation { duration: Tema.corto; easing.type: Easing.OutCubic } }
    visible: abierto || prog > 0.001
    opacity: prog
    color: "#D9000000"
    MouseArea { anchors.fill: parent; onClicked: p.sh.energia = false }
    Column { x: 28; width: parent.width - 56; anchors.verticalCenter: parent.verticalCenter; spacing: 14; scale: 0.94 + 0.06 * p.prog
        Repeater { model: [["Apagar", Iconos.apagar, () => nucleo.orden({ o: "apagar" })], ["Reiniciar", Iconos.recargar, () => nucleo.orden({ o: "reiniciar" })], ["Bloquear", Iconos.candado, () => nucleo.orden({ o: "bloquear" })]]
            Boton { required property var modelData; required property int index; visible: index < 2 || (!p.sh.candado && !!p.sh.candadoTipo); width: parent.width; height: 76; texto: modelData[0]; icono: modelData[1]; color: index ? Tema.teclaPin : Tema.parar; tinta: "#FFFFFF"; onToque: { p.sh.energia = false; modelData[2]() } } }
        Boton { width: parent.width; height: 60; texto: "Cancelar"; color: "transparent"; tinta: "#FFFFFF"; onToque: p.sh.energia = false } }
}
