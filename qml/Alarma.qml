import QtQuick
import "."
// Una alarma sonando. Se atiende también con el teléfono bloqueado; no muestra nada más.
Rectangle {
    id: p
    property var sh
    readonly property var a: sh.alarma || ({})
    color: Tema.fondo
    Fondo { anchors.fill: parent }
    MouseArea { anchors.fill: parent }
    Column { x: 28; width: parent.width - 56; y: parent.height * 0.2; spacing: 14
        Trazo { width: 72; height: 72; anchors.horizontalCenter: parent.horizontalCenter; d: p.a.sonido === "temporizador" ? Iconos.arena : Iconos.alarma; color: Tema.sol; grueso: 1.5 }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Fecha.hora(p.sh.hora); font.pixelSize: 84; font.weight: Font.Bold; color: Tema.sobreFondo; fontSizeMode: Text.HorizontalFit; wrapMode: Text.NoWrap }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: p.a.titulo || "Alarma"; t: 26; font.weight: Font.DemiBold; color: Tema.sobreFondo; maximumLineCount: 3; elide: Text.ElideRight } }
    Column { x: 28; width: parent.width - 56; anchors { bottom: parent.bottom; bottomMargin: 60 } spacing: 14
        Boton { visible: (p.a.posponer || 0) > 0; width: parent.width; height: 84; texto: "Posponer " + p.a.posponer + " min"; color: Tema.teclaPin; tinta: "#FFFFFF"; onToque: nucleo.orden({ o: "alarma", v: "posponer" }) }
        Boton { width: parent.width; height: 84; texto: "Apagar"; color: Tema.sol; tinta: Tema.tinta; onToque: nucleo.orden({ o: "alarma", v: "apagar" }) } }
}
