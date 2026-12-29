import QtQuick
import "."
// Apps abiertas en cuatro vistas. Una app fijada no se cierra con «Cerrar todas».
Item {
    id: p
    property var sh
    readonly property string vista: Tema.a.recientes
    readonly property var lista: sh ? sh.ventanas : []
    readonly property int sueltas: lista.filter(v => !fija(appDe(v))).length
    readonly property real prog: sh ? sh.recientesProgreso : 1
    function appDe(v) { return Catalogo.deVentana(sh.apps, v) }
    function fija(a) { return Tema.a.fijas.includes(a.id) }
    function cerrar(v) { nucleo.orden({ o: "ventana", accion: "cerrar", id: v.id }) }
    function menu(v) { const a = appDe(v), f = fija(a); sh.menuApp(a, [{ n: f ? "Dejar de fijar" : "Fijar", d: f ? "" : "«Cerrar todas» no la cerrará", i: Iconos.fijar, f: () => Tema.poner("fijas", f ? Tema.a.fijas.filter(x => x !== a.id) : Tema.a.fijas.concat([a.id])) }, { n: "Cerrar", i: Iconos.cerrar, f: () => cerrar(v) }]) }
    // Tarjeta común: la última imagen de la app, o su icono si todavía no hay.
    component Tarjeta: Pieza { id: tj
        property var v; property bool chica: false
        readonly property var app: v ? p.appDe(v) : ({ nombre: "" })
        property string nombre: app.nombre
        r: chica ? 24 : 34; color: Tema.p.card; clip: true; border.width: Math.max(1, Tema.linea); border.color: Tema.borde
        Item { id: cz; width: parent.width; height: tj.chica ? 44 : 58
            IconoApp { id: ia; x: 10; anchors.verticalCenter: parent.verticalCenter; app: tj.app; lado: tj.chica ? 28 : 38 }
            Texto { anchors { left: ia.right; leftMargin: 8; right: fj.visible ? fj.left : parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: tj.app.nombre; t: tj.chica ? 15 : 19; font.weight: Font.DemiBold; wrapMode: Text.NoWrap; elide: Text.ElideRight }
            Trazo { id: fj; visible: p.fija(tj.app); anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: 18; height: 18; d: Iconos.fijar } }
        Item { anchors { top: cz.bottom; bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 } clip: true
            Rectangle { anchors.fill: parent; color: Tema.hojaSolida }
            Image { id: im; width: parent.width; y: -width * 0.075; fillMode: Image.PreserveAspectFit; cache: false; asynchronous: true; visible: status === Image.Ready; source: tj.v && p.sh.previas[tj.v.id] ? "file://" + p.sh.previas[tj.v.id] : "" }
            Column { visible: !im.visible; anchors.centerIn: parent; width: parent.width - 24; spacing: 12; IconoApp { app: tj.app; lado: tj.chica ? 56 : 92; anchors.horizontalCenter: parent.horizontalCenter } Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; visible: !tj.chica && tj.v && tj.v.titulo && tj.v.titulo !== tj.app.nombre; text: tj.v ? tj.v.titulo : ""; t: 16; color: Tema.suave; maximumLineCount: 2; elide: Text.ElideRight } } }
    }
    // Tocar abre, mantener muestra opciones y arrastrar hacia fuera cierra.
    component Gesto: MouseArea { id: gm; property Item cosa; property var v; property bool vertical: true; anchors.fill: parent
        readonly property bool tocando: pressed && !drag.active
        drag { target: cosa; axis: vertical ? Drag.YAxis : Drag.XAxis; filterChildren: true; threshold: 14; minimumY: -600; maximumY: 0; minimumX: -500; maximumX: 500 }
        onClicked: p.sh.activar(v.id); onPressAndHold: p.menu(v)
        onReleased: {
            if (vertical ? cosa.y < -120 : Math.abs(cosa.x) > 120) {
                fuera.to = vertical ? -gm.height - 40 : (cosa.x > 0 ? gm.width + 40 : -gm.width - 40)
                fuera.start()
                p.cerrar(v)
            } else vuelve.start()
        }
        NumberAnimation { id: vuelve; target: cosa; property: vertical ? "y" : "x"; to: 0; duration: Tema.medio; easing.type: Easing.OutCubic }
        NumberAnimation { id: fuera; target: cosa; property: vertical ? "y" : "x"; duration: Tema.corto; easing.type: Easing.OutCubic } }

    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.22 * p.prog }
    MouseArea { anchors.fill: parent; onClicked: p.sh.inicio() }
    Estado { id: e; sh: p.sh; tinta: Tema.sobreFondo; width: parent.width; onToque: p.sh.panel = true
        onArrastrar: dy => p.sh.arrastrarPanel(dy / (p.height * 0.55))
        onSoltarArrastre: dy => p.sh.soltarPanel(dy > 55 || p.sh.panelProgreso > 0.25)
        onCancelarArrastre: p.sh.soltarPanel(false) }
    Item {
        id: escena
        anchors { top: e.bottom; bottom: b.top; left: parent.left; right: parent.right }
        opacity: p.prog
        scale: 1.07 - 0.07 * p.prog
        transform: Translate { y: (1 - p.prog) * 36 }
        Texto { id: t; x: 24; y: 0; text: "Apps abiertas"; t: 26; font.weight: Font.Bold; color: Tema.sobreFondo }
        Texto { visible: !p.lista.length; anchors.centerIn: parent; width: parent.width - 80; horizontalAlignment: Text.AlignHCenter; text: "No hay apps abiertas."; t: 20; color: Tema.sobreFondo }
        Loader { anchors { top: t.bottom; topMargin: 16; bottom: todas.top; bottomMargin: 14; left: parent.left; right: parent.right } active: p.visible; sourceComponent: ({ vertical: cV, pila: cP, cuadricula: cC })[p.vista] || cH }
        Boton { id: todas; visible: p.sueltas > 0; height: visible ? 52 : 0; implicitHeight: 52; anchors { bottom: parent.bottom; bottomMargin: 8; horizontalCenter: parent.horizontalCenter } texto: p.sueltas < p.lista.length ? "Cerrar las no fijadas" : p.lista.length > 1 ? "Cerrar todas" : "Cerrar app"; color: Tema.muelle; tinta: Tema.sobreFondo; onToque: p.lista.forEach(v => { if (!p.fija(p.appDe(v))) p.cerrar(v) }) }
    }
    Component { id: cH; ListView { id: l; orientation: ListView.Horizontal; spacing: 16; leftMargin: 58; rightMargin: 58; snapMode: ListView.SnapToItem; boundsBehavior: Flickable.DragAndOvershootBounds; model: p.lista
        displaced: Transition { NumberAnimation { properties: "x,y"; duration: Tema.medio; easing.type: Easing.OutCubic } }
        delegate: Item { id: c; required property var modelData; width: 276; height: l.height
            readonly property real dist: Math.min(1, Math.abs((c.x + c.width / 2) - (l.contentX + l.width / 2)) / Math.max(1, l.width))
            Tarjeta { id: th; v: c.modelData; width: 276; height: c.height
                scale: (1 - 0.10 * c.dist) * (gh.tocando ? 0.97 : 1.0)
                Behavior on scale { NumberAnimation { duration: Tema.quieto ? 1 : 100 } }
                opacity: (1 - 0.22 * c.dist) * (1 - Math.min(0.7, Math.abs(y) / 300)) }
            Gesto { id: gh; cosa: th; v: c.modelData } } } }
    Component { id: cV; ListView { id: l; spacing: 14; clip: true; boundsBehavior: Flickable.StopAtBounds; model: p.lista
        displaced: Transition { NumberAnimation { properties: "x,y"; duration: Tema.medio; easing.type: Easing.OutCubic } }
        delegate: Item { id: c; required property var modelData; width: l.width; height: Math.min(260, l.height * 0.42)
            Tarjeta { id: th; v: c.modelData; x: 24; width: c.width - 48; height: c.height; scale: gv.tocando ? 0.97 : 1.0
                Behavior on scale { NumberAnimation { duration: Tema.quieto ? 1 : 100 } }
                transform: Translate { x: th2.x } opacity: 1 - Math.min(0.7, Math.abs(th2.x) / 300) }
            Item { id: th2 } Gesto { id: gv; cosa: th2; vertical: false; v: c.modelData } } } }
    Component { id: cC; GridView { id: l; clip: true; boundsBehavior: Flickable.StopAtBounds; anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; cellWidth: Math.floor(width / 2); cellHeight: cellWidth * 1.42; model: p.lista
        displaced: Transition { NumberAnimation { properties: "x,y"; duration: Tema.medio; easing.type: Easing.OutCubic } }
        delegate: Item { id: c; required property var modelData; width: l.cellWidth; height: l.cellHeight
            Tarjeta { id: th; v: c.modelData; chica: true; x: 7; y: 7; width: c.width - 14; height: c.height - 14; scale: gCuad.tocando ? 0.96 : 1.0
                Behavior on scale { NumberAnimation { duration: Tema.quieto ? 1 : 100 } }
                transform: Translate { x: th2.x } opacity: 1 - Math.min(0.7, Math.abs(th2.x) / 300) }
            Item { id: th2 } Gesto { id: gCuad; cosa: th2; vertical: false; v: c.modelData } } } }
    // Apilado: las tarjetas se montan unas sobre otras y se separan al deslizar.
    Component { id: cP; Item { id: pi; property real pos: 0; property real arrX: 0; property int n: p.lista.length; clip: true
        onNChanged: pos = Math.max(0, Math.min(n - 1, pos))
        Behavior on pos { enabled: !gp.pressed; NumberAnimation { duration: Tema.medio; easing.type: Easing.OutCubic } }
        Behavior on arrX { enabled: !gp.pressed; NumberAnimation { duration: Tema.corto; easing.type: Easing.OutCubic } }
        Repeater { model: p.lista; Tarjeta { required property var modelData; required property int index
            readonly property real q: index - pi.pos; readonly property bool frente: index === Math.round(pi.pos)
            v: modelData; z: 100 - index; width: pi.width - 72; height: pi.height * 0.82
            x: 36 + (frente ? pi.arrX : 0)
            y: q >= 0 ? pi.height * 0.16 - Math.min(3, q) * 30 : pi.height * 0.16 - q * pi.height
            scale: 1 - Math.max(0, Math.min(3, q)) * 0.055; transformOrigin: Item.Top
            opacity: q > 3 ? 0 : frente ? 1 - Math.min(0.75, Math.abs(pi.arrX) / 280) : 1 } }
        MouseArea { id: gp; anchors.fill: parent; property real y1; property real x1; property real p1; property bool larga: false; property string eje: ""
            readonly property var v: p.lista[Math.round(pi.pos)]
            onPressed: e => { y1 = e.y; x1 = e.x; p1 = pi.pos; larga = false; eje = "" }
            onPositionChanged: e => {
                if (larga) return
                const dx = e.x - x1, dy = e.y - y1
                if (eje === "" && Math.hypot(dx, dy) > 12) eje = Math.abs(dx) > Math.abs(dy) ? "x" : "y"
                if (eje === "x") pi.arrX = dx
                else if (eje === "y") pi.pos = Math.max(-0.2, Math.min(pi.n - 0.8, p1 + dy / (height * 0.5)))
            }
            onPressAndHold: if (Math.abs(pi.pos - p1) < 0.05 && Math.abs(pi.arrX) < 12 && v) { larga = true; p.menu(v) }
            onReleased: e => {
                if (larga) return
                if (eje === "x") {
                    if (Math.abs(pi.arrX) > 120) { const c = p.lista[Math.round(p1)]; pi.arrX = 0; if (c) p.cerrar(c); return }
                    pi.arrX = 0; return
                }
                if (Math.hypot(e.y - y1, e.x - x1) < 12) { if (v) p.sh.activar(v.id); return }
                pi.pos = Math.max(0, Math.min(pi.n - 1, Math.round(pi.pos)))
            }
            onCanceled: { pi.arrX = 0; pi.pos = Math.max(0, Math.min(pi.n - 1, Math.round(pi.pos))) } } } }
    Pildora { id: b; anchors { bottom: parent.bottom; left: parent.left; right: parent.right } sh: p.sh; tinta: Tema.sobreFondo; arrastreArriba: true
        onArrastrar: dy => p.sh.arrastrarRecientes(1 - Math.max(0, dy) / (p.height * 0.45))
        onSoltarArrastre: dy => p.sh.soltarRecientes(!(dy > 55 || p.sh.recientesProgreso < 0.75))
        onCancelarArrastre: p.sh.soltarRecientes(true)
        onInicio: p.sh.inicio() }
}
