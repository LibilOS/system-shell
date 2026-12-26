import QtQuick
import "."
Hoja {
    id: p
    titulo: "Teléfono"
    property string numero: ""
    property bool recientes: false
    property bool confirma: false
    readonly property bool emergencia: ["911", "112", "060", "066", "08", "*911"].includes(numero)
    function marcar() { if (!numero) { avisa(); return } if (emergencia && !confirma) { confirma = true; return } confirma = false; sh.llamar(numero) }
    function avisa() { sh.avisar("Escribe un número.") }
    function cuando(ms) { const d = new Date(ms), h = new Date(); return d.toDateString() === h.toDateString() ? Qt.formatTime(d, "h:mm") : Qt.formatDate(d, "d/M") }
    Pieza { r: 22; color: Tema.campo; width: parent.width; height: 56
        Row { x: 4; y: 4; Repeater { model: ["Teclado", "Recientes"]; Pieza { required property string modelData; required property int index; readonly property bool si: p.recientes === (index === 1); border.width: 0; r: 18; width: (p.width - 40) / 2; height: 48; color: si ? Tema.encendido : "transparent"; Texto { anchors.centerIn: parent; text: modelData; t: 16; font.weight: Font.DemiBold; color: parent.si ? Tema.sobreEncendido : Tema.texto } Toque { onToque: p.recientes = parent.index === 1 } } } } }
    Item { visible: !p.recientes; width: parent.width; height: 74; Texto { anchors.centerIn: parent; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: p.numero || "Escribe un número"; font.pixelSize: p.numero ? (p.numero.length > 13 ? 28 : 38) : 20; font.weight: Font.DemiBold; color: p.numero ? Tema.texto : Tema.suave; wrapMode: Text.WrapAnywhere } }
    Pieza { visible: p.confirma && !p.recientes; width: parent.width; height: em.height + 32; r: 26
        Column { id: em; x: 16; y: 16; width: parent.width - 32; spacing: 12
            Texto { width: parent.width; t: 18; font.weight: Font.DemiBold; text: "Es una llamada real a emergencias. Úsala solo si la necesitas. Este sistema es de pruebas: si puedes, usa otro teléfono." }
            Row { spacing: 10; width: parent.width; Boton { width: (parent.width - 10) / 2; texto: "Cancelar"; color: Tema.campo; tinta: Tema.texto; onToque: p.confirma = false } Boton { width: (parent.width - 10) / 2; texto: "Llamar"; color: Tema.parar; tinta: "#FFFFFF"; onToque: p.marcar() } } } }
    Grid { id: tec; visible: !p.recientes && !p.confirma; width: parent.width; columns: 3; spacing: 10
        Repeater { model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]
            Pieza { required property string modelData; r: 25; width: (tec.width - 20) / 3; height: 72; Texto { anchors.centerIn: parent; text: modelData; font.pixelSize: 30; font.weight: Font.DemiBold }
                Toque { onToque: if (p.numero.length < 20) p.numero += modelData; onPressAndHold: if (modelData === "0" && !p.numero) p.numero = "+" } } } }
    Row { visible: !p.recientes && !p.confirma; width: parent.width; spacing: 10
        Boton { width: parent.width - 92; height: 68; texto: "Llamar"; icono: Tema.trazo("Teléfono"); color: Tema.seguir; tinta: "#FFFFFF"; onToque: p.marcar() }
        Pieza { width: 82; height: 68; r: 25; color: Tema.campo; Accessible.name: "Borrar"; Trazo { anchors.centerIn: parent; width: 28; height: 28; d: "M9 5h11v14H9l-6-7zM12 9.5l5 5M17 9.5l-5 5" } Toque { onToque: p.numero = p.numero.slice(0, -1); onPressAndHold: p.numero = "" } } }
    Texto { visible: p.recientes && !p.sh.registro.length; width: parent.width; t: 18; color: Tema.suave; text: "Aún no hay llamadas." }
    Grupo { visible: p.recientes && p.sh.registro.length > 0
        Repeater { model: p.sh ? p.sh.registro : []; Fila { required property var modelData; titulo: modelData.numero || "Número oculto"; icono: Tema.trazo("Teléfono"); fin: p.cuando(modelData.hora); detalle: modelData.perdida ? "Perdida" : (modelData.entrante ? "Recibida" : "Realizada") + (modelData.segundos ? ", " + Math.floor(modelData.segundos / 60) + ":" + String(modelData.segundos % 60).padStart(2, "0") : ", sin respuesta"); onToque: if (modelData.numero) { p.numero = modelData.numero; p.recientes = false } } } }
    Boton { visible: p.recientes && p.sh.registro.length > 0; width: parent.width; texto: "Borrar recientes"; color: Tema.campo; tinta: Tema.texto; onToque: nucleo.orden({ o: "borrar_registro" }) }
}
