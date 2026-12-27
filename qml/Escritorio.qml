import QtQuick
import QtQuick.Window
import "."
// La pantalla externa en modo escritorio: fondo, barra de tareas y menú de apps. Sin avisos ni llamadas.
QtObject {
    id: d
    property var apps: []
    property var ventanas: []
    property bool cerrado: false
    property bool menu: false
    property string dicho: ""
    property date hora: new Date()
    onCerradoChanged: if (cerrado) menu = false
    function llano(x) { return String(x || "").replace(/\.desktop$/, "").toLowerCase() }
    function appDe(v) { const k = llano(v.app); return apps.find(a => llano(a.id) === k || a.clase && llano(a.clase) === k) || { id: "", nombre: v.titulo || "App", icono: "", trazo: "", color: "" } }
    function abrir(a) { menu = false; nucleo.orden({ o: "abrir", id: a.id, ya: ventanas.some(v => appDe(v).id === a.id) }) }
    // Las del teléfono salen solo si están abiertas allá: tocarlas las trae.
    readonly property var aqui: ventanas.filter(v => v.fuera)
    readonly property var alla: ventanas.filter(v => !v.fuera && llano(v.app) !== "org.libilos.transmitir")
    readonly property QtObject p1: Timer { interval: 5000; repeat: true; running: true; triggeredOnStart: true; onTriggered: { d.hora = new Date(); Tema.reloj = d.hora.getHours() } }
    readonly property QtObject p2: Timer { id: calla; interval: 5000; onTriggered: d.dicho = "" }
    readonly property QtObject p3: Connections {
        target: nucleo
        function onEvento(m) {
            if (m.t === "ajustes") Tema.cargar(m.v)
            else if (m.t === "apps") d.apps = Catalogo.ordenar(m.v)
            else if (m.t === "escritorio") { d.ventanas = m.v; d.cerrado = m.cerrado }
            else if (m.t === "aviso") { d.dicho = m.texto; calla.restart() }
        }
    }
    readonly property QtObject fondo: Window {
        id: wf; visible: false; color: Tema.fondo
        Item { anchors.fill: parent; clip: true
            // Las piezas se dibujaron para lo alto de un teléfono: se repiten a lo ancho.
            Row { visible: !Tema.imagen; Repeater { model: Math.ceil(wf.width / 393); Fondo { width: 393; height: wf.height } } }
            Fondo { visible: !!Tema.imagen; anchors.fill: parent } }
        Column { visible: d.cerrado; anchors.centerIn: parent; spacing: 14
            Trazo { anchors.horizontalCenter: parent.horizontalCenter; width: 72; height: 72; color: Tema.sobreFondo; d: "M7 11V8a5 5 0 0 1 10 0v3M5 11h14v9H5z" }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: "Escritorio en pausa"; t: 34; font.weight: Font.Bold; color: Tema.sobreFondo }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: "Continúa en tu teléfono."; t: 20; color: Tema.sobreFondo } }
    }
    readonly property QtObject barra: Window {
        id: wb; visible: false; color: Tema.p.dock; height: 56
        Pieza { id: bm; x: 10; anchors.verticalCenter: parent.verticalCenter; width: tm.width + 58; height: 42; r: 18; color: Tema.sol
            Trazo { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; color: Tema.tinta; d: "M5 5h5v5H5zM14 5h5v5h-5zM5 14h5v5H5zM14 14h5v5h-5z" }
            Texto { id: tm; x: 44; anchors.verticalCenter: parent.verticalCenter; text: "Apps"; t: 17; font.weight: Font.Bold; color: Tema.tinta }
            Toque { onToque: d.menu = !d.menu } }
        ListView { id: li; anchors { left: bm.right; leftMargin: 12; right: dt.left; rightMargin: 12; top: parent.top; bottom: parent.bottom } orientation: ListView.Horizontal; spacing: 8; clip: true; boundsBehavior: Flickable.StopAtBounds
            model: d.aqui.concat(d.alla)
            delegate: Item { id: ve; required property var modelData; readonly property var app: d.appDe(modelData); width: 188; height: li.height
                Pieza { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 42; r: 16; color: ve.modelData.activa ? Tema.encendido : Qt.rgba(1, 1, 1, ve.modelData.fuera ? 0.16 : 0.07)
                    IconoApp { x: 7; anchors.verticalCenter: parent.verticalCenter; lado: 28; app: ve.app; opacity: ve.modelData.mini ? 0.6 : 1 }
                    Texto { x: 44; width: parent.width - 54; anchors.verticalCenter: parent.verticalCenter; text: ve.app.nombre + (ve.modelData.fuera ? "" : " · teléfono"); t: 15; font.weight: Font.DemiBold; maximumLineCount: 1; elide: Text.ElideRight; color: ve.modelData.activa ? Tema.sobreEncendido : Tema.sobreFondo }
                    Toque { onToque: { d.menu = false; nucleo.orden({ o: ve.modelData.fuera ? "toca" : "trae", id: ve.modelData.id }) } } } } }
        Column { id: dt; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            Texto { anchors.right: parent.right; text: Fecha.hora(d.hora); t: 17; font.weight: Font.Bold; color: Tema.sobreFondo }
            Texto { anchors.right: parent.right; text: Qt.locale("es_MX").toString(d.hora, "ddd d MMM"); t: 13; color: Tema.sobreFondo } }
        // Avisos de la propia barra, como «Esta app ya no está instalada».
        Texto { anchors { right: dt.left; rightMargin: 24; verticalCenter: parent.verticalCenter } visible: !!d.dicho; text: d.dicho; t: 15; color: Tema.sol }
    }
    readonly property QtObject lista: Window {
        id: wm; visible: false; color: "transparent"
        MouseArea { anchors.fill: parent; onClicked: d.menu = false }
        Pieza { x: 10; width: 620; height: Math.min(560, parent.height - 24); anchors { bottom: parent.bottom; bottomMargin: 10 } r: 30; color: Tema.hojaSolida
            MouseArea { anchors.fill: parent }
            Texto { id: tl; x: 26; y: 20; text: "Todas las apps"; t: 24; font.weight: Font.Bold }
            GridView { id: gr; anchors { top: tl.bottom; topMargin: 14; left: parent.left; leftMargin: 14; right: parent.right; rightMargin: 14; bottom: parent.bottom; bottomMargin: 12 } clip: true; cellWidth: Math.floor(width / 5); cellHeight: 114; model: d.apps.filter(a => d.llano(a.id) !== "org.libilos.transmitir"); boundsBehavior: Flickable.StopAtBounds
                delegate: Item { id: ce; required property var modelData; width: gr.cellWidth; height: gr.cellHeight
                    IconoApp { anchors.horizontalCenter: parent.horizontalCenter; y: 6; lado: 58; app: ce.modelData }
                    Texto { y: 70; width: parent.width - 8; x: 4; horizontalAlignment: Text.AlignHCenter; text: ce.modelData.nombre; t: 14; maximumLineCount: 2; elide: Text.ElideRight }
                    Toque { onToque: d.abrir(ce.modelData) } } } }
    }
    Component.onCompleted: {
        nucleo.capaEscritorio(wf, "fondo", 0); nucleo.capaEscritorio(wb, "barra", 56); nucleo.capaEscritorio(wm, "menu", 0)
        wf.visible = true; wb.visible = true; wm.visible = Qt.binding(() => d.menu)
    }
}
