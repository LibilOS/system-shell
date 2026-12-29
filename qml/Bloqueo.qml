import QtQuick
import "."
// Tapa todo mientras el teléfono está bloqueado. Primero la portada (hora, avisos y widgets); al deslizar, la clave.
// Los avisos muestran solo lo que la persona eligió en Ajustes.
Rectangle {
    id: p
    property var sh
    property bool probando: false
    property string error: ""
    property bool emergencia: false
    property bool pide: false
    property real progClave: pide && !emergencia ? 1 : 0
    Behavior on progClave { NumberAnimation { duration: Tema.medio; easing.type: Easing.OutCubic } }
    property real progEm: emergencia ? 1 : 0
    Behavior on progEm { NumberAnimation { duration: Tema.corto; easing.type: Easing.OutCubic } }
    readonly property bool pin: sh.candadoTipo === "pin"
    readonly property bool lista: sh.candadoTipo !== ""
    readonly property string modo: Tema.a.avisos
    color: Tema.fondo
    function vaciar() { teclas.limpiar(); clave.valor = ""; clave.ver = false; error = ""; probando = false; emergencia = false; pide = false; if (Teclado.campo === clave) Teclado.cerrar() }
    function pedir() { pide = true; vuelve.restart() }
    onVisibleChanged: { vaciar(); if (!visible) return; tira.y = 0; claveVista.arrY = 0 }
    function probar(v) { if (probando || sh.candadoEspera > 0 || !v) return; probando = true; error = ""; nucleo.orden({ o: "desbloquear", clave: v }) }
    Connections { target: nucleo; function onEvento(m) { if (m.t !== "clave") return; p.probando = false; teclas.limpiar(); clave.valor = ""; vuelve.restart(); if (!m.ok) p.error = m.error === "No coincide." ? (p.pin ? "PIN incorrecto." : "Contraseña incorrecta.") : m.error } }
    Connections { target: p.sh; function onApagadaChanged() { p.vaciar(); p.sh.trasAbrir = null } }
    // Sin uso, vuelve a la portada.
    Timer { id: vuelve; interval: 30000; onTriggered: if (!p.probando && !clave.valor) p.vaciar() }
    readonly property int quedan: 5 - sh.candadoFallos
    readonly property string mensaje: !lista ? "No se pudo comprobar el bloqueo. Reintentando."
        : sh.candadoEspera > 0 ? "Demasiados intentos. Espera " + Math.floor(sh.candadoEspera / 60) + ":" + String(sh.candadoEspera % 60).padStart(2, "0")
        : probando ? "Comprobando"
        : error ? error + (sh.candadoFallos > 0 && quedan > 0 ? (quedan === 1 ? " Queda 1 intento antes de una espera." : " Quedan " + quedan + " intentos antes de una espera.") : "")
        : pin ? "Escribe tu PIN" : "Escribe tu contraseña"
    Fondo { anchors.fill: parent }
    MouseArea { id: arrBloq; anchors.fill: parent; property real ya
        onPressed: e => ya = e.y
        onPositionChanged: e => { if (!p.pide) tira.y = Math.min(0, (e.y - ya) * 0.7); else claveVista.arrY = Math.max(0, (e.y - ya) * 0.7) }
        onReleased: e => { if (!p.pide && ya - e.y > 70) p.pedir(); else if (p.pide && e.y - ya > 90) p.vaciar(); tira.y = 0; claveVista.arrY = 0 }
        onCanceled: { tira.y = 0; claveVista.arrY = 0 } }
    Estado { id: e; sh: p.sh; width: parent.width; tinta: Tema.sobreFondo; toca: false }
    // Portada
    Item { id: tira; visible: !p.emergencia && p.progClave < 0.999; width: parent.width; height: parent.height
        opacity: (1 - p.progClave) * (1 - Math.min(0.6, -y / 220))
        scale: 1 - 0.04 * p.progClave
        Behavior on y { enabled: !arrBloq.pressed; NumberAnimation { duration: Tema.medio; easing.type: Easing.OutCubic } }
        Column { id: reloj; anchors { top: parent.top; topMargin: 66 } x: 24; width: parent.width - 48
            readonly property bool izq: Tema.a.reloj === "lateral"
            readonly property int al: izq ? Text.AlignLeft : Text.AlignHCenter
            readonly property var hh: Fecha.hora(p.sh.hora).split(" ")[0].split(":")
            Texto { visible: Tema.a.reloj !== "apilado"; width: parent.width; horizontalAlignment: reloj.al; text: reloj.hh.join(":"); font.pixelSize: Tema.a.reloj === "fino" ? 92 : Tema.a.reloj === "lateral" ? 72 : 96; font.weight: Tema.a.reloj === "fino" ? Font.Normal : Font.Bold; color: Tema.sobreFondo }
            Repeater { model: Tema.a.reloj === "apilado" ? reloj.hh : []; Texto { required property string modelData; required property int index; width: reloj.width; horizontalAlignment: Text.AlignHCenter; text: modelData.padStart(2, "0"); font.pixelSize: 118; lineHeight: 0.82; font.weight: Font.Bold; color: index && !Tema.alto ? Tema.sol : Tema.sobreFondo } }
            Texto { width: parent.width; horizontalAlignment: reloj.al; text: Fecha.mayus(Fecha.dias[p.sh.hora.getDay()]) + " " + p.sh.hora.getDate() + " de " + Fecha.meses[p.sh.hora.getMonth()]; t: 18; font.weight: Font.DemiBold; color: Tema.sobreFondo } }
        Flickable { id: fz; anchors { top: reloj.bottom; topMargin: 18; bottom: atj.top; bottomMargin: 12 } width: parent.width; contentHeight: cz.height; clip: true; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
            Column { id: cz; x: 16; width: parent.width - 32; spacing: 10
                Grid { id: gw; visible: Tema.a.bloqueo.length > 0; width: parent.width; columns: 2; spacing: 10
                    Repeater { model: Tema.a.bloqueo.slice(0, 4).filter(k => k !== "musica" && (k !== "reloj" || p.sh.proxima > 0))
                        // En el bloqueo solo salen widgets sin datos personales, salvo que se elija mostrar todo.
                        Widget { required property var modelData; sh: p.sh; cual: modelData; width: (gw.width - 10) / 2; height: 96; anchoC: 2; altoC: 1; visible: !d || !d.privado || p.modo === "todo" } } }
                Widget { id: mu; visible: !!p.sh.medios; width: parent.width; height: 84; sh: p.sh; cual: "musica"; anchoC: 4; altoC: 1; MouseArea { anchors.fill: parent; onClicked: m => mu.tocar(m.x, m.y) } }
                Texto { visible: p.modo === "cuenta" && p.sh.notas.length > 0; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: p.sh.notas.length === 1 ? "1 notificación" : p.sh.notas.length + " notificaciones"; t: 17; font.weight: Font.DemiBold; color: Tema.sobreFondo }
                Repeater { model: p.modo === "cuenta" ? [] : p.sh.notas.slice(0, 8)
                    Item { id: nn; required property var modelData; width: cz.width; height: nt.height
                        Nota { id: nt; sh: p.sh; nota: p.modo === "todo" ? nn.modelData : ({ escritorio: nn.modelData.escritorio, app: nn.modelData.app, hora: nn.modelData.hora, titulo: "Notificación nueva" }); width: parent.width; lineas: 2; quieta: true }
                        MouseArea { anchors.fill: parent; onClicked: { p.sh.trasAbrir = () => p.sh.usarNota(nn.modelData, "default"); p.pedir() } } } } } }
        Item { id: atj; anchors { bottom: parent.bottom; bottomMargin: 26 } x: 24; width: parent.width - 48; height: 64
            Repeater { model: Tema.a.atajos.slice(0, 2)
                Pieza { id: at; required property var modelData; required property int index; readonly property bool luz: modelData === "linterna"; readonly property var ap: luz ? null : p.sh.apps.find(a => a.pieza === modelData || a.id === modelData); property string nombre: luz ? "Linterna" : ap ? ap.nombre : ""
                    visible: luz || !!ap; x: index ? parent.width - 64 : 0; width: 64; height: 64; r: 24; color: luz && p.sh.estado.linterna ? Tema.sol : Tema.teclaPin
                    Accessible.role: Accessible.Button; Accessible.name: nombre
                    Trazo { anchors.centerIn: parent; width: 30; height: 30; d: at.luz ? Tema.trazo("luz") : at.ap ? at.ap.trazo || Tema.trazo(at.ap.pieza) : ""; color: at.luz && p.sh.estado.linterna ? Tema.tinta : "#FFFFFF" }
                    // La linterna funciona bloqueado; una app se abre después de desbloquear.
                    Toque { onToque: if (at.luz) nucleo.orden({ o: "linterna", v: !p.sh.estado.linterna }); else { p.sh.trasAbrir = () => p.sh.abrir(at.ap); p.pedir() } } } }
            Texto { anchors.centerIn: parent; width: parent.width - 150; horizontalAlignment: Text.AlignHCenter; text: "Desliza hacia arriba para desbloquear"; t: 15; font.weight: Font.DemiBold; color: Tema.sobreFondo; MouseArea { anchors.fill: parent; anchors.margins: -10; property real ya; onPressed: e => ya = e.y; onReleased: e => { if (ya - e.y > 40 || Math.abs(ya - e.y) < 10) p.pedir() } } } }
    }
    // Clave
    Item { id: claveVista; visible: !p.emergencia && p.progClave > 0.001; width: parent.width; height: parent.height
        property real arrY: 0
        Behavior on arrY { enabled: !arrBloq.pressed; NumberAnimation { duration: Tema.medio; easing.type: Easing.OutCubic } }
        y: (1 - p.progClave) * 32 + arrY
        opacity: p.progClave * (1 - Math.min(0.55, arrY / 260))
        Column { id: rc; anchors { top: parent.top; topMargin: 54 } x: 24; width: parent.width - 48
            Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Fecha.hora(p.sh.hora); font.pixelSize: 54; font.weight: Font.Bold; color: Tema.sobreFondo } }
        Texto { id: msj; anchors { top: p.pin ? undefined : rc.bottom; topMargin: 26; bottom: p.pin ? teclas.top : undefined; bottomMargin: 22 } x: 28; width: parent.width - 56; horizontalAlignment: Text.AlignHCenter; t: 18; font.weight: Font.DemiBold; color: Tema.sobreFondo; text: p.mensaje; Accessible.role: Accessible.StaticText; Accessible.name: text }
        TecladoPin { id: teclas; visible: p.lista && p.pin; anchors { bottom: pie.top; bottomMargin: 18; horizontalCenter: parent.horizontalCenter } punto: Tema.sobreFondo; espera: p.probando || p.sh.candadoEspera > 0; onLleno: v => p.probar(v) }
        Column { visible: p.lista && !p.pin; anchors { top: msj.bottom; topMargin: 18 } x: 24; width: parent.width - 48; spacing: 12
            Campo { id: clave; width: parent.width; pista: "Contraseña"; secreto: true; enabled: !p.probando && p.sh.candadoEspera <= 0; onAceptar: p.probar(valor); onValorChanged: vuelve.restart() }
            Boton { width: parent.width; texto: "Desbloquear"; color: enabled ? Tema.sol : Tema.teclaPin; tinta: enabled ? Tema.tinta : "#FFFFFF"; enabled: clave.valor && clave.enabled; onToque: p.probar(clave.valor) } }
        Row { id: pie; anchors { bottom: parent.bottom; bottomMargin: 14; horizontalCenter: parent.horizontalCenter } height: 52; spacing: 8
            Repeater { model: [["Volver", () => p.vaciar()], ["Emergencia", () => { Teclado.cerrar(); p.emergencia = true }]]
                Item { required property var modelData; property string nombre: modelData[0]; width: tm.width + 48; height: 52; Texto { id: tm; anchors.centerIn: parent; text: modelData[0]; font.weight: Font.DemiBold; color: Tema.sobreFondo; wrapMode: Text.NoWrap } Accessible.role: Accessible.Button; Accessible.name: tm.text; MouseArea { anchors.fill: parent; onClicked: modelData[1]() } } } } }
    Rectangle { visible: p.emergencia || p.progEm > 0.001; opacity: p.progEm; anchors.fill: parent; color: Tema.fondo
        MouseArea { anchors.fill: parent }
        Estado { sh: p.sh; width: parent.width; tinta: Tema.sobreFondo; toca: false }
        Column { anchors.verticalCenter: parent.verticalCenter; x: 24; width: parent.width - 48; spacing: 16
            Texto { width: parent.width; text: "Emergencia"; t: 32; font.weight: Font.Bold; color: Tema.sobreFondo }
            Texto { width: parent.width; t: 18; color: Tema.sobreFondo; text: p.sh.modem.estado === undefined ? "Este teléfono no tiene red móvil ahora. Usa otro teléfono." : "Es una llamada real al 911. Úsala solo si la necesitas. Este sistema es de pruebas: si puedes, usa otro teléfono." + (p.sh.modem.registrado ? "" : " No hay señal y podría no salir.") }
            Boton { width: parent.width; height: 68; visible: p.sh.modem.estado !== undefined; texto: "Llamar al 911"; icono: Tema.trazo("Teléfono"); color: Tema.parar; tinta: "#FFFFFF"; onToque: { p.emergencia = false; nucleo.orden({ o: "emergencia" }) } }
            Boton { width: parent.width; height: 60; texto: "Volver"; color: Tema.teclaPin; tinta: "#FFFFFF"; onToque: p.emergencia = false } } }
}
