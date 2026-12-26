import QtQuick
import "."
// Dibuja un widget. Los de las apps llegan como datos: la Shell nunca ejecuta su interfaz.
Pieza {
    id: w
    property var sh
    property string cual: ""
    property int anchoC: 2
    property int altoC: 2
    readonly property bool bajo: height < 120
    readonly property var d: Catalogo.widget(sh, cual)
    readonly property string forma: d ? d.forma : "nada"
    readonly property color ti: forma === "transmitir" ? Tema.tinta : Tema.texto
    r: 30; clip: true; color: forma === "transmitir" ? Tema.sol : Tema.tarjeta
    property string nombre: d ? d.nombre : ""
    // Devuelve si el toque era para un botón propio.
    function tocar(px, py) {
        if (forma === "musica" && sh.medios) for (const b of [["Previous", bv], ["PlayPause", bp], ["Next", bs]]) { const q = b[1].mapFromItem(w, px, py); if (b[1].visible && q.x >= -6 && q.y >= -6 && q.x <= b[1].width + 6 && q.y <= b[1].height + 6) { nucleo.orden({ o: "musica", v: b[0] }); return true } }
        return false
    }
    function abrir() {
        if (!d) return
        if (forma === "transmitir") { sh.abrirPropia("Transmitir"); return }
        if (forma === "musica") { const m = sh.medios, a = m ? sh.apps.find(x => sh.minimo(x.id) === sh.minimo(m.app)) : null; if (a) sh.abrir(a); else sh.abrirPropia("Música"); return }
        if (d.id && d.abre) sh.abrirEn(d.id, d.abre); else if (d.id) { const a = sh.apps.find(x => sh.minimo(x.id) === sh.minimo(d.id)); if (a) sh.abrir(a) } else if (d.app) sh.abrirPropia(d.app)
    }
    // Fecha
    Item { anchors.fill: parent; visible: w.forma === "fecha"
        Texto { x: 18; y: 14; text: Fecha.mayus(Fecha.dias[w.sh.hora.getDay()]); t: 18; font.weight: Font.DemiBold }
        Texto { visible: !w.bajo; x: 18; y: 14 + Tema.f(18) * 1.2; text: w.sh.hora.getDate(); font.pixelSize: 68; font.weight: Font.Bold }
        Texto { x: 18; anchors { bottom: parent.bottom; bottomMargin: 16 } width: parent.width - 30; text: (w.bajo ? w.sh.hora.getDate() + " " : "") + "de " + Fecha.meses[w.sh.hora.getMonth()]; t: 16; color: Tema.suave } }
    // Reloj
    Item { anchors.fill: parent; visible: w.forma === "reloj"
        Column { anchors.centerIn: parent; width: parent.width - 24
            Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Fecha.hora(w.sh.hora); font.pixelSize: Math.min(w.height * 0.5, w.width * (Tema.h12 ? 0.2 : 0.3)); font.weight: Font.Bold; wrapMode: Text.NoWrap }
            Texto { visible: !w.bajo || w.anchoC > 2; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: w.sh.proxima ? "Alarma: " + Fecha.corta(new Date(w.sh.proxima * 1000)) + (Fecha.faltan(new Date(w.sh.proxima * 1000)) ? ", " + Fecha.hora(new Date(w.sh.proxima * 1000)) : "") : Fecha.dia(w.sh.hora) === "Hoy" ? Fecha.mayus(Fecha.dias[w.sh.hora.getDay()]) + " " + w.sh.hora.getDate() : ""; t: 15; color: Tema.suave } } }
    // Transmitir
    Item { anchors.fill: parent; visible: w.forma === "transmitir"
        Cuarto { visible: !Tema.alto; anchors { right: parent.right; top: parent.top } lado: Math.min(104, w.height * 0.62); esquina: 30; color: Tema.solClaro }
        Trazo { x: 18; y: 16; width: w.bajo ? 28 : 44; height: width; d: Tema.trazo("Transmitir"); color: Tema.tinta; grueso: 1.7 }
        Texto { x: 18; anchors { bottom: parent.bottom; bottomMargin: 14 } width: parent.width - 32; text: w.bajo ? "Transmitir" : "Transmitir a una pantalla"; font.pixelSize: Math.min(Tema.f(w.bajo ? 17 : 21), 23); font.weight: Font.Bold; lineHeight: 0.95; color: Tema.tinta } }
    // Un dato grande con su detalle: batería, clima, próxima alarma…
    Item { anchors.fill: parent; visible: w.forma === "dato"
        Image { id: fi; anchors.fill: parent; visible: status === Image.Ready; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 600; source: w.d && w.d.imagen && w.d.imagen.startsWith("/") ? "file://" + encodeURI(w.d.imagen).replace(/#/g, "%23").replace(/\?/g, "%3F") : "" }
        Rectangle { anchors.fill: parent; visible: fi.visible && !!(w.d.titulo || w.d.valor); color: "#000000"; opacity: 0.45 }
        readonly property color tn: fi.visible ? "#FFFFFF" : Tema.texto
        Trazo { visible: !!d; readonly property string d2: w.d && w.d.trazo ? w.d.trazo : ""; d: d2; anchors { right: parent.right; rightMargin: 16 } y: 16; width: w.bajo ? 28 : 36; height: width; color: parent.tn; grueso: 1.6 }
        Texto { id: dt; x: 18; y: 14; width: parent.width - 76; text: w.d && w.d.titulo || ""; t: 16; font.weight: Font.DemiBold; color: parent.tn; maximumLineCount: w.bajo ? 1 : 2; elide: Text.ElideRight }
        Column { x: 18; width: parent.width - 34; anchors { bottom: parent.bottom; bottomMargin: 14 }
            Texto { width: parent.width; visible: text; text: w.d && w.d.valor || ""; font.pixelSize: w.bajo ? Math.min(Tema.f(24), 30) : text.length > 7 ? Math.min(Tema.f(24), 30) : 46; font.weight: Font.Bold; color: parent.parent.tn; maximumLineCount: w.bajo ? 1 : 2; elide: Text.ElideRight }
            Texto { width: parent.width; visible: text && (!w.bajo || w.anchoC > 2); text: w.d && w.d.detalle || ""; t: 15; color: fi.visible ? "#FFFFFF" : Tema.suave; maximumLineCount: 2; elide: Text.ElideRight } } }
    // Una lista: agenda, tareas, pronóstico.
    Item { anchors.fill: parent; visible: w.forma === "lista"
        Texto { id: lt; x: 18; y: 12; width: parent.width - 36; text: w.d && w.d.titulo || ""; t: 16; font.weight: Font.DemiBold; maximumLineCount: 1; elide: Text.ElideRight }
        Column { id: lc; x: 18; anchors { top: lt.bottom; topMargin: 6 } width: parent.width - 36; spacing: 6
            Repeater { model: w.forma === "lista" ? (w.d.filas || []).slice(0, Math.max(1, Math.floor((w.height - 48) / (Tema.f(16) * 1.25 + 6)))) : []
                Item { required property var modelData; width: lc.width; height: la.height
                    Texto { id: la; width: parent.width - lb.width - 10; text: modelData.a; t: 16; maximumLineCount: 1; elide: Text.ElideRight }
                    Texto { id: lb; anchors.right: parent.right; text: modelData.b || ""; t: 15; color: Tema.suave; wrapMode: Text.NoWrap } } } }
        Texto { visible: w.forma === "lista" && !(w.d.filas || []).length; x: 18; anchors { top: lt.bottom; topMargin: 6 } width: parent.width - 36; text: w.d && w.d.vacio || "Nada por ahora"; t: 16; color: Tema.suave } }
    // Lo que suena
    Item { anchors.fill: parent; visible: w.forma === "musica"
        readonly property var m: w.sh.medios
        id: mu
        Image { id: ca; visible: status === Image.Ready; anchors { left: parent.left; top: parent.top; margins: 12 } width: w.bajo ? parent.height - 24 : 56; height: width; sourceSize: Qt.size(200, 200); fillMode: Image.PreserveAspectCrop; source: mu.m ? mu.m.caratula : "" }
        Column { x: ca.visible ? ca.width + 24 : 18; y: 14; width: (w.bajo ? bo.x - 8 : parent.width - 14) - x
            Texto { width: parent.width; text: mu.m ? mu.m.titulo || "Sin título" : "Música"; t: 17; font.weight: Font.DemiBold; maximumLineCount: 1; elide: Text.ElideRight }
            Texto { width: parent.width; text: mu.m ? mu.m.artista : "Nada sonando"; t: 15; color: Tema.suave; maximumLineCount: 1; elide: Text.ElideRight } }
        Row { id: bo; visible: !!mu.m; spacing: 8; anchors { right: parent.right; rightMargin: 12; bottom: parent.bottom; bottomMargin: w.bajo ? (parent.height - 48) / 2 : 14 }
            Pieza { id: bv; visible: !w.bajo || w.width > 330; width: 48; height: 48; r: 18; color: Tema.campo; property string nombre: "Anterior"; Trazo { anchors.centerIn: parent; relleno: true; d: Iconos.anterior } }
            Pieza { id: bp; width: 48; height: 48; r: 18; color: Tema.encendido; property string nombre: mu.m && mu.m.suena ? "Pausar" : "Reproducir"; Trazo { anchors.centerIn: parent; relleno: true; d: mu.m && mu.m.suena ? Iconos.pausa : Iconos.reproducir; color: Tema.sobreEncendido } }
            Pieza { id: bs; width: 48; height: 48; r: 18; color: Tema.campo; property string nombre: "Siguiente"; Trazo { anchors.centerIn: parent; relleno: true; d: Iconos.siguiente } } } }
    Texto { anchors.centerIn: parent; width: parent.width - 24; visible: w.forma === "nada"; horizontalAlignment: Text.AlignHCenter; text: "Abre la app una vez para ver este widget."; t: 15; color: Tema.suave }
}
