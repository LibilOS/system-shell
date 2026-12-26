pragma Singleton
import QtQuick
import "."
// Fechas y horas como se leen en español.
QtObject {
    readonly property var meses: ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
    readonly property var dias: ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
    function dos(n) { return String(n).padStart(2, "0") }
    function hm(h, m) { return Tema.h12 ? (h % 12 || 12) + ":" + dos(m) + (h < 12 ? " a. m." : " p. m.") : dos(h) + ":" + dos(m) }
    function hora(d) { return hm(d.getHours(), d.getMinutes()) }
    function deSegundos(s) { return new Date(s * 1000) }
    function dia0(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate()) }
    function faltan(d) { return Math.round((dia0(d) - dia0(new Date())) / 86400000) }
    function mayus(t) { return t ? t[0].toUpperCase() + t.slice(1) : t }
    // «Hoy», «Ayer», «Mañana», «lunes 5 de enero» o con el año si es otro.
    function dia(d) { const n = faltan(d); if (n === 0) return "Hoy"; if (n === -1) return "Ayer"; if (n === 1) return "Mañana"; return mayus(dias[d.getDay()]) + " " + d.getDate() + " de " + meses[d.getMonth()] + (d.getFullYear() !== new Date().getFullYear() ? " de " + d.getFullYear() : "") }
    function corta(d) { const n = faltan(d); return n === 0 ? hora(d) : n === -1 ? "Ayer" : d.getDate() + " " + meses[d.getMonth()].slice(0, 3) + (d.getFullYear() !== new Date().getFullYear() ? " " + d.getFullYear() : "") }
    // 3725 -> 1:02:05
    function dura(s) { s = Math.max(0, Math.floor(s)); const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60; return (h ? h + ":" + dos(m) : m) + ":" + dos(s % 60) }
    function enTexto(s) { const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, d = Math.floor(h / 24); return d ? d + (d === 1 ? " día " : " días ") + (h % 24 ? h % 24 + " h" : "") : h ? h + " h " + (m ? m + " min" : "") : m ? m + " min" : "menos de un minuto" }
    function tamano(b) { const u = ["B", "kB", "MB", "GB", "TB"]; let i = 0; while (b >= 1000 && i < 4) { b /= 1000; i++ } return (i && b < 10 ? b.toFixed(1) : Math.round(b)) + " " + u[i] }
}
