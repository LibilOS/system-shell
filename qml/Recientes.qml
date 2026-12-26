import QtQuick
import "."
Item {
    id: p
    property var sh
    Estado { id: e; sh: p.sh; tinta: Tema.sobreFondo; width: parent.width; onToque: p.sh.panel = true }
    Texto { id: t; x: 24; anchors.top: e.bottom; text: "Apps abiertas"; t: 26; font.weight: Font.Bold; color: Tema.sobreFondo }
    Texto { visible: !p.sh.ventanas.length; anchors.centerIn: parent; width: parent.width - 80; horizontalAlignment: Text.AlignHCenter; text: "No hay apps abiertas."; t: 20; color: Tema.sobreFondo }
    ListView {
        id: l; orientation: ListView.Horizontal; anchors { top: t.bottom; topMargin: 20; bottom: todas.top; bottomMargin: 20 } width: parent.width
        spacing: 16; leftMargin: 58; rightMargin: 58; snapMode: ListView.SnapToItem; boundsBehavior: Flickable.DragAndOvershootBounds; model: p.sh.ventanas
        delegate: Item {
            id: c
            required property var modelData
            readonly property var app: Catalogo.deVentana(p.sh.apps, modelData)
            width: 276; height: l.height
            Pieza { id: tj; width: parent.width; height: parent.height - 64; r: 34; color: Tema.tarjeta; opacity: 1 - Math.min(0.7, Math.abs(y) / 300)
                Column { anchors.centerIn: parent; spacing: 16; width: parent.width - 40
                    IconoApp { app: c.app; lado: 104; anchors.horizontalCenter: parent.horizontalCenter }
                    Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: c.app.nombre; t: 24; font.weight: Font.Bold }
                    Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; visible: c.modelData.titulo && c.modelData.titulo !== c.app.nombre; text: c.modelData.titulo; t: 16; color: Tema.suave; maximumLineCount: 3; elide: Text.ElideRight } }
                MouseArea { anchors.fill: parent; drag.target: tj; drag.axis: Drag.YAxis; drag.minimumY: -500; drag.maximumY: 0; drag.filterChildren: true
                    onClicked: p.sh.activar(c.modelData.id)
                    onReleased: { if (tj.y < -120) nucleo.orden({ o: "ventana", accion: "cerrar", id: c.modelData.id }); vuelve.start() } }
                NumberAnimation { id: vuelve; target: tj; property: "y"; to: 0; duration: Tema.medio; easing.type: Easing.OutCubic } }
            Boton { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } height: 52; implicitHeight: 52; texto: "Cerrar app"; color: Tema.muelle; tinta: Tema.sobreFondo; onToque: nucleo.orden({ o: "ventana", accion: "cerrar", id: c.modelData.id }) }
        }
    }
    Boton { id: todas; visible: p.sh.ventanas.length > 1; height: visible ? 52 : 0; implicitHeight: 52; anchors { bottom: b.top; bottomMargin: 8; horizontalCenter: parent.horizontalCenter } texto: "Cerrar todas"; color: "transparent"; tinta: Tema.sobreFondo; onToque: nucleo.orden({ o: "ventana", accion: "cerrar_todas", id: 0 }) }
    Pildora { id: b; anchors { bottom: parent.bottom; left: parent.left; right: parent.right } sh: p.sh; tinta: Tema.sobreFondo; onInicio: p.sh.inicio() }
}
