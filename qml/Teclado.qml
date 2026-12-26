pragma Singleton
import QtQuick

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
    property bool simbolos: false
    function abrir(c) { campo = c; simbolos = false; mayus = c.secreto || c.valor.length ? 0 : (c.frase ? 1 : 0) }
    function cerrar() { campo = null }
    function abrirFuera(m) { if (!campo) { simbolos = m.clase === "numero" || m.clase === "pin"; mayus = m.mayus ? 1 : 0 } externo = true; activo = true }
    function esconder() { if (campo) campo = null; else { externo = false; pedido = false } }
    function escribir(x) {
        const y = mayus ? x.toLocaleUpperCase() : x
        if (campo) campo.valor += y
        else if (externo) enviar({ o: "texto", v: y })
        else return
        if (mayus === 1) mayus = 0
    }
    function borrar() { if (fuera) enviar({ o: "tecla", v: "borrar" }); else if (campo) campo.valor = [...campo.valor].slice(0, -1).join("") }
    function listo() { if (fuera) { enviar({ o: "tecla", v: "intro" }); return } const c = campo; cerrar(); if (c) c.aceptar() }
}
