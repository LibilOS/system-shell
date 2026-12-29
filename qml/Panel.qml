import QtQuick
import "."
// Centro de control: botones elegidos por la persona, brillo, volumen, música y notificaciones.
Rectangle {
    id: p
    property var sh
    property bool edita: false
    property int toma: -1; property int caeria: -1; property real gx; property real gy
    color: Tema.hojaSolida
    bottomLeftRadius: Math.round(36 * (1 - (sh ? sh.panelProgreso : 1)))
    bottomRightRadius: bottomLeftRadius
    clip: sh ? sh.panelProgreso < 0.999 : false
    onVisibleChanged: if (!visible) { edita = false; toma = -1; fl.contentY = 0 }
    // Cambio inmediato en pantalla; el estado real lo confirma o lo corrige.
    property var previo: ({})
    Connections { target: p.sh; function onEstadoChanged() { p.previo = ({}) } }
    function on(k, real) { return previo[k] !== undefined ? previo[k] : !!real }
    function cambiar(k, prendido) { if (previo[k] !== undefined) return; const n = Object.assign({}, previo); n[k] = !prendido; previo = n; nucleo.orden({ o: k, v: !prendido }) }
    readonly property var lista: Tema.a.panel.filter(k => Mandos.todos.includes(k) && Mandos.sirve(k, sh))
    readonly property var otros: Mandos.todos.filter(k => !Tema.a.panel.includes(k) && Mandos.sirve(k, sh))
    component Mando: Pieza {
        id: c
        property string k
        readonly property var d: Mandos.de(k, p.sh, p.on) || ({ n: "", s: "", i: "" })
        property string nombre: d.n
        r: 26; height: p.altoM; color: d.v && !p.edita ? Tema.encendido : Tema.apagado
        Behavior on color { ColorAnimation { duration: Tema.corto } }
        readonly property color tinta: d.v && !p.edita ? Tema.sobreEncendido : Tema.texto
        Accessible.role: Accessible.Button; Accessible.name: d.n + ": " + d.s
        Trazo { id: ic; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; d: c.d.i; color: c.tinta }
        Column { id: tx; anchors { left: ic.right; leftMargin: 12; right: parent.right; rightMargin: p.edita ? 34 : 8; verticalCenter: parent.verticalCenter }
            Texto { width: parent.width; text: c.d.n; t: 17; font.weight: Font.DemiBold; color: c.tinta; maximumLineCount: p.edita ? 2 : 1; elide: Text.ElideRight }
            Texto { visible: !p.edita; width: parent.width; text: c.d.s; t: 14; color: c.tinta; maximumLineCount: 1; elide: Text.ElideRight } }
    }
    readonly property real altoM: Math.max(74, Tema.f(17) * 1.3 + Tema.f(14) * 1.3 + 22)
    Estado { id: e; sh: p.sh; width: parent.width; onToque: p.sh.panel = false }
    Flickable { id: fl; anchors { top: e.bottom; bottom: b.top; left: parent.left; right: parent.right } clip: true; contentHeight: cu.height + 20; boundsBehavior: Flickable.DragOverBounds; interactive: p.toma < 0
        onVerticalOvershootChanged: if (dragging && (verticalOvershoot > 0 || p.sh.panelArrastre)) p.sh.arrastrarPanel(1 - Math.max(0, verticalOvershoot) / (p.height * 0.45))
        onDragEnded: { if (p.sh.panelArrastre) p.sh.soltarPanel(verticalOvershoot <= 45 && p.sh.panelProgreso > 0.72); else if (verticalOvershoot > 40) p.sh.panel = false }
        Column { id: cu; x: 16; y: 8; width: parent.width - 32; spacing: 10
            Item { visible: p.edita; width: parent.width; height: visible ? Math.max(te.height, 52) + 4 : 0; Boton { id: lt; anchors.right: parent.right; width: 110; height: 52; implicitHeight: 52; texto: "Listo"; onToque: p.edita = false }
                Texto { id: te; anchors { left: parent.left; leftMargin: 8; right: lt.left; rightMargin: 12; verticalCenter: parent.verticalCenter } t: 16; color: Tema.suave; text: "Mantén y arrastra para ordenar. Toca para quitar." } }
            Item { id: g; width: parent.width; height: Math.ceil(p.lista.length / 2) * (p.altoM + 10) - 10
                readonly property real w: (width - 10) / 2
                Repeater { model: p.lista; Mando { required property var modelData; required property int index; k: modelData; x: (index % 2) * (g.w + 10); y: Math.floor(index / 2) * (p.altoM + 10); width: g.w; opacity: p.toma === index ? 0.25 : 1
                    border.width: p.caeria === index && p.toma >= 0 ? 3 : Tema.linea; border.color: p.caeria === index && p.toma >= 0 ? Tema.sol : Tema.borde
                    Trazo { visible: p.edita; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: 18; height: 18; d: "M5 12h14"; grueso: 2.6 }
                    Toque { enabled: !p.edita; onToque: Mandos.usar(modelData, p.sh, p.cambiar, parent.d.v); onPressAndHold: if (parent.d.larga) p.sh.ajustar(parent.d.larga) } } }
                MouseArea { visible: p.edita; anchors.fill: parent; property int cual: -1; pressAndHoldInterval: 300; preventStealing: p.toma >= 0
                    function en(x, y) { const i = Math.floor(y / (p.altoM + 10)) * 2 + (x > width / 2 ? 1 : 0); return Math.max(0, Math.min(p.lista.length - 1, i)) }
                    onPressAndHold: m => { p.toma = en(m.x, m.y); p.caeria = p.toma; p.gx = m.x; p.gy = m.y }
                    onPositionChanged: m => { if (p.toma >= 0) { p.gx = m.x; p.gy = m.y; p.caeria = en(m.x, m.y) } }
                    onClicked: m => { if (p.toma >= 0) return; if (p.lista.length <= 2) { p.sh.avisar("Deja al menos dos botones."); return } const k = p.lista[en(m.x, m.y)]; Tema.poner("panel", Tema.a.panel.filter(x => x !== k)) }
                    onReleased: { if (p.toma < 0) return; const l = p.lista.slice(), x = l.splice(p.toma, 1)[0]; l.splice(p.caeria, 0, x); p.toma = -1; p.caeria = -1; Tema.poner("panel", l) }
                    onCanceled: { p.toma = -1; p.caeria = -1 } }
                Mando { visible: p.toma >= 0; z: 5; k: p.toma >= 0 ? p.lista[p.toma] : ""; width: g.w; x: p.gx - g.w / 2; y: p.gy - p.altoM / 2; scale: 1.05 } }
            Texto { visible: p.edita && p.otros.length > 0; text: "Disponibles"; topPadding: 8; t: 18; font.weight: Font.Bold }
            Grid { visible: p.edita; width: parent.width; columns: 2; spacing: 10; Repeater { model: p.edita ? p.otros : []; Mando { required property var modelData; k: modelData; width: g.w; Trazo { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: 18; height: 18; d: Iconos.mas; grueso: 2.6 } Toque { onToque: Tema.poner("panel", Tema.a.panel.concat([modelData])) } } } }
            Deslizador { visible: !p.edita; width: parent.width; nombre: "Brillo"; icono: Tema.trazo("Pantalla"); valor: p.sh.estado.brillo || 0; onCambio: v => nucleo.orden({ o: "brillo", v: v }) }
            Deslizador { visible: !p.edita; width: parent.width; nombre: "Volumen"; icono: Tema.trazo("Sonido y vibración"); valor: Math.max(0, p.sh.estado.volumen || 0); onCambio: v => nucleo.orden({ o: "volumen", v: v }) }
            Deslizador { visible: !p.edita && p.on("linterna", p.sh.estado.linterna); width: parent.width; nombre: "Linterna"; icono: Tema.trazo("luz"); valor: p.sh.estado.luz || 33; onCambio: v => nucleo.orden({ o: "fuerza_linterna", v: v }) }
            Widget { id: mu; visible: !p.edita && !!p.sh.medios; width: parent.width; height: 84; sh: p.sh; cual: "musica"; anchoC: 4; altoC: 1; MouseArea { anchors.fill: parent; onClicked: m => { if (!mu.tocar(m.x, m.y)) mu.abrir() } } }
            Row { visible: !p.edita; spacing: 10; width: parent.width
                Repeater { model: [["Bloquear", () => nucleo.orden({ o: "bloquear" })], ["Editar", () => p.edita = true], ["Ajustes", () => p.sh.ajustar("")]]
                    Boton { required property var modelData; width: (parent.width - 20) / 3; implicitHeight: 52; height: 52; texto: modelData[0]; color: Tema.apagado; tinta: Tema.texto; onToque: modelData[1]() } } }
            Item { visible: !p.edita; width: parent.width; height: nt.height + 16; Texto { id: nt; y: 10; x: 8; text: "Notificaciones"; t: 22; font.weight: Font.Bold }
                Texto { visible: p.sh.notas.length > 0; anchors { right: parent.right; rightMargin: 8; baseline: nt.baseline } text: "Borrar todas"; t: 16; font.weight: Font.DemiBold; MouseArea { anchors.fill: parent; anchors.margins: -14; onClicked: p.sh.borrarNotas() } } }
            Texto { visible: !p.edita && !p.sh.notas.length; x: 8; text: "No tienes notificaciones."; t: 18; color: Tema.suave }
            Repeater { model: p.edita ? [] : p.sh.notas
                Nota { id: nd; required property var modelData; sh: p.sh; nota: modelData; width: cu.width; opacity: 1 - Math.min(0.8, Math.abs(x) / width)
                    Behavior on x { enabled: !na.drag.active; NumberAnimation { duration: Tema.corto; easing.type: Easing.OutCubic } }
                    // Tocar abre; deslizar a un lado la quita.
                    MouseArea { id: na; anchors.fill: parent; z: -1; drag { target: nd; axis: Drag.XAxis; threshold: 12 }
                        onClicked: { p.sh.panel = false; p.sh.usarNota(nd.modelData, "default") }
                        onPressAndHold: { const a = p.sh.appDe(nd.modelData); if (a.id) p.sh.preguntar({ titulo: "Avisos de " + a.nombre, opciones: [{ n: "Permitir", i: Tema.trazo("Notificaciones"), si: p.sh.modoAvisos(a.id) === "si", f: () => p.sh.ponerAvisos(a.id, "si") }, { n: "Sin sonido", d: "Llegan al panel, pero no se muestran encima", i: Tema.trazo("nm"), si: p.sh.modoAvisos(a.id) === "callada", f: () => p.sh.ponerAvisos(a.id, "callada") }, { n: "No permitir", i: Iconos.cerrar, si: p.sh.modoAvisos(a.id) === "no", f: () => p.sh.ponerAvisos(a.id, "no") }] }) }
                        onReleased: if (Math.abs(nd.x) > nd.width * 0.35) p.sh.quitarNota(nd.modelData); else nd.x = 0
                        onCanceled: nd.x = 0 } } } } }
    Pildora { id: b; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } sh: p.sh; arrastreArriba: true
        onArrastrar: dy => p.sh.arrastrarPanel(1 - Math.max(0, dy) / (p.height * 0.55))
        onSoltarArrastre: dy => p.sh.soltarPanel(!(dy > 60 || p.sh.panelProgreso < 0.75))
        onCancelarArrastre: p.sh.soltarPanel(true)
        onInicio: p.sh.panel = false; onRecientes: { p.sh.afuera = false; p.sh.panel = false; p.sh.ir("recientes") } }
}
