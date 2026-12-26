import QtQuick
import "."
Rectangle {
    id: p
    property var sh
    color: Tema.hoja
    // Cambio inmediato en pantalla; el estado real lo confirma o lo corrige.
    property var previo: ({})
    Connections { target: p.sh; function onEstadoChanged() { p.previo = ({}) } }
    function on(k, real) { return previo[k] !== undefined ? previo[k] : !!real }
    function cambiar(k, real) { const v = !on(k, real), n = Object.assign({}, previo); n[k] = v; previo = n; nucleo.orden({ o: k, v: v }) }
    MouseArea { anchors.fill: parent; property real y0; onPressed: e => y0 = e.y; onReleased: e => { if (y0 - e.y > 60) p.sh.panel = false } }
    Estado { id: e; sh: p.sh; width: parent.width; onToque: p.sh.panel = false }
    Grid {
        id: g; anchors.top: e.bottom; anchors.topMargin: 8; x: 16; width: parent.width - 32; columns: 2; spacing: 10
        Repeater {
            model: [
                { k: "wifi", n: "Wi-Fi", v: p.on("wifi", p.sh.red.wifi), s: p.on("wifi", p.sh.red.wifi) ? (p.sh.red.ssid || "Sin conectar") : "Apagado", i: "wifi", larga: "wifi" },
                { k: "datos", n: "Datos", v: p.on("datos", p.sh.red.datos), s: p.on("datos", p.sh.red.datos) ? (p.sh.modem.datos ? p.sh.modem.operador || "Conectado" : p.sh.red.fase === "conectando" ? "Conectando…" : p.sh.red.fase === "viaje" ? "En itinerancia" : p.sh.red.fase === "sin_red" ? "Sin red" : "Sin conectar") : "Apagados", i: "datos" },
                { k: "bt", n: "Bluetooth", v: p.on("bt", p.sh.red.bt), s: p.on("bt", p.sh.red.bt) ? "Encendido" : "Apagado", i: "bt" },
                { k: "cast", n: "Transmitir", v: false, s: "Buscar pantallas", i: "Transmitir" },
                { k: "linterna", n: "Linterna", v: p.on("linterna", p.sh.estado.linterna), s: p.on("linterna", p.sh.estado.linterna) ? "Encendida" : "Apagada", i: "luz" },
                { k: "nm", n: "No molestar", v: p.sh.noMolestar, s: p.sh.noMolestar ? "Encendido" : "Apagado", i: "nm" }]
            Pieza {
                id: c
                required property var modelData
                r: 26; width: (g.width - 10) / 2; height: Math.max(74, tx.height + 18); color: modelData.v ? Tema.encendido : Tema.apagado
                readonly property color tinta: modelData.v ? Tema.sobreEncendido : Tema.texto
                Accessible.role: Accessible.Button; Accessible.name: modelData.n + ": " + modelData.s
                Trazo { id: ic; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; d: Tema.trazo(c.modelData.i); color: c.tinta }
                Column { id: tx; anchors { left: ic.right; leftMargin: 12; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    Texto { width: parent.width; text: c.modelData.n; t: 17; font.weight: Font.DemiBold; color: c.tinta }
                    Texto { width: parent.width; text: c.modelData.s; t: 14; color: c.tinta; maximumLineCount: 2; elide: Text.ElideRight } }
                Toque {
                    onToque: { const k = c.modelData.k
                        if (k === "cast") { p.sh.afuera = false; p.sh.ir("transmitir") } else if (k === "nm") p.sh.noMolestar = !p.sh.noMolestar
                        else p.cambiar(k, c.modelData.v && p.previo[k] === undefined) }
                    onPressAndHold: if (c.modelData.larga) { p.sh.afuera = false; p.sh.ir(c.modelData.larga) } }
            }
        }
    }
    Column {
        id: ds; anchors { top: g.bottom; topMargin: 10 } x: 16; width: parent.width - 32; spacing: 10
        Deslizador { width: parent.width; nombre: "Brillo"; icono: Tema.trazo("Pantalla"); valor: p.sh.estado.brillo || 0; onCambio: v => nucleo.orden({ o: "brillo", v: v }) }
        Deslizador { width: parent.width; nombre: "Volumen"; icono: Tema.trazo("Sonido y vibración"); valor: Math.max(0, p.sh.estado.volumen || 0); onCambio: v => nucleo.orden({ o: "volumen", v: v }) }
        Row { spacing: 10; width: parent.width
            Boton { width: (parent.width - 10) / 2; implicitHeight: 52; height: 52; texto: "Bloquear"; color: Tema.apagado; tinta: Tema.texto; onToque: nucleo.orden({ o: "bloquear" }) }
            Boton { width: (parent.width - 10) / 2; implicitHeight: 52; height: 52; texto: "Ajustes"; color: Tema.apagado; tinta: Tema.texto; onToque: { p.sh.afuera = false; p.sh.panel = false; p.sh.ir("ajustes") } } }
    }
    Texto { id: nt; anchors { top: ds.bottom; topMargin: 18 } x: 24; text: "Notificaciones"; t: 22; font.weight: Font.Bold }
    Texto { visible: p.sh.notas.length > 0; anchors { right: parent.right; rightMargin: 24; baseline: nt.baseline } text: "Borrar todas"; t: 16; font.weight: Font.DemiBold; MouseArea { anchors.fill: parent; anchors.margins: -14; onClicked: p.sh.borrarNotas() } }
    Texto { visible: !p.sh.notas.length; x: 24; anchors { top: nt.bottom; topMargin: 10 } text: "No tienes notificaciones."; t: 18; color: Tema.suave }
    ListView {
        anchors { top: nt.bottom; topMargin: 10; bottom: b.top; left: parent.left; right: parent.right; margins: 16 } clip: true; spacing: 10; model: p.sh.notas; boundsBehavior: Flickable.StopAtBounds
        delegate: Nota {
            id: nd
            required property var modelData
            sh: p.sh; nota: modelData; width: ListView.view.width; opacity: 1 - Math.min(0.8, Math.abs(x) / width)
            // Tocar abre; deslizar a un lado la quita.
            MouseArea { anchors.fill: parent; z: -1; drag { target: nd; axis: Drag.XAxis; threshold: 12 }
                onClicked: { p.sh.panel = false; p.sh.usarNota(nd.modelData, "default") }
                onReleased: if (Math.abs(nd.x) > nd.width * 0.35) p.sh.quitarNota(nd.modelData); else nd.x = 0
                onCanceled: nd.x = 0 }
        }
    }
    Pildora { id: b; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } sh: p.sh; onInicio: p.sh.panel = false; onRecientes: { p.sh.afuera = false; p.sh.panel = false; p.sh.ir("recientes") } }
}
