pragma Singleton
import QtQuick
import "datos.js" as Datos

// Único lugar con colores, medidas y duraciones. Los ajustes del usuario se aplican aquí.
QtObject {
    id: t
    readonly property var fabrica: ({ modo: "claro", tono: "cobalto", lista: "cuadricula", forma: "mosaico", nombres: "si", transp: 0, fondo: "piezas", texto: "normal", contraste: "no", h12: "no",
        imagen: "", recientes: "horizontal", fijas: [], avisos: "app", reloj: "grande", atajos: ["linterna", "Cámara"], bloqueo: ["reloj"], reposo: 120,
        panel: ["wifi", "datos", "bt", "cast", "linterna", "nm"] })
    property var a: fabrica
    function cargar(v) { a = Object.assign({}, fabrica, v) }
    function poner(k, v) { const n = Object.assign({}, a), c = {}; n[k] = v; c[k] = v; a = n; nucleo.orden({ o: "ajustes", v: c }) }
    readonly property bool h12: a.h12 === "si"
    readonly property string imagen: a.fondo === "imagen" && a.imagen && !alto ? "file://" + encodeURI(a.imagen).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""
    property int reloj: new Date().getHours()
    readonly property bool oscuro: a.modo === "oscuro" || (a.modo === "auto" && (reloj >= 19 || reloj < 7))
    readonly property bool alto: a.contraste === "si"
    readonly property var p: {
        const b = Object.assign({}, (Datos.PALETAS[a.tono] || Datos.PALETAS.cobalto)[oscuro ? 1 : 0])
        if (alto) Object.assign(b, oscuro
            ? { w0: "#000000", ink: "#FFFFFF", muted: "#FFFFFF", card: "#000000", sheet: "#000000", field: "#000000", off: "#000000", on: "#FFFFFF", onFg: "#000000", dock: "#000000", keyBg: "#2A2A2A", kbBg: "#000000", kp: "#2A2A2A", ka: "#000000", edge: "#FFFFFF" }
            : { ink: "#000000", muted: "#000000", card: "#FFFFFF", sheet: "#FFFFFF", field: "#FFFFFF", off: "#FFFFFF", dock: "#000000", keyBg: "#000000", kbBg: "#C9C9C9", kp: "#FFFFFF", ka: "#EDEDED", edge: "#000000" })
        if (alto || a.fondo === "liso") { b.w1 = b.w0; b.w2 = b.w0 }
        return b
    }
    function velo(c) { const q = Qt.color(c); return Qt.rgba(q.r, q.g, q.b, alto ? 1 : 1 - a.transp / 100) }
    readonly property color fondo: p.w0
    readonly property color pieza1: p.w1
    readonly property color pieza2: p.w2
    readonly property color texto: p.ink
    readonly property color suave: !alto && a.transp > 10 ? p.ink : p.muted
    readonly property color tarjeta: velo(p.card)
    readonly property color hoja: velo(p.sheet)
    readonly property color hojaSolida: p.sheet
    readonly property color campo: p.field
    readonly property color apagado: p.off
    readonly property color encendido: p.on
    readonly property color sobreEncendido: p.onFg
    readonly property color muelle: velo(p.dock)
    readonly property color teclaPin: p.keyBg
    readonly property color teclado: p.kbBg
    readonly property color tecla: p.kp
    readonly property color teclaAlt: p.ka
    readonly property color borde: p.edge
    readonly property color sobreFondo: "#FFFFFF"
    readonly property color sol: "#F5B82E"
    readonly property color solClaro: "#FFD978"
    readonly property color tinta: "#12256B"
    readonly property color seguir: alto ? "#0E4F3A" : "#1F7A5C"
    readonly property color parar: alto ? "#8A1C35" : "#B8324F"
    readonly property color malo: oscuro ? (alto ? "#FFC2CB" : "#FFB3BE") : (alto ? "#8A1C35" : "#A32843")
    readonly property int linea: alto ? 2 : 0
    readonly property real escala: ({ normal: 1, grande: 1.2, enorme: 1.5 })[a.texto] || 1
    function f(x) { const k = escala - 1; return Math.round(x + k * (x <= 18 ? x : x < 48 ? 18 * (1 - (x - 18) / 30) : 0)) }
    readonly property int columnas: escala > 1.3 ? 3 : 4
    readonly property bool quieto: a.quieto === "si" || a.ahorro === true
    readonly property int corto: quieto ? 1 : 160
    readonly property int medio: quieto ? 1 : 240
    readonly property var iconos: ({ azul: ["#4C74DE", "#6D90EC", "#FFFFFF"], sol: ["#F5B82E", "#FFD978", "#12256B"], verde: ["#1F7A5C", "#145A43", "#FFFFFF"], cielo: ["#A9C6F5", "#D3E2FB", "#12256B"], loza: ["#FFFFFF", "#D3E2FB", "#12256B"], grana: ["#B8324F", "#D45872", "#FFFFFF"] })
    function icono(c) {
        // Un icono del color del tema se perdería contra el fondo.
        if (c === "verde" && a.tono === "verde") c = "cielo"
        if (c === "grana" && a.tono === "grana") c = "azul"
        return iconos[c] || iconos.loza
    }
    function hay(n) { return !!Datos.ICONOS[n] }
    function trazo(n) { return Datos.ICONOS[n] || Datos.ICONOS["Todas las apps"] }
    function colorDe(n) { return Datos.COLOR_APP[n] || "loza" }
    readonly property var piezasAvatar: ["#F5B82E", "#A9C6F5", "#FFFFFF", "#D45872", "#6D90EC"]
}
