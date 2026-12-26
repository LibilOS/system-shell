import QtQuick
import "."
Rectangle {
    id: p
    property var sh
    property bool tonos: false
    readonly property var c: sh.llamada || ({})
    readonly property int seg: Math.max(0, Math.floor((sh.hora.getTime() - sh.inicioLlamada) / 1000))
    color: Tema.fondo
    onVisibleChanged: tonos = false
    Fondo { anchors.fill: parent }
    MouseArea { anchors.fill: parent }
    Estado { id: e; sh: p.sh; width: parent.width; tinta: Tema.sobreFondo }
    Column { anchors { top: e.bottom; topMargin: 40; horizontalCenter: parent.horizontalCenter } width: parent.width - 48; spacing: 14
        Avatar { visible: !p.tonos; lado: 150; nombre: p.c.numero || ""; anchors.horizontalCenter: parent.horizontalCenter }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: p.sh.nombreDe(p.c.numero); t: 32; font.weight: Font.Bold; color: Tema.sobreFondo; wrapMode: Text.WrapAnywhere }
        Texto { visible: text !== "" && p.sh.nombreDe(p.c.numero) !== p.c.numero; width: parent.width; horizontalAlignment: Text.AlignHCenter; t: 18; color: Tema.sobreFondo; text: p.c.numero || "" }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; t: 20; color: Tema.sobreFondo; text: ({ marcando: "Llamando", sonando: "Está sonando", entrante: "Llamada entrante", espera: "En espera" })[p.c.estado] || Math.floor(p.seg / 60) + ":" + String(p.seg % 60).padStart(2, "0") } }
    Grid { visible: p.tonos; anchors { bottom: ops.top; bottomMargin: 20; horizontalCenter: parent.horizontalCenter } columns: 3; spacing: 10
        Repeater { model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]; Pieza { required property string modelData; r: 25; width: 96; height: 62; color: Tema.teclaPin; Texto { anchors.centerIn: parent; text: modelData; font.pixelSize: 28; font.weight: Font.DemiBold; color: "#FFFFFF" } Toque { onToque: nucleo.orden({ o: "tono", v: modelData }) } } } }
    Row { id: ops; visible: p.c.estado !== "entrante"; anchors { bottom: fin.top; bottomMargin: 20; horizontalCenter: parent.horizontalCenter } spacing: 10
        Repeater { model: [{ n: "Silenciar", i: "M12 3.5a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0v-5a3 3 0 0 0-3-3zM5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21M4 4l16 16", v: p.sh.silencio }, { n: "Teclado", i: Tema.trazo("Todas las apps"), v: p.tonos }, { n: "Altavoz", i: Tema.trazo("Sonido y vibración"), v: p.sh.altavoz }]
            Pieza { required property var modelData; required property int index; r: 26; width: 112; height: 92; color: modelData.v ? "#FFFFFF" : Tema.teclaPin; readonly property color tt: modelData.v ? Tema.tinta : "#FFFFFF"
                Trazo { anchors.horizontalCenter: parent.horizontalCenter; y: 14; width: 32; height: 32; d: modelData.i; color: parent.tt } Texto { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 12 } text: modelData.n; font.pixelSize: 16; font.weight: Font.DemiBold; color: parent.tt }
                Toque { onToque: { if (index === 0) { p.sh.silencio = !p.sh.silencio; nucleo.orden({ o: "microfono", v: p.sh.silencio }) } else if (index === 1) p.tonos = !p.tonos; else p.sh.avisar("El auricular aún no funciona en este equipo; la voz sale por el altavoz.") } } } } }
    Row { id: fin; anchors { bottom: salir.top; bottomMargin: 10; horizontalCenter: parent.horizontalCenter } width: parent.width - 48; spacing: 10
        Boton { width: p.c.estado === "entrante" ? (parent.width - 10) / 2 : parent.width; height: 68; texto: p.c.estado === "entrante" ? "Rechazar" : "Colgar"; color: Tema.parar; tinta: "#FFFFFF"; onToque: nucleo.orden({ o: "colgar" }) }
        Boton { visible: p.c.estado === "entrante"; width: (parent.width - 10) / 2; height: 68; texto: "Contestar"; color: Tema.seguir; tinta: "#FFFFFF"; onToque: nucleo.orden({ o: "contestar" }) } }
    Texto { id: salir; anchors { bottom: parent.bottom; bottomMargin: 36; horizontalCenter: parent.horizontalCenter } text: "Salir sin colgar"; font.weight: Font.DemiBold; color: Tema.sobreFondo; MouseArea { anchors.fill: parent; anchors.margins: -14; onClicked: p.sh.verLlamada = false } }
}
