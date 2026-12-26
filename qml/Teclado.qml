pragma Singleton
import QtQuick
import "."

// Estado del teclado propio. El texto vive en el campo que lo pidió.
QtObject {
    property var campo: null
    readonly property bool abierto: campo !== null
    // Escribe en la app del sistema que está delante, si la Shell no pidió el teclado.
    property bool externo: false
    property bool activo: false          // la app tiene un campo de texto en uso
    property bool pedido: false          // lo sacó la persona con el botón
    function sacar() { externo = true; pedido = true }
    function soltar() { externo = false; activo = false; pedido = false }
    readonly property bool fuera: externo && campo === null
    signal enviar(var orden)
    property int mayus: 0
    property bool frases: false
    property bool simbolos: false
    function abrir(c) { campo = c; simbolos = false; mayus = c.secreto || c.valor.length ? 0 : (c.frase && Tema.a.teclaMayus !== "no" ? 1 : 0); rastro = "" }
    function cerrar() { campo = null }
    function abrirFuera(m) { if (!campo) { simbolos = m.clase === "numero" || m.clase === "pin"; mayus = m.mayus && Tema.a.teclaMayus !== "no" ? 1 : 0; frases = !!m.mayus; rastro = "" } externo = true; activo = true }
    function esconder() { if (campo) campo = null; else { externo = false; pedido = false } }
    // En otras apps no se ve el texto: se recuerdan las dos últimas teclas.
    property string rastro: ""
    property real espacio: 0
    function escribir(x) {
        const libre = campo ? !campo.secreto && campo.frase : externo && frases, t = Date.now()
        if (x === " " && libre && Tema.a.teclaPunto !== "no" && t - espacio < 500 && /[^\s.,;:!?¡¿] $/.test(rastro)) { borrar(); espacio = 0; escribir("."); escribir(" "); return }
        espacio = x === " " ? t : 0
        const y = mayus ? x.toLocaleUpperCase() : x
        if (campo) campo.valor += y
        else if (externo) enviar({ o: "texto", v: y })
        else return
        rastro = (rastro + y).slice(-2)
        if (mayus === 1) mayus = 0
        if (libre && Tema.a.teclaMayus !== "no" && mayus === 0 && /[.!?] $/.test(rastro)) mayus = 1
    }
    function borrar() { rastro = rastro.slice(0, -1); if (fuera) enviar({ o: "tecla", v: "borrar" }); else if (campo) campo.valor = [...campo.valor].slice(0, -1).join("") }
    function listo() { if (fuera) { enviar({ o: "tecla", v: "intro" }); return } const c = campo; cerrar(); if (c) c.aceptar() }
}
