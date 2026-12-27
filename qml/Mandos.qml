pragma Singleton
import QtQuick
import "."
// Botones del panel: qué muestran y qué hacen. Se eligen y ordenan en el propio panel.
QtObject {
    readonly property var todos: ["wifi", "datos", "bt", "cast", "linterna", "nm", "avion", "compartir", "ahorro", "oscuro", "captura", "grabar", "girar", "ubicacion", "nfc", "silencio", "alarma"]
    // { n: nombre, i: dibujo, v: encendido, s: estado, larga: sección de Ajustes, momento: no se queda encendido }
    function de(k, sh, on) {
        const r = sh.red, m = sh.modem, e = sh.estado
        switch (k) {
        case "wifi": return { n: "Wi-Fi", i: Tema.trazo("wifi"), v: on("wifi", r.wifi), s: on("wifi", r.wifi) ? r.ssid || "Sin conectar" : "Apagado", larga: "wifi" }
        case "datos": return { n: "Datos", i: Tema.trazo("datos"), v: on("datos", r.datos), larga: "sim", s: on("datos", r.datos) ? (m.datos ? m.operador || "Conectado" : r.fase === "conectando" ? "Conectando…" : r.fase === "viaje" ? "En itinerancia" : r.fase === "sin_red" ? "Sin red" : "Sin conectar") : "Apagados" }
        case "bt": return { n: "Bluetooth", i: Tema.trazo("bt"), v: on("bt", r.bt), s: on("bt", r.bt) ? r.bt_nombre || "Encendido" : "Apagado", larga: "bluetooth" }
        case "cast": return { n: "Transmitir", i: Tema.trazo("Transmitir"), v: false, s: "Buscar pantallas" }
        case "linterna": return { n: "Linterna", i: Tema.trazo("luz"), v: on("linterna", e.linterna), s: on("linterna", e.linterna) ? "Encendida" : "Apagada" }
        case "nm": return { n: "No molestar", i: Tema.trazo("nm"), v: sh.noMolestar, s: sh.nmHora ? "Por horario" : sh.noMolestar ? "Encendido" : "Apagado", larga: "avisos" }
        case "avion": return { n: "Modo avión", i: "M12 3c1 0 1.500 1.200 1.500 2.500V10l7 4.500v2l-7-2v4l2 1.500V21L12 20l-3.500 1v-1l2-1.500v-4l-7 2v-2l7-4.500V5.500C10.500 4.200 11 3 12 3z", v: on("avion", e.avion), s: on("avion", e.avion) ? "Encendido" : "Apagado" }
        case "compartir": return { n: "Compartir red", i: "M12 13.500a1.500 1.500 0 1 0 0-3 1.500 1.500 0 0 0 0 3zM8.500 15.500a5 5 0 1 1 7 0M5.800 18.200a8.800 8.800 0 1 1 12.400 0", v: on("compartir", r.compartir), s: on("compartir", r.compartir) ? "Encendido" : "Apagado", larga: "compartir" }
        case "ahorro": return { n: "Ahorro", i: Tema.trazo("Batería"), v: on("ahorro", e.ahorro), s: on("ahorro", e.ahorro) ? "Encendido" : "Apagado", larga: "bateria" }
        case "oscuro": return { n: "Modo oscuro", i: "M12 4a8 8 0 1 0 0 16zM12 4a8 8 0 0 1 0 16", v: Tema.oscuro, s: Tema.a.modo === "auto" ? "Automático" : Tema.oscuro ? "Encendido" : "Apagado", larga: "apariencia" }
        case "captura": return { n: "Captura", i: "M4 8V4h4M16 4h4v4M20 16v4h-4M8 20H4v-4M9 9h6v6H9z", v: false, s: "Guardar la pantalla" }
        case "grabar": return { n: "Grabar pantalla", i: "M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6z", v: !!e.grabando, s: e.grabando ? "Grabando" : "Apagado" }
        case "girar": return { n: "Girar", i: "M19 12a7 7 0 1 1-2-5M19 4v4h-4M9.500 9.500h5v5h-5z", v: on("girar", e.girar), s: on("girar", e.girar) ? "Automático" : "Fijo en vertical" }
        case "ubicacion": return { n: "Ubicación", i: Iconos.lugar, v: on("ubicacion", e.ubicacion), s: on("ubicacion", e.ubicacion) ? "Encendida" : "Apagada", larga: "privacidad" }
        case "nfc": return { n: "NFC", i: Iconos.nfc, v: on("nfc", e.nfc), s: on("nfc", e.nfc) ? "Encendido" : "Apagado", larga: "nfc" }
        case "silencio": return { n: "Silencio", i: "M4 9.500v5h3.500l4.500 4v-13l-4.500 4zM16 9.500l5 5M21 9.500l-5 5", v: on("silencio", e.mudo), s: on("silencio", e.mudo) ? "Sin sonido" : "Con sonido", larga: "sonido" }
        case "alarma": return { n: "Alarma", i: Iconos.alarma, v: sh.proxima > 0, s: sh.proxima ? Fecha.corta(new Date(sh.proxima * 1000)) : "Ninguna" }
        }
        return null
    }
    // Estos solo aparecen si el equipo puede cumplirlos.
    function sirve(k, sh) { const p = sh.estado.puede || {}; return p[k] !== false }
    function usar(k, sh, cambiar, prende) {
        if (k === "cast") sh.abrirPropia("Transmitir"); else if (k === "nm") { if (sh.nmHora && !sh.nmMano) { Tema.poner("nmHora", "no"); sh.avisar("Se quitó el horario de No molestar.") } else sh.nmMano = !sh.nmMano }
        else if (k === "oscuro") Tema.poner("modo", Tema.oscuro ? "claro" : "oscuro")
        else if (k === "captura") sh.capturar()
        else if (k === "grabar") { sh.panel = false; nucleo.orden({ o: "grabar", v: !sh.estado.grabando }) }
        else if (k === "alarma") sh.abrirPropia("Reloj")
        else cambiar(k, prende)
    }
}
