pragma Singleton
import QtQuick
import "."

// Estado del teclado mínimo embebido en la Shell (pantalla de bloqueo y diálogos internos).
QtObject {
    property var campo: null
    readonly property bool abierto: campo !== null
    property int mayus: 0
    property bool simbolos: false
    readonly property int alto: 272
    function abrir(c) { campo = c; simbolos = false; mayus = c.secreto || c.valor.length ? 0 : (c.frase && Tema.a.teclaMayus !== "no" ? 1 : 0) }
    function cerrar() { campo = null }
    function esconder() { campo = null }
    function escribir(x) {
        if (!campo) return
        const y = mayus ? x.toLocaleUpperCase() : x
        campo.valor += y
        if (mayus === 1) mayus = 0
        if (!campo.secreto && campo.frase && Tema.a.teclaMayus !== "no" && mayus === 0 && /[.!?] $/.test(campo.valor.slice(-2))) mayus = 1
    }
    function borrar() { if (campo) campo.valor = [...campo.valor].slice(0, -1).join("") }
    function listo() { const c = campo; cerrar(); if (c) c.aceptar() }
}
