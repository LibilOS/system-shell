import QtQuick
import "."
import "reparto.js" as Reparto
// Páginas de apps, carpetas y widgets. Un solo gestor de gestos: tocar, mantener, arrastrar y deslizar.
Item {
    id: p
    property var sh
    property bool editando: false
    property int pag: 0
    property var toma: null              // lo que se está moviendo
    property var meta: null              // dónde caería
    property int pulsada: -1             // página * 1000 + índice, para mostrar el toque
    property int saltoN: 0
    readonly property int cols: Tema.columnas
    readonly property real celda: (width - 24) / cols
    readonly property real alto: Math.max(98, Tema.a.nombres === "si" ? 74 + Tema.f(14) * 1.3 + 8 : 84)
    readonly property real y0: 52
    readonly property real yM: height - 32 - 90
    readonly property int filas: Math.max(3, Math.floor((yM - y0 - 26) / alto))
    readonly property real holgura: Math.max(0, (yM - y0 - 26 - filas * alto) / filas)
    readonly property real paso: alto + holgura
    readonly property var dis: sh ? sh.disposicion : ({ paginas: [[]], muelle: [] })
    // Una app que ya no está instalada no ocupa lugar, pero se recuerda.
    readonly property var limpias: dis.paginas.map(l => l.map((it, i) => ({ it: it, i: i })).filter(x => x.it.k !== "app" || sh.appPorId(x.it.id)))
    readonly property var hojas: Reparto.paginas(limpias.map(l => l.map(x => x.it)), cols, filas).map(h => ({ n: h.n, v: h.v.map(q => Object.assign({}, q, { i: limpias[h.n][q.i].i })) }))
    readonly property var muelle: dis.muelle.map((it, i) => ({ it: it, i: i })).filter(x => x.it.k !== "app" || sh.appPorId(x.it.id)).slice(0, 5)
    onHojasChanged: if (pag >= hojas.length) pag = Math.max(0, hojas.length - 1)
    onVisibleChanged: if (!visible) { editando = false; toma = null }
    function atras() { if (editando) { editando = false; return true } if (pag) { pag = 0; return true } return false }

    function guardar(d) {
        // Una carpeta con una sola app vuelve a ser la app; una página vacía se quita.
        const arregla = l => l.map(x => x.k === "carpeta" && x.v.length === 1 ? { k: "app", id: x.v[0] } : x).filter(x => x.k !== "carpeta" || x.v.length)
        d.paginas = d.paginas.map(arregla).filter((l, i) => l.length || i === 0); d.muelle = arregla(d.muelle)
        sh.guardarInicio(d)
    }
    function copia() { return JSON.parse(JSON.stringify(dis)) }
    function golpe(x, y) {
        if (y >= yM && y < yM + 90) { const a = (width - 24) / Math.max(1, muelle.length), k = Math.floor((x - 12) / a), m = muelle[k]; return m ? { zona: "muelle", n: 0, i: m.i, it: m.it, x: 12 + k * a, y: yM + 14, w: a, h: 66 } : { zona: "muelle", n: 0, i: muelle.length, it: null, x: 12, y: yM, w: width - 24, h: 90 } }
        const h = hojas[pag]; if (!h || y < y0) return null
        for (const q of h.v) { const r = lugar(q); if (x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h) return { zona: "pag", n: h.n, i: q.i, it: q.it, x: r.x, y: r.y, w: r.w, h: r.h } }
        return null
    }
    function lugar(q) { return { x: 12 + q.c * celda, y: y0 + q.f * paso, w: q.w * celda, h: q.a * paso } }
    function clave(g) { return g ? (g.zona === "muelle" ? 900000 : g.n * 1000) + g.i : -1 }
    function abrirItem(it) {
        if (it.k === "app") sh.abrir(sh.appPorId(it.id)); else if (it.k === "carpeta") carpeta.abrir(it); else if (it.k === "atajo") sh.abrirAtajo(it)
    }
    function quitar(g) { const d = copia(); (g.zona === "muelle" ? d.muelle : d.paginas[g.n]).splice(g.i, 1); guardar(d); sh.avisar(g.it.k === "app" ? "Sigue en Todas las apps." : "Se quitó del inicio.") }
    function cambiar(g, v) { const d = copia(), l = g.zona === "muelle" ? d.muelle : d.paginas[g.n]; l[g.i] = v; guardar(d) }
    function agregar(it) {
        const d = copia(), h = hojas[pag], n = h ? h.n : 0
        d.paginas[n].push(it); guardar(d)
        // Si no cupo en esta página, se muestra dónde quedó.
        Qt.callLater(() => { const k = p.hojas.findIndex(q => q.n === n && q.v.some(z => z.i === d.paginas[n].length - 1)); if (k >= 0) p.pag = k })
    }
    function menu(g) {
        const it = g.it, op = []
        if (it.k === "app") { sh.menuApp(sh.appPorId(it.id), [{ n: "Quitar del inicio", i: Iconos.cerrar, f: () => quitar(g) }, { n: "Editar el inicio", i: Iconos.editar, f: () => editando = true }]); return }
        if (it.k === "carpeta") op.push({ n: "Cambiar nombre", i: Iconos.editar, f: () => sh.preguntar({ titulo: "Nombre de la carpeta", campo: { valor: it.n === "Carpeta" ? "" : it.n, pista: "Nombre" }, aceptar: "Guardar", hacer: v => cambiar(g, Object.assign({}, it, { n: v.trim() || "Carpeta" })) }) },
            { n: "Deshacer la carpeta", i: Iconos.carpeta, f: () => { const d = copia(), l = g.zona === "muelle" ? d.muelle : d.paginas[g.n]; l.splice(g.i, 1); const dest = g.zona === "muelle" ? d.paginas[0] : l; dest.splice(g.zona === "muelle" ? dest.length : g.i, 0, ...it.v.map(id => ({ k: "app", id: id }))); guardar(d) } })
        if (it.k === "widget") op.push({ n: "Cambiar tamaño", i: Iconos.rejilla, f: () => sh.preguntar({ titulo: "Tamaño", opciones: [[2, 1, "Pequeño"], [2, 2, "Cuadrado"], [4, 1, "Barra"], [4, 2, "Ancho"], [4, 3, "Grande"]].map(t => ({ n: t[2], d: t[0] + " por " + t[1], si: (it.c || 2) === t[0] && (it.f || 2) === t[1], f: () => cambiar(g, Object.assign({}, it, { c: t[0], f: t[1] })) })) }) })
        op.push({ n: "Quitar del inicio", i: Iconos.cerrar, f: () => quitar(g) }, { n: "Editar el inicio", i: Iconos.editar, f: () => editando = true })
        sh.preguntar({ titulo: it.k === "carpeta" ? it.n : it.k === "atajo" ? it.n : (Catalogo.widget(sh, it.w) || {}).nombre || "Widget", opciones: op })
    }
    function menuAgregar() {
        sh.preguntar({ titulo: "Agregar al inicio", opciones: [
            { n: "Widget", d: "Clima, agenda, música y más", i: Iconos.rejilla, f: () => sh.preguntar({ titulo: "Widgets", opciones: Catalogo.propios.concat(Catalogo.deApps(sh)).map(w => ({ n: w.nombre, f: () => agregar({ k: "widget", w: w.w, c: w.c || 2, f: w.f || 2 }) })) }) },
            { n: "App", i: Iconos.mas, f: () => { const ya = JSON.stringify(dis); sh.preguntar({ titulo: "Elige una app", opciones: sh.apps.filter(a => !ya.includes('"' + a.id + '"')).map(a => ({ n: a.nombre, f: () => agregar({ k: "app", id: a.id }) })) }) } },
            { n: "Atajo de una app", d: "Nota nueva, temporizador…", i: Iconos.compartir, f: () => { const l = []; sh.apps.forEach(a => (a.acciones || []).forEach(x => l.push({ n: x.n, d: a.nombre, f: () => agregar({ k: "atajo", tipo: "accion", n: x.n, id: a.id, accion: x.k }) }))); sh.preguntar({ titulo: "Atajos", texto: l.length ? "" : "Las apps instaladas no ofrecen atajos.", opciones: l.length ? l : undefined, aceptar: l.length ? "" : "Entendido" }) } },
            { n: "Contacto", d: "Llamar con un toque", i: Iconos.persona, f: () => { const l = sh.contactos.filter(c => c.numeros.length); sh.preguntar({ titulo: "Contactos", texto: l.length ? "" : "Todavía no hay contactos con número.", opciones: l.length ? l.map(c => ({ n: c.nombre, d: c.numeros[0][0], f: () => agregar({ k: "atajo", tipo: "contacto", n: c.nombre, u: c.numeros[0][0] }) })) : undefined, aceptar: l.length ? "" : "Entendido" }) } },
            { n: "Página web", i: Iconos.mundo, f: () => sh.preguntar({ titulo: "Página web", campo: { pista: "ejemplo.com" }, aceptar: "Agregar", hacer: v => { v = v.trim(); if (!/^[^\s/]+\.[^\s]+$/.test(v.replace(/^https?:\/\//, ""))) { sh.avisar("Esa dirección no es válida."); return } const u = /^https?:\/\//.test(v) ? v : "https://" + v; agregar({ k: "atajo", tipo: "web", n: u.replace(/^https?:\/\/(www\.)?/, "").split("/")[0], u: u }) } }) }] })
    }
    // Suelta lo que se movía en su destino.
    function soltar() {
        const t = toma, m = meta; toma = null; meta = null
        if (!m || (m.zona === t.zona && m.n === t.n && m.i === t.i && !m.junta)) return
        const d = copia(), de = t.zona === "muelle" ? d.muelle : d.paginas[t.n], a = m.zona === "muelle" ? d.muelle : (d.paginas[m.n] = d.paginas[m.n] || [])
        if (m.zona === "muelle" && t.it.k === "widget") { sh.avisar("Los widgets no caben en la barra de abajo."); return }
        if (m.zona === "muelle" && t.zona !== "muelle" && !m.junta && muelle.length >= 5) { sh.avisar("La barra de abajo admite cinco."); return }
        const x = de.splice(t.i, 1)[0]; let i = m.i; if (de === a && t.i < i) i--
        if (m.junta) { const o = a[i], ids = o.k === "carpeta" ? o.v : [o.id]; a[i] = { k: "carpeta", n: o.k === "carpeta" ? o.n : "Carpeta", v: ids.concat(x.k === "carpeta" ? x.v : [x.id]).filter((z, q, l) => l.indexOf(z) === q) } }
        else a.splice(i, 0, x)
        guardar(d)
    }
    function destino(x, y) {
        const g = golpe(x, y), propio = g && g.zona === toma.zona && g.n === toma.n && g.i === toma.i
        if (!g) { const h = hojas[pag]; return { zona: "pag", n: h ? h.n : dis.paginas.length, i: h ? (h.v.length ? Math.max(...h.v.map(q => q.i)) + 1 : 0) : 0, x: -1 } }
        if (propio) return { zona: g.zona, n: g.n, i: g.i, x: -1 }
        const k = (x - g.x) / g.w, apps = t => t && (t.k === "app" || t.k === "carpeta")
        if (apps(toma.it) && apps(g.it) && k > 0.25 && k < 0.75) return { zona: g.zona, n: g.n, i: g.i, junta: true, x: g.x, y: g.y, w: g.w, h: g.h }
        return { zona: g.zona, n: g.n, i: g.i + (k >= 0.5 && g.it ? 1 : 0), x: k >= 0.5 ? g.x + g.w - 2 : g.x - 2, y: g.y, w: 4, h: g.h - 10 }
    }

    Estado { id: e; visible: !p.editando && (!p.sh || (p.sh.appsProgreso <= 0.001 && p.sh.recientesProgreso <= 0.001)); sh: p.sh; tinta: Tema.sobreFondo; width: parent.width; onToque: p.sh.panel = true
        onArrastrar: dy => p.sh.arrastrarPanel(dy / (p.height * 0.55))
        onSoltarArrastre: dy => p.sh.soltarPanel(dy > 55 || p.sh.panelProgreso > 0.25)
        onCancelarArrastre: p.sh.soltarPanel(false) }
    Item {
        id: marco; x: 0; y: 0; width: parent.width; height: p.yM; clip: false
        Item {
            id: tira
            property real arrastre: 0
            x: -p.pag * p.width + arrastre; height: parent.height
            Behavior on x { enabled: !ges.pressed; NumberAnimation { duration: Tema.medio; easing.type: Easing.OutCubic } }
            Repeater { model: p.hojas
                Item { id: ho; required property var modelData; required property int index; x: index * p.width; width: p.width; height: p.yM; visible: Math.abs(index - p.pag) <= 1
                    Repeater { model: ho.modelData.v
                        Item { id: ce; required property var modelData; readonly property var it: modelData.it; readonly property var r: p.lugar(modelData)
                            readonly property bool movida: !!p.toma && p.toma.zona === "pag" && p.toma.n === ho.modelData.n && p.toma.i === modelData.i
                            x: r.x; y: r.y; width: r.w; height: r.h; opacity: movida ? 0.25 : p.pulsada === ho.modelData.n * 1000 + modelData.i ? 0.65 : 1
                            Loader { anchors.fill: parent; active: true; sourceComponent: ce.it.k === "widget" ? cw : cc
                                Component { id: cw; Item { property alias pieza: wd; Widget { id: wd; anchors { fill: parent; margins: 5; bottomMargin: 16 } sh: p.sh; cual: ce.it.w; anchoC: ce.modelData.w; altoC: ce.modelData.a } } }
                                Component { id: cc; CeldaInicio { sh: p.sh; it: ce.it; tinta: Tema.sobreFondo } }
                                onLoaded: ce.dentro = item }
                            property var dentro: null
                            Rectangle { visible: p.editando && !ce.movida; x: ce.it.k === "widget" ? -1 : (parent.width - 62) / 2 - 10; y: ce.it.k === "widget" ? -1 : -8; width: 28; height: 28; radius: 14; color: Tema.hojaSolida; border.width: 2; border.color: Tema.texto; property string nombre: "Quitar " + p.nombreDe(ce.it); Rectangle { anchors.centerIn: parent; width: 12; height: 2.4; color: Tema.texto } } } } } } }
    }
    function nombreDe(it) { return it.k === "app" ? (sh.appPorId(it.id) || {}).nombre || "" : it.n || (Catalogo.widget(sh, it.w) || {}).nombre || "" }
    // Puntos de página; con una sola, una flecha hacia todas las apps.
    Item { y: p.yM - 26; width: parent.width; height: 26
        Row { visible: p.hojas.length > 1; anchors.centerIn: parent; spacing: 8; Repeater { model: p.hojas.length; Rectangle { required property int index; width: index === p.pag ? 20 : 7; height: 7; radius: 4; color: Tema.sobreFondo; opacity: index === p.pag ? 1 : 0.55
            Behavior on width { NumberAnimation { duration: Tema.corto; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Tema.corto } } } } }
        Trazo { visible: p.hojas.length < 2; anchors.centerIn: parent; width: 24; height: 24; d: "M6 14.5l6-6 6 6"; grueso: 2.2; color: Tema.sobreFondo } }
    Pieza { id: m; y: p.yM; anchors.horizontalCenter: parent.horizontalCenter; r: 34; width: parent.width - 24; height: 90; color: Tema.muelle
        Row { y: 14; width: parent.width; Repeater { model: p.muelle; Item { required property var modelData; width: m.width / Math.max(1, p.muelle.length); height: 66; opacity: p.toma && p.toma.zona === "muelle" && p.toma.i === modelData.i ? 0.25 : p.pulsada === 900000 + modelData.i ? 0.65 : 1; CeldaInicio { anchors.fill: parent; sh: p.sh; it: modelData.it; nombre: false }
            Rectangle { visible: p.editando; x: (parent.width - 62) / 2 - 10; y: -8; width: 28; height: 28; radius: 14; color: Tema.hojaSolida; border.width: 2; border.color: Tema.texto; property string nombre: "Quitar " + p.nombreDe(modelData.it); Rectangle { anchors.centerIn: parent; width: 12; height: 2.4; color: Tema.texto } } } } } }
    Rectangle { visible: !!p.meta && p.meta.x >= 0; x: p.meta ? p.meta.x : 0; y: p.meta ? p.meta.y || 0 : 0; width: p.meta ? p.meta.w || 0 : 0; height: p.meta ? p.meta.h || 0 : 0; radius: p.meta && p.meta.junta ? 22 : 2; color: p.meta && p.meta.junta ? "transparent" : Tema.sol; border.width: p.meta && p.meta.junta ? 3 : 0; border.color: Tema.sol }
    MouseArea {
        id: ges
        anchors { fill: parent; topMargin: 48; bottomMargin: 32 } preventStealing: true
        property real xa; property real ya; property real xu; property real yu; property var g: null; property string modo: ""
        function py(e) { return e.y + 48 }
        function levantar() { p.editando = true; modo = "mueve"; p.pulsada = -1; p.toma = g; fantasma.x = xu - 45; fantasma.y = yu - 45 }
        onPressed: e => { xa = xu = e.x; ya = yu = py(e); g = p.golpe(xa, ya); if (g && !g.it) g = null; modo = ""; p.pulsada = p.clave(g); quieto.restart() }
        onPositionChanged: e => {
            xu = e.x; yu = py(e); const dx = xu - xa, dy = yu - ya
            if (modo === "mueve") { fantasma.x = xu - 45; fantasma.y = yu - 45; p.meta = p.destino(xu, yu); if (xu < 22 || xu > p.width - 22) { if (!borde.running) borde.start() } else borde.stop(); return }
            if (modo === "menu") { if (Math.hypot(dx, dy) > 16 && g) { p.sh.cerrarPregunta(); levantar() } return }
            if (modo === "" && Math.hypot(dx, dy) > 12) { quieto.stop(); p.pulsada = -1; if (p.editando && g) levantar(); else modo = Math.abs(dx) > Math.abs(dy) ? "lado" : "alto" }
            if (modo === "lado") tira.arrastre = (p.pag === 0 && dx > 0) || (p.pag === p.hojas.length - 1 && dx < 0) ? dx / 3 : dx
            else if (modo === "alto" && !p.editando) {
                if (dy < 0) { if (p.sh.panelArrastre) p.sh.soltarPanel(false); p.sh.arrastrarApps(-dy / (p.height * 0.55)) }
                else if (dy > 0) { if (p.sh.appsArrastre) p.sh.soltarApps(false); p.sh.arrastrarPanel(dy / (p.height * 0.55)) }
            }
        }
        onReleased: {
            quieto.stop(); borde.stop(); p.pulsada = -1; const dx = xu - xa, dy = yu - ya
            if (modo === "mueve") p.soltar()
            else if (modo === "lado") { tira.arrastre = 0; if (dx < -50 && p.pag < p.hojas.length - 1) p.pag++; else if (dx > 50 && p.pag > 0) p.pag-- }
            else if (modo === "alto") { if (!p.editando) { if (p.sh.appsArrastre) p.sh.soltarApps(-dy > 55 || p.sh.appsProgreso > 0.22); else if (p.sh.panelArrastre) p.sh.soltarPanel(dy > 55 || p.sh.panelProgreso > 0.22); else if (dy < -60) p.sh.ir("apps"); else if (dy > 60) p.sh.panel = true } }
            else if (modo === "") {
                if (p.editando) { if (!g) p.editando = false; else { const izq = g.it.k === "widget" ? g.x : g.x + (g.w - 62) / 2; if (xa < izq + 26 && ya < g.y + 26) p.quitar(g); else p.menu(g) } }
                else if (!g) { if (ya > p.yM - 30 && ya < p.yM && p.hojas.length < 2) p.sh.ir("apps") }
                else if (g.it.k === "widget") { const c = p.widgetEn(g); if (c && !c.tocar(xa - g.x - 5, ya - g.y - 5)) c.abrir() }
                else p.abrirItem(g.it)
            }
            modo = ""
        }
        onCanceled: { quieto.stop(); borde.stop(); modo = ""; p.toma = null; p.meta = null; p.pulsada = -1; tira.arrastre = 0; if (p.sh.appsArrastre) p.sh.soltarApps(false); if (p.sh.panelArrastre) p.sh.soltarPanel(false) }
        Timer { id: quieto; interval: 450; onTriggered: { p.pulsada = -1; if (p.editando) { if (ges.g) ges.levantar(); return } ges.modo = "menu"; if (ges.g) p.menu(ges.g); else { p.editando = true; ges.modo = "nada" } } }
        // Llevar algo al borde pasa de página; más allá de la última crea una nueva.
        Timer { id: borde; interval: 650; repeat: true; onTriggered: { if (ges.xu < 22) { if (p.pag) p.pag-- } else if (p.pag < p.hojas.length - 1) p.pag++; else if (p.hojas[p.pag].v.length > 1 || p.hojas[p.pag].n !== p.toma.n) { p.sh.paginaNueva(); p.pag = p.hojas.length - 1 } p.meta = p.destino(ges.xu, ges.yu) } }
    }
    function widgetEn(g) { for (const h of tira.children) if (h.modelData && h.modelData.n === g.n) for (const c of h.children) if (c.modelData && c.modelData.i === g.i && c.dentro) return c.dentro.pieza; return null }
    Item { id: fantasma; visible: !!p.toma; width: 90; height: 90; scale: 1.12; opacity: 0.95
        CeldaInicio { visible: !!p.toma && p.toma.it.k !== "widget"; anchors.fill: parent; sh: p.sh; it: p.toma && p.toma.it.k !== "widget" ? p.toma.it : ({ k: "" }); nombre: false }
        Pieza { visible: !!p.toma && p.toma.it.k === "widget"; anchors.fill: parent; color: Tema.p.card; Texto { anchors.centerIn: parent; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; text: p.toma ? p.nombreDe(p.toma.it) : ""; t: 14; font.weight: Font.DemiBold } } }
    Row { visible: p.editando; y: 2; x: 12; width: parent.width - 24; spacing: 8
        Repeater { model: [["Agregar", () => p.menuAgregar()], ["Fondo", () => p.sh.ajustar("apariencia")], ["Listo", () => p.editando = false]]
            Boton { required property var modelData; required property int index; width: (parent.width - 16) / 3; implicitHeight: 48; height: 48; texto: modelData[0]; color: index === 2 ? Tema.sol : Tema.p.card; tinta: index === 2 ? Tema.tinta : Tema.texto; onToque: modelData[1]() } } }
    Pildora { id: b; visible: !carpeta.visible; anchors { bottom: parent.bottom; left: parent.left; right: parent.right } sh: p.sh; tinta: Tema.sobreFondo; onInicio: { if (p.editando) p.editando = false; else if (p.pag) p.pag = 0; else p.sh.ir("apps") } onRecientes: p.sh.ir("recientes") }
    // Carpeta abierta
    Item { id: carpeta; anchors.fill: parent
        property bool abierta: false
        property real prog: abierta ? 1 : 0
        Behavior on prog { NumberAnimation { duration: Tema.corto; easing.type: Easing.OutCubic } }
        visible: abierta || prog > 0.001
        property var it: ({ n: "", v: [] })
        function abrir(x) { it = x; abierta = true }
        // Al ocultarse se vacía la lista y desaparece la celda tocada: la app se recibe antes.
        function usar(a) { abierta = false; p.sh.abrir(a) }
        readonly property var lista: visible ? it.v.map(id => p.sh.appPorId(id)).filter(a => a) : []
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.45 * carpeta.prog } MouseArea { anchors.fill: parent; onClicked: carpeta.abierta = false }
        Pieza { anchors.centerIn: parent; width: parent.width - 40; r: 34; color: Tema.hojaSolida; height: Math.min(parent.height - 160, tn.height + gc2.contentHeight + 56)
            scale: 0.90 + 0.10 * carpeta.prog; opacity: carpeta.prog
            MouseArea { anchors.fill: parent }
            Texto { id: tn; x: 22; y: 18; width: parent.width - 44; text: carpeta.it.n; t: 22; font.weight: Font.Bold }
            GridView { id: gc2; clip: true; anchors { fill: parent; topMargin: tn.height + 34; leftMargin: 10; rightMargin: 10; bottomMargin: 12 } boundsBehavior: Flickable.StopAtBounds; cellWidth: Math.floor(width / (p.cols - 1)); cellHeight: p.alto + 6; model: carpeta.lista
                delegate: CeldaApp { required property var modelData; app: modelData; width: gc2.cellWidth; onToque: carpeta.usar(modelData); onLarga: p.sh.menuApp(modelData, [{ n: "Sacar de la carpeta", i: Iconos.deshacer, f: () => p.sacar(carpeta.it, modelData.id) }]) } } }
        onVisibleChanged: if (!visible) it = { n: "", v: [] } }
    function sacar(it, id) {
        const d = copia(), igual = x => x.k === "carpeta" && x.n === it.n && x.v.join() === it.v.join(); carpeta.abierta = false
        for (const l of [d.muelle].concat(d.paginas)) { const i = l.findIndex(igual); if (i < 0) continue; l[i].v = l[i].v.filter(x => x !== id); (l === d.muelle ? d.paginas[0] : l).push({ k: "app", id: id }); break }
        guardar(d)
    }
}
