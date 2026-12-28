import QtQuick
import QtQuick.Window
import "."
// Ventana completa de la Shell. Todo se dibuja en 393 de ancho y se escala.
Window {
    id: w
    property var sh
    color: "transparent"
    width: 393; height: 873
    readonly property alias dialogo: dlg
    readonly property bool soloAviso: sh.soloAviso
    // Sobre una app, debajo de la barra de estado.
    readonly property real alturaAviso: soloAviso ? 38 : 10
    readonly property Item tarjeta: entrante.visible ? entrante : hecha.visible ? hecha : aviso
    readonly property real fondoAviso: tarjeta.y + tarjeta.height
    onFondoAvisoChanged: if (soloAviso) Qt.callLater(recortar)
    function recortar() { const k = width / 393; if (soloAviso) nucleo.zona(w, 0, tarjeta.y * k, width, (tarjeta.height + 6) * k); else nucleo.zona(w, 0, 0, 0, 0) }
    onSoloAvisoChanged: Qt.callLater(recortar)
    onVisibleChanged: if (visible) Qt.callLater(recortar)
    Item {
        id: raiz
        width: 393; height: w.height * 393 / Math.max(1, w.width)
        scale: w.width / 393; transformOrigin: Item.TopLeft
        Fondo { anchors.fill: parent; visible: !w.sh.candado && (!w.sh.afuera || w.sh.verLlamada || w.sh.panel) }
        // Los avisos sobre una app no deben tapar los toques: la ventana solo aparece con contenido propio.
        Item {
            anchors.fill: parent
            visible: !w.sh.candado && !w.sh.verLlamada && !w.sh.afuera
            Loader {
                id: vista
                anchors.fill: parent
                source: ({ inicio: "Inicio.qml", apps: "Apps.qml", recientes: "Recientes.qml", transmitir: "Transmitir.qml" })[w.sh.pantalla] || "Inicio.qml"
                onLoaded: { item.sh = Qt.binding(() => w.sh); entra.restart() }
                NumberAnimation { id: entra; target: vista; property: "opacity"; from: 0; to: 1; duration: Tema.corto }
            }
            // Deslizar desde los bordes: atrás.
            Repeater {
                model: 2
                MouseArea {
                    required property int index
                    property real x0
                    visible: w.sh.pantalla !== "inicio" && w.sh.pantalla !== "recientes"
                    x: index ? parent.width - 14 : 0; y: 60; width: 14; height: parent.height - 120; preventStealing: true
                    onPressed: e => x0 = e.x
                    onReleased: e => { if ((index ? x0 - e.x : e.x - x0) > 50) w.sh.atras() }
                }
            }
        }
        Panel { anchors.fill: parent; sh: w.sh; visible: w.sh.panel && !w.sh.candado && !w.sh.verLlamada }
        Bloqueo { anchors.fill: parent; sh: w.sh; visible: w.sh.candado && !w.sh.verLlamada }
        Llamada { anchors.fill: parent; sh: w.sh; visible: w.sh.verLlamada && !!w.sh.llamada }
        Alarma { anchors.fill: parent; sh: w.sh; visible: !!w.sh.alarma && !w.sh.verLlamada; z: 3 }
        Dialogo { id: dlg; anchors.fill: parent; z: 2 }
        // App abriéndose.
        Rectangle {
            anchors.fill: parent; visible: !!w.sh.esperando && !w.sh.candado && !w.sh.verLlamada; color: Tema.hojaSolida
            MouseArea { anchors.fill: parent }
            Column { anchors.centerIn: parent; spacing: 18
                IconoApp { app: w.sh.esperando; lado: 104; anchors.horizontalCenter: parent.horizontalCenter }
                Texto { text: w.sh.esperando ? "Abriendo " + w.sh.esperando.nombre : ""; t: 20; font.weight: Font.DemiBold; anchors.horizontalCenter: parent.horizontalCenter }
            }
            Pildora { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } sh: w.sh; onInicio: w.sh.esperando = null; onRecientes: w.sh.esperando = null }
        }
        // Llamada entrante mientras se usa el teléfono.
        Pieza {
            id: entrante; z: 4
            visible: w.sh.banner && !w.sh.candado && !!w.sh.llamada; r: 34; x: 10; y: w.alturaAviso; width: parent.width - 20; height: bc.height + 28; color: Tema.p.card; border.width: 2; border.color: Tema.borde
            Column { id: bc; x: 14; y: 14; width: parent.width - 28; spacing: 12
                Row { spacing: 14
                    Avatar { nombre: w.sh.llamada ? w.sh.nombreDe(w.sh.llamada.numero) : "" }
                    Column { Texto { text: w.sh.llamada ? w.sh.nombreDe(w.sh.llamada.numero) : ""; t: 21; font.weight: Font.Bold } Texto { text: "Llamada entrante"; t: 16; color: Tema.suave } }
                }
                Row { spacing: 10; width: parent.width
                    Boton { width: (parent.width - 10) / 2; texto: "Rechazar"; color: Tema.parar; tinta: "#FFFFFF"; onToque: { w.sh.banner = false; nucleo.orden({ o: "colgar" }) } }
                    Boton { width: (parent.width - 10) / 2; texto: "Contestar"; color: Tema.seguir; tinta: "#FFFFFF"; onToque: nucleo.orden({ o: "contestar" }) }
                }
            }
        }
        Nota {
            id: aviso; z: 4
            sh: w.sh; nota: w.sh.nota || ({}); lineas: 2
            visible: !!w.sh.nota && !w.sh.foto && !w.sh.banner && !w.sh.candado && !w.sh.panel && !w.sh.verLlamada
            x: 10; y: w.alturaAviso; width: parent.width - 20; color: Tema.p.card; border.width: 2; border.color: Tema.borde
            MouseArea { anchors.fill: parent; z: -1; property real y0; onPressed: e => y0 = e.y; onReleased: e => { if (y0 - e.y > 25) w.sh.nota = null; else if (w.sh.nota) w.sh.usarNota(w.sh.nota, "default") } }
        }
        // Captura o grabación recién guardada. Tocar la abre; deslizar hacia arriba la quita.
        Pieza {
            id: hecha; z: 4
            visible: !!w.sh.foto && !w.sh.banner && !w.sh.candado && !w.sh.panel && !w.sh.verLlamada; r: 24; x: 10; y: w.alturaAviso; width: parent.width - 20; height: 124; color: Tema.p.card; border.width: 2; border.color: Tema.borde
            MouseArea { anchors.fill: parent; property real y0; onPressed: e => y0 = e.y; onReleased: e => { if (y0 - e.y > 25) w.sh.foto = null; else w.sh.verFoto() } }
            Rectangle { id: mini; x: 12; y: 12; width: 50; height: 100; radius: 10; color: Tema.hojaSolida; clip: true
                Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; sourceSize.width: 150; source: w.sh.foto && !w.sh.foto.video ? "file://" + encodeURI(w.sh.foto.ruta).replace(/#/g, "%23").replace(/\?/g, "%3F") : "" }
                Trazo { visible: !!w.sh.foto && w.sh.foto.video; anchors.centerIn: parent; width: 28; height: 28; d: Iconos.reproducir } }
            Column { anchors { left: mini.right; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 12
                Texto { width: parent.width; text: w.sh.foto && w.sh.foto.video ? "Grabación guardada" : "Captura guardada"; t: 19; font.weight: Font.Bold }
                Row { width: parent.width; spacing: 10
                    Boton { width: (parent.width - 10) / 2; height: 46; implicitHeight: 46; texto: "Ver"; onToque: w.sh.verFoto() }
                    Boton { width: (parent.width - 10) / 2; height: 46; implicitHeight: 46; texto: "Borrar"; color: Tema.apagado; tinta: Tema.texto; onToque: { w.sh.foto = null; nucleo.orden({ o: "captura_borrar" }) } } } }
        }
        Energia { anchors.fill: parent; sh: w.sh; visible: w.sh.energia; z: 7 }
        TecladoVista { z: 5; visible: Teclado.abierto && !w.sh.panel && !w.sh.verLlamada; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
        Pieza {
            z: 6; visible: w.sh.avisoTexto; r: 24; color: w.sh.candado ? Tema.teclaPin : Tema.encendido; x: 24; width: parent.width - 48; height: av.height + 32
            y: w.sh.candado ? (w.sh.candadoTipo === "pin" ? 236 : 404) : parent.height - height - (Teclado.abierto ? Teclado.alto + 18 : 64)
            Texto { id: av; x: 20; y: 16; width: parent.width - 40; horizontalAlignment: Text.AlignHCenter; text: w.sh.avisoTexto; font.weight: Font.DemiBold; color: w.sh.candado ? "#FFFFFF" : Tema.sobreEncendido; maximumLineCount: 4; elide: Text.ElideRight }
        }
    }
    // Con la pantalla apagada, los toques no llegan a nada.
    Rectangle { anchors.fill: parent; visible: w.sh.apagada; color: "black"; MouseArea { anchors.fill: parent; preventStealing: true } }
}
