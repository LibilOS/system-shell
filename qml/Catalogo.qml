pragma Singleton
import QtQuick

// Une las apps del equipo con los nombres e iconos de Mosaico, y conoce los widgets.
QtObject {
    readonly property var conocidas: ({
        "sm.puri.Chatty.desktop": "Mensajes", "org.mozilla.firefox-esr.desktop": "Navegador", "firefox-esr.desktop": "Navegador", "org.gnome.Snapshot.desktop": "Cámara",
        "org.gnome.Loupe.desktop": "Galería", "com.github.neithern.g4music.desktop": "Música", "org.gnome.Maps.desktop": "Mapas",
        "org.gnome.Calendar.desktop": "Calendario", "org.gnome.clocks.desktop": "Reloj", "org.gnome.Software.desktop": "Tienda",
        "org.gnome.Nautilus.desktop": "Archivos", "org.gnome.TextEditor.desktop": "Notas", "org.gnome.Contacts.desktop": "Contactos",
        "org.gnome.Calculator.desktop": "Calculadora", "org.gnome.Settings.desktop": "Ajustes", "org.gnome.Calls.desktop": "Teléfono", "org.gnome.Console.desktop": "Consola", "org.gnome.Weather.desktop": "Clima"
    })
    // Sin sentido dentro de la Shell.
    readonly property var ocultas: ["mobi.phosh.PhoshTour.desktop", "mobi.phosh.Phrog.desktop", "mobi.phosh.Phoc.desktop", "mobi.phosh.Shell.desktop", "org.libilos.Shell.desktop"]
    // Ya traen sus teclas: el teclado solo sale si se pide.
    readonly property var conTeclas: ["org.gnome.calculator", "org.libilos.calculadora"]
    readonly property var enInicio: ["Galería", "Música", "Video", "Calendario", "Reloj", "Notas", "Archivos", "Mapas", "Calculadora", "Grabadora", "Tienda", "Ajustes"]
    readonly property var enMuelle: ["Teléfono", "Mensajes", "Navegador", "Cámara"]
    function llano(x) { return x.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase() }
    function ordenar(l) {
        const propia = a => a.id.startsWith("org.libilos.")
        const nuestras = l.filter(propia).map(a => a.nombre)
        // Una app propia sustituye a la equivalente del sistema.
        const r = l.filter(a => !ocultas.includes(a.id) && (propia(a) || !nuestras.includes(conocidas[a.id])) && a.id !== "org.gnome.Settings.desktop" && a.id !== "org.gnome.Calls.desktop").map(a => {
            const p = propia(a) ? a.nombre : conocidas[a.id] || ""
            return Object.assign({}, a, { nombre: p || a.nombre, pieza: p, icono: p ? "" : a.icono })
        })
        return r.sort((x, y) => llano(x.nombre) < llano(y.nombre) ? -1 : 1)
    }
    function elegir(apps, nombres) { return nombres.map(n => apps.find(a => a.pieza === n)).filter(a => a) }
    function deVentana(apps, v) {
        const m = x => (x || "").replace(/\.desktop$/, "").toLowerCase(), k = m(v.app)
        return apps.find(a => m(a.id) === k) || apps.find(a => a.clase && m(a.clase) === k) || apps.find(a => m(a.id).split(".").pop() === k) || { id: v.app, nombre: v.titulo || v.app, pieza: "", icono: "" }
    }
    // Inicio de fábrica. Mientras nadie lo cambia, incluye las apps que se vayan instalando de la lista.
    function fabrica(apps) {
        const k = a => ({ k: "app", id: a.id })
        return { muelle: elegir(apps, enMuelle).map(k), paginas: [[{ k: "widget", w: "fecha", c: 2, f: 2 }, { k: "widget", w: apps.some(a => a.pieza === "Clima") ? "clima.ahora" : "transmitir", c: 2, f: 2 }].concat(elegir(apps, enInicio).map(k))] }
    }
    readonly property var propios: [
        { w: "fecha", nombre: "Fecha", forma: "fecha", app: "Calendario" }, { w: "reloj", nombre: "Reloj y alarma", forma: "reloj", app: "Reloj" },
        { w: "musica", nombre: "Lo que suena", forma: "musica", app: "Música", c: 4, f: 1 }, { w: "bateria", nombre: "Batería", forma: "dato", app: "Ajustes" }, { w: "transmitir", nombre: "Transmitir", forma: "transmitir" }]
    function widget(sh, k) {
        const p = propios.find(x => x.w === k)
        if (k === "bateria") { const b = sh.estado.bateria || {}; return Object.assign({}, p, { titulo: "Batería", valor: b.nivel >= 0 ? b.nivel + " %" : "—", detalle: b.carga ? "Cargando" : "En uso", trazo: "M3 8h15v8H3zM21 11v2M6 11v2M9.500 11v2", id: "org.libilos.Ajustes.desktop", abre: "bateria" }) }
        if (p) return p
        const i = k.indexOf("."), a = sh.widgets[k.slice(0, i)], d = a && a.v[k.slice(i + 1)]
        return d ? Object.assign({ forma: "dato", nombre: "Widget" }, d, { id: a.id }) : null
    }
    // Todos los que se pueden agregar.
    function deApps(sh) { const r = []; for (const a in sh.widgets) for (const k in sh.widgets[a].v) { const d = sh.widgets[a].v[k]; if (!d.oculto) r.push({ w: a + "." + k, nombre: d.nombre || k, c: d.c, f: d.f }) } return r }
}
