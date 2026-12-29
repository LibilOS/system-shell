import QtQuick
import "."
// Hora, red y batería.
Item {
    id: e
    property var sh
    property color tinta: Tema.texto
    property bool chica: false
    property bool toca: true
    signal toque()
    signal arrastrar(real dy)
    signal soltarArrastre(real dy)
    signal cancelarArrastre()
    height: chica ? 32 : 48
    readonly property var bat: sh && sh.estado.bateria || ({ nivel: -1 })
    Accessible.name: "Abrir centro de control"
    Texto { id: h; x: e.chica ? 16 : 24; anchors.verticalCenter: parent.verticalCenter; text: Fecha.hora(e.sh.hora); t: 16; font.pixelSize: e.chica ? 15 : Math.min(Tema.f(16), 22); font.weight: Font.DemiBold; color: e.tinta }
    Row {
        anchors { right: parent.right; rightMargin: e.chica ? 16 : 24; verticalCenter: parent.verticalCenter } spacing: 8
        Texto { visible: text; anchors.verticalCenter: parent.verticalCenter; text: e.sh.modem.registrado ? (e.sh.modem.operador || "") + (e.sh.modem.tec ? " " + e.sh.modem.tec : "") : e.sh.modem.estado !== undefined ? "Sin señal" : ""; font.pixelSize: e.chica ? 13 : 14; font.weight: Font.DemiBold; color: e.tinta; wrapMode: Text.NoWrap }
        Row {
            visible: !!e.sh.modem.registrado; anchors.verticalCenter: parent.verticalCenter; spacing: 2; height: 12
            Repeater { model: 4; Rectangle { required property int index; width: 3; height: 4 + index * 2.6; anchors.bottom: parent.bottom; radius: 1; color: e.tinta; opacity: (e.sh.modem.senal || 0) > index * 25 ? 1 : 0.35 } }
        }
        // Se está viendo en otra pantalla: también se avisa en el bloqueo.
        Rectangle { visible: e.sh.transmite; width: 26; height: 20; radius: 7; anchors.verticalCenter: parent.verticalCenter; color: Tema.sol; Accessible.name: "Transmitiendo"; Trazo { anchors.centerIn: parent; width: 15; height: 15; d: Tema.trazo("Transmitir"); color: Tema.tinta; grueso: 2.4 } }
        Repeater { model: [[e.sh.noMolestar, Tema.trazo("nm")], [e.sh.proxima > 0, Iconos.alarma], [!!e.sh.estado.avion, "M12 3c1 0 1.500 1.200 1.500 2.500V10l7 4.500v2l-7-2v4l2 1.500V21L12 20l-3.500 1v-1l2-1.500v-4l-7 2v-2l7-4.500V5.500C10.500 4.200 11 3 12 3z"], [!!e.sh.red.bt_nombre, Tema.trazo("bt")], [!!e.sh.red.compartir, "M12 13.500a1.500 1.500 0 1 0 0-3 1.500 1.500 0 0 0 0 3zM8.500 15.500a5 5 0 1 1 7 0M5.800 18.200a8.800 8.800 0 1 1 12.400 0"]].filter(x => x[0]).slice(0, 3)
            Trazo { required property var modelData; width: 17; height: 17; anchors.verticalCenter: parent.verticalCenter; d: modelData[1]; color: e.tinta; grueso: 2.2 } }
        Trazo { visible: !!e.sh.red.ssid; width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter; d: Tema.trazo("wifi"); color: e.tinta; grueso: 2.2 }
        Item {
            visible: e.bat.nivel >= 0; width: 26; height: 14; anchors.verticalCenter: parent.verticalCenter
            Rectangle { x: 0; y: 1; width: 22; height: 12; radius: 3; color: "transparent"; border.width: 1.5; border.color: e.tinta }
            Rectangle { x: 3; y: 4; width: 16 * Math.max(0, e.bat.nivel) / 100; height: 6; radius: 1; color: e.tinta }
            Trazo { visible: !!e.bat.carga; x: 4; y: 0; width: 14; height: 14; d: "M13 3l-7 11h5l-1 7 7-11h-5z"; relleno: true; color: e.bat.nivel > 45 ? (Qt.colorEqual(e.tinta, "#FFFFFF") ? Tema.tinta : "#FFFFFF") : e.tinta }
            Rectangle { x: 23.5; y: 5; width: 2; height: 4; radius: 1; color: e.tinta }
        }
        Texto { visible: e.bat.nivel >= 0; anchors.verticalCenter: parent.verticalCenter; text: e.bat.nivel + " %"; font.pixelSize: e.chica ? 13 : 14; font.weight: Font.DemiBold; color: e.tinta; wrapMode: Text.NoWrap }
    }
    MouseArea {
        visible: e.toca; anchors.fill: parent
        property real y0; property bool movio: false
        onPressed: m => { y0 = m.y; movio = false }
        onPositionChanged: m => { const dy = m.y - y0; if (dy > 10 || movio) { movio = true; e.arrastrar(dy) } }
        onReleased: m => { const dy = m.y - y0; if (movio) e.soltarArrastre(dy); else if (dy > -20) e.toque(); movio = false }
        onCanceled: { if (movio) e.cancelarArrastre(); movio = false }
    }
    // Grabando la pantalla: un toque la termina.
    Rectangle { visible: !!e.sh.estado.grabando && !cll.visible; anchors.centerIn: parent; width: gr.width + 24; height: e.chica ? 26 : 32; radius: height / 2; color: Tema.parar; Texto { id: gr; anchors.centerIn: parent; text: "Detener"; font.pixelSize: 15; font.weight: Font.Bold; color: "#FFFFFF"; wrapMode: Text.NoWrap } MouseArea { anchors.fill: parent; onClicked: nucleo.orden({ o: "grabar", v: false }) } }
    // Llamada en curso fuera de su pantalla.
    Rectangle {
        id: cll
        visible: !!e.sh.llamada && !e.sh.verLlamada && (e.sh.llamada.estado !== "entrante" || e.sh.candado)
        anchors.centerIn: parent; width: ch.width + 24; height: e.chica ? 26 : 32; radius: height / 2; color: Tema.seguir; border.width: 2; border.color: "#FFFFFF"
        Texto { id: ch; anchors.centerIn: parent; text: "Llamada"; font.pixelSize: 15; font.weight: Font.Bold; color: "#FFFFFF"; wrapMode: Text.NoWrap }
        MouseArea { anchors.fill: parent; onClicked: e.sh.verLlamada = true }
    }
}
