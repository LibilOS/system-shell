import QtQuick
import "."
// Crear, cambiar o quitar el PIN o la contraseña. Con clave puesta, primero pide la actual.
Hoja {
    id: p
    readonly property var modo: sh ? sh.claveModo : ({ quitar: false, tipo: "pin" })
    property bool iniciado: false
    property int paso: 1                    // 0 la actual, 1 la nueva, 2 repetirla
    property string actual: ""
    property string nueva: ""
    property string error: ""
    property bool ocupado: false
    readonly property string tipo: paso === 0 && sh ? sh.candadoTipo : modo.tipo
    readonly property bool pin: tipo === "pin"
    readonly property bool frenado: !!sh && paso === 0 && sh.candadoEspera > 0
    titulo: modo.quitar ? "Quitar el bloqueo" : modo.tipo === "pin" ? "PIN" : "Contraseña"
    onShChanged: if (sh && !iniciado) { iniciado = true; paso = sh.candadoTipo !== "" ? 0 : 1 }
    function limpiar() { teclas.limpiar(); campo.valor = "" }
    function facil(s) { const c = [...s].map(x => x.codePointAt(0)); return [-1, 0, 1].some(d => c.every((x, i) => !i || x - c[i - 1] === d)) }
    function revisar(v) {
        if (modo.tipo === "pin") return facil(v) ? "Ese PIN es muy fácil de adivinar. Evita series y repeticiones." : ""
        if ([...v].length < 8) return "Usa al menos ocho caracteres."
        return facil(v) ? "Esa contraseña es muy fácil de adivinar. Evita series y repeticiones." : ""
    }
    function seguir(v) {
        if (ocupado || frenado || !v) return
        error = ""; limpiar()
        if (paso === 0) { actual = v; ocupado = true; nucleo.orden({ o: "comprobar_clave", actual: v }) }
        else if (paso === 1) { error = revisar(v); if (!error) { nueva = v; paso = 2 } }
        else if (v !== nueva) { error = "No coinciden. Escríbela de nuevo.".replace("Escríbela", modo.tipo === "pin" ? "Escríbelo" : "Escríbela"); nueva = ""; paso = 1 }
        else { ocupado = true; nucleo.orden({ o: "poner_clave", tipo: modo.tipo, nueva: nueva, actual: actual }) }
    }
    Connections { target: nucleo; function onEvento(m) {
        if (m.t !== "clave_nueva") return
        p.ocupado = false
        if (!m.ok) { p.error = m.error; if (m.o === "poner") { p.nueva = ""; p.paso = 1 } return }
        if (m.o === "probar") { if (p.modo.quitar) { p.ocupado = true; nucleo.orden({ o: "quitar_clave", actual: p.actual }) } else p.paso = 1; return }
        p.actual = ""; p.nueva = ""; Teclado.cerrar()
        p.sh.avisar(m.o === "quitar" ? "El teléfono quedó sin bloqueo." : p.modo.tipo === "pin" ? "PIN guardado. Se pedirá al apagar la pantalla." : "Contraseña guardada. Se pedirá al apagar la pantalla.")
        p.sh.atras()
    } }
    Texto { width: parent.width; t: 22; font.weight: Font.Bold; horizontalAlignment: p.pin ? Text.AlignHCenter : Text.AlignLeft
        text: p.paso === 0 ? (p.pin ? "Escribe tu PIN actual" : "Escribe tu contraseña actual") : p.paso === 1 ? (p.pin ? "Elige un PIN de seis números" : "Elige una contraseña") : p.pin ? "Repite el PIN" : "Repite la contraseña" }
    // Alto fijo de dos líneas: el teclado no debe moverse bajo el dedo.
    Item { width: parent.width; height: Math.max(sub.height, 46 * Tema.escala)
        Texto { id: sub; width: parent.width; t: 17; horizontalAlignment: p.pin ? Text.AlignHCenter : Text.AlignLeft; color: p.error || p.frenado ? Tema.malo : Tema.suave
        text: p.frenado ? "Demasiados intentos. Espera " + Math.floor(p.sh.candadoEspera / 60) + ":" + String(p.sh.candadoEspera % 60).padStart(2, "0") : p.ocupado ? "Un momento" : p.error ? p.error : p.paso === 1 ? (p.pin ? "Evita series como 123456." : "Ocho caracteres o más. Una frase corta es fácil de recordar.") : p.paso === 2 ? "Memorízalo antes de seguir: sin él no podrás entrar.".replace("Memorízalo", p.pin ? "Memorízalo" : "Memorízala").replace("él", p.pin ? "él" : "ella") : "Es para confirmar que eres tú." } }
    TecladoPin { id: teclas; visible: p.pin; anchors.horizontalCenter: parent.horizontalCenter; espera: p.ocupado || p.frenado; onLleno: v => p.seguir(v) }
    Campo { id: campo; visible: !p.pin; width: parent.width; pista: "Contraseña"; secreto: true; onAceptar: p.seguir(valor) }
    Boton { visible: !p.pin; width: parent.width; texto: p.paso === 2 ? "Guardar" : "Continuar"; enabled: campo.valor.length > 0 && !p.ocupado && !p.frenado; onToque: p.seguir(campo.valor) }
}
