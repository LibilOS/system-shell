import QtQuick
import "."
// Tapa todo mientras el teléfono está bloqueado. No muestra apps, contactos ni el texto de los avisos.
Rectangle {
    id: p
    property var sh
    property bool probando: false
    property string error: ""
    property bool emergencia: false
    readonly property var dias: ["Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"]
    readonly property var meses: ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
    readonly property bool pin: sh.candadoTipo === "pin"
    readonly property bool lista: sh.candadoTipo !== ""
    color: Tema.fondo
    function vaciar() { teclas.limpiar(); clave.valor = ""; clave.ver = false; error = ""; probando = false; emergencia = false; if (Teclado.campo === clave) Teclado.cerrar() }
    onVisibleChanged: vaciar()
    function probar(v) { if (probando || sh.candadoEspera > 0 || !v) return; probando = true; error = ""; nucleo.orden({ o: "desbloquear", clave: v }) }
    Connections { target: nucleo; function onEvento(m) { if (m.t !== "clave") return; p.probando = false; teclas.limpiar(); clave.valor = ""; if (!m.ok) p.error = m.error === "No coincide." ? (p.pin ? "PIN incorrecto." : "Contraseña incorrecta.") : m.error } }
    Connections { target: p.sh; function onApagadaChanged() { p.vaciar() } }
    readonly property int quedan: 5 - sh.candadoFallos
    readonly property string mensaje: !lista ? "No se pudo comprobar el bloqueo. Reintentando."
        : sh.candadoEspera > 0 ? "Demasiados intentos. Espera " + Math.floor(sh.candadoEspera / 60) + ":" + String(sh.candadoEspera % 60).padStart(2, "0")
        : probando ? "Comprobando"
        : error ? error + (sh.candadoFallos > 0 && quedan > 0 ? (quedan === 1 ? " Queda 1 intento antes de una espera." : " Quedan " + quedan + " intentos antes de una espera.") : "")
        : pin ? "Escribe tu PIN" : "Escribe tu contraseña"
    Fondo { anchors.fill: parent }
    MouseArea { anchors.fill: parent }
    Estado { id: e; sh: p.sh; width: parent.width; tinta: Tema.sobreFondo }
    Column { id: reloj; anchors { top: e.bottom; topMargin: Teclado.abierto ? 4 : 18 } x: 24; width: parent.width - 48
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Qt.formatTime(p.sh.hora, "h:mm"); font.pixelSize: 84; font.weight: Font.Bold; color: Tema.sobreFondo }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: p.dias[p.sh.hora.getDay()] + " " + p.sh.hora.getDate() + " de " + p.meses[p.sh.hora.getMonth()]; t: 18; font.weight: Font.DemiBold; color: Tema.sobreFondo }
        Texto { visible: p.sh.notas.length > 0; width: parent.width; horizontalAlignment: Text.AlignHCenter; topPadding: 6; text: p.sh.notas.length === 1 ? "1 notificación" : p.sh.notas.length + " notificaciones"; t: 16; color: Tema.sobreFondo } }
    Texto { id: msj; anchors { top: p.pin ? undefined : reloj.bottom; topMargin: 26; bottom: p.pin ? teclas.top : undefined; bottomMargin: 22 } x: 28; width: parent.width - 56; horizontalAlignment: Text.AlignHCenter; t: 18; font.weight: Font.DemiBold; color: Tema.sobreFondo; text: p.mensaje; Accessible.role: Accessible.StaticText; Accessible.name: text }
    TecladoPin { id: teclas; visible: p.lista && p.pin; anchors { bottom: pie.top; bottomMargin: 18; horizontalCenter: parent.horizontalCenter } punto: Tema.sobreFondo; espera: p.probando || p.sh.candadoEspera > 0; onLleno: v => p.probar(v) }
    Column { visible: p.lista && !p.pin; anchors { top: msj.bottom; topMargin: 18 } x: 24; width: parent.width - 48; spacing: 12
        Campo { id: clave; width: parent.width; pista: "Contraseña"; secreto: true; enabled: !p.probando && p.sh.candadoEspera <= 0; onAceptar: p.probar(valor) }
        Boton { width: parent.width; texto: "Desbloquear"; color: enabled ? Tema.sol : Tema.teclaPin; tinta: enabled ? Tema.tinta : "#FFFFFF"; enabled: clave.valor && clave.enabled; onToque: p.probar(clave.valor) } }
    Item { id: pie; anchors { bottom: parent.bottom; bottomMargin: 14; horizontalCenter: parent.horizontalCenter } width: em.width + 40; height: 52
        Texto { id: em; anchors.centerIn: parent; text: "Llamada de emergencia"; font.weight: Font.DemiBold; color: Tema.sobreFondo; wrapMode: Text.NoWrap }
        Accessible.role: Accessible.Button; Accessible.name: em.text
        MouseArea { anchors.fill: parent; onClicked: { Teclado.cerrar(); p.emergencia = true } } }
    Rectangle { visible: p.emergencia; anchors.fill: parent; color: Tema.fondo
        MouseArea { anchors.fill: parent }
        Estado { sh: p.sh; width: parent.width; tinta: Tema.sobreFondo }
        Column { anchors.verticalCenter: parent.verticalCenter; x: 24; width: parent.width - 48; spacing: 16
            Texto { width: parent.width; text: "Emergencia"; t: 32; font.weight: Font.Bold; color: Tema.sobreFondo }
            Texto { width: parent.width; t: 18; color: Tema.sobreFondo; text: p.sh.modem.estado === undefined ? "Este teléfono no tiene red móvil ahora. Usa otro teléfono." : "Es una llamada real al 911. Úsala solo si la necesitas. Este sistema es de pruebas: si puedes, usa otro teléfono." + (p.sh.modem.registrado ? "" : " No hay señal y podría no salir.") }
            Boton { width: parent.width; height: 68; visible: p.sh.modem.estado !== undefined; texto: "Llamar al 911"; icono: Tema.trazo("Teléfono"); color: Tema.parar; tinta: "#FFFFFF"; onToque: { p.emergencia = false; nucleo.orden({ o: "emergencia" }) } }
            Boton { width: parent.width; height: 60; texto: "Volver"; color: Tema.teclaPin; tinta: "#FFFFFF"; onToque: p.emergencia = false } } }
}
