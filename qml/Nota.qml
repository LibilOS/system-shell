import QtQuick
import "."
// Una notificación: tocar abre, los botones actúan.
Pieza {
    id: n
    property var sh
    property var nota: ({})
    property int lineas: 4
    property bool quieta: false
    readonly property var app: sh ? sh.appDe(nota) : ({ nombre: "" })
    readonly property var botones: quieta ? [] : (nota.acciones || []).filter(a => a.k !== "default" && a.n).slice(0, 2)
    signal usada()
    r: 24; height: c.height + 26
    Accessible.role: Accessible.Button; Accessible.name: (nota.titulo || "") + " " + (nota.texto || "")
    IconoApp { id: ic; x: 14; y: 14; lado: 40; app: n.app }
    Column { id: c; y: 13; anchors { left: ic.right; leftMargin: 12; right: parent.right; rightMargin: 16 }
        Item { width: parent.width; height: nm.height
            Texto { id: nm; width: parent.width - hr.width - 8; text: n.app.nombre; t: 14; color: Tema.suave; wrapMode: Text.NoWrap; elide: Text.ElideRight }
            Texto { id: hr; anchors.right: parent.right; text: n.nota.hora ? Fecha.hora(new Date(n.nota.hora)) : ""; t: 14; color: Tema.suave; wrapMode: Text.NoWrap } }
        Texto { visible: text; width: parent.width; text: n.nota.titulo || ""; font.weight: Font.DemiBold; maximumLineCount: 2; elide: Text.ElideRight }
        Texto { visible: text; width: parent.width; text: n.nota.texto || ""; color: Tema.suave; maximumLineCount: n.lineas; elide: Text.ElideRight }
        Row { visible: n.botones.length > 0; topPadding: 10; spacing: 8; width: parent.width; z: 2
            Repeater { model: n.botones; Boton { required property var modelData; width: (c.width - 8 * (n.botones.length - 1)) / n.botones.length; implicitHeight: 46; height: 46; texto: modelData.n; color: Tema.apagado; tinta: Tema.texto; onToque: { const q = n; q.sh.usarNota(q.nota, modelData.k); q.usada() } } } }
    }
}
