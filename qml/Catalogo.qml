pragma Singleton
import QtQuick

// Une las apps del equipo con los nombres e iconos de Mosaico.
QtObject {
    readonly property var conocidas: ({
        "sm.puri.Chatty.desktop": "Mensajes", "org.mozilla.firefox-esr.desktop": "Navegador", "org.gnome.Snapshot.desktop": "Cámara",
        "org.gnome.Loupe.desktop": "Fotos", "com.github.neithern.g4music.desktop": "Música", "org.gnome.Maps.desktop": "Mapas",
        "org.gnome.Calendar.desktop": "Calendario", "org.gnome.clocks.desktop": "Reloj", "org.gnome.Software.desktop": "Tienda",
        "org.gnome.Nautilus.desktop": "Archivos", "org.gnome.TextEditor.desktop": "Notas", "org.gnome.Contacts.desktop": "Contactos",
        "org.gnome.Calculator.desktop": "Calculadora"
    })
    // Sustituidas por las propias de LibilOS, o sin sentido dentro de la Shell.
    readonly property var ocultas: ["org.gnome.Calls.desktop", "org.gnome.Settings.desktop", "mobi.phosh.PhoshTour.desktop", "mobi.phosh.Phrog.desktop", "mobi.phosh.Phoc.desktop", "mobi.phosh.Shell.desktop", "org.libilos.Shell.desktop"]
    readonly property var propias: [{ id: "telefono", nombre: "Teléfono", propia: "telefono" }, { id: "transmitir", nombre: "Transmitir", propia: "transmitir" }, { id: "ajustes", nombre: "Ajustes", propia: "ajustes" }]
    // Ya traen sus teclas: el teclado solo sale si se pide.
    readonly property var conTeclas: ["org.gnome.calculator"]
    readonly property var enInicio: ["Fotos", "Música", "Mapas", "Calendario", "Reloj", "Tienda", "Archivos", "Notas", "Contactos", "Calculadora", "Transmitir", "Ajustes"]
    readonly property var enMuelle: ["Teléfono", "Mensajes", "Navegador", "Cámara"]
    function llano(x) { return x.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase() }
    function ordenar(l) {
        const r = l.filter(a => !ocultas.includes(a.id)).map(a => conocidas[a.id]
            ? { id: a.id, nombre: conocidas[a.id], pieza: conocidas[a.id], icono: "" }
            : { id: a.id, nombre: a.nombre, pieza: "", icono: a.icono })
        const p = propias.map(a => Object.assign({ pieza: a.nombre, icono: "" }, a))
        return r.concat(p).sort((x, y) => llano(x.nombre) < llano(y.nombre) ? -1 : 1)
    }
    function elegir(apps, nombres) { return nombres.map(n => apps.find(a => a.pieza === n)).filter(a => a) }
    function deVentana(apps, v) {
        const m = x => x.replace(/\.desktop$/, "").toLowerCase(), k = m(v.app)
        return apps.find(a => m(a.id) === k) || apps.find(a => m(a.id).split(".").pop() === k) || { id: v.app, nombre: v.titulo || v.app, pieza: "", icono: "" }
    }
}
