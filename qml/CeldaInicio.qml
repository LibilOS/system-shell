import QtQuick
import "."
// App, carpeta o atajo del inicio. El toque lo atiende Inicio.
Item {
    id: c
    property var sh
    property var it: ({ k: "" })
    property color tinta: Tema.texto
    property bool nombre: Tema.a.nombres === "si"
    readonly property var app: it.k === "app" || (it.k === "atajo" && it.id) ? sh.appPorId(it.id) : null
    readonly property string rotulo: it.k === "app" ? (app ? app.nombre : "") : it.n || ""
    Accessible.role: Accessible.Button; Accessible.name: rotulo; Accessible.onPressAction: { if (it.k === "app") sh.abrir(app); else if (it.k === "atajo") sh.abrirAtajo(it) }
    IconoApp { id: i; visible: !!c.app; app: c.app; anchors.horizontalCenter: parent.horizontalCenter
        Rectangle { visible: c.it.k === "atajo"; anchors { right: parent.right; bottom: parent.bottom; margins: -4 } width: 24; height: 24; radius: 12; color: "#FFFFFF"; Trazo { anchors.centerIn: parent; width: 15; height: 15; d: "M8 16l8-8M9.500 8H16v6.500"; grueso: 2.6; color: "#12256B" } } }
    Avatar { visible: c.it.k === "atajo" && c.it.tipo === "contacto"; lado: 62; nombre: visible ? c.it.n : ""; anchors.horizontalCenter: parent.horizontalCenter }
    IconoApp { visible: c.it.k === "atajo" && c.it.tipo === "web"; app: ({ trazo: Iconos.mundo, color: "cielo", nombre: "" }); anchors.horizontalCenter: parent.horizontalCenter }
    Pieza { visible: c.it.k === "carpeta"; width: 62; height: 62; r: 22; color: Tema.p.card; anchors.horizontalCenter: parent.horizontalCenter; opacity: 0.96
        Grid { anchors.centerIn: parent; columns: 2; spacing: 4; Repeater { model: c.it.k === "carpeta" ? c.it.v.map(id => c.sh.appPorId(id)).filter(a => a).slice(0, 4) : []; IconoApp { required property var modelData; app: modelData; lado: 22 } } } }
    Texto { visible: c.nombre; y: 68; width: parent.width - 4; x: 2; horizontalAlignment: Text.AlignHCenter; text: c.rotulo; t: 14; font.weight: Font.Medium; color: c.tinta; maximumLineCount: 1; elide: Text.ElideRight; style: Tema.imagen ? Text.Raised : Text.Normal; styleColor: "#000000" }
}
