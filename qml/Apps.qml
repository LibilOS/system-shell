import QtQuick
import "."
Item {
    id: p
    property var sh
    readonly property var halladas: { const q = Catalogo.llano(busca.valor.trim()); return sh ? sh.apps.filter(a => Catalogo.llano(a.nombre).includes(q)) : [] }
    readonly property bool lista: Tema.a.lista === "lista"
    Estado { id: e; sh: p.sh; tinta: Tema.sobreFondo; width: parent.width; onToque: p.sh.panel = true }
    Rectangle {
        anchors { top: e.bottom; topMargin: 8; left: parent.left; right: parent.right; bottom: parent.bottom } color: Tema.hoja; topLeftRadius: 36; topRightRadius: 36
        Texto { id: t; x: 24; y: 22; text: "Todas las apps"; t: 28; font.weight: Font.Bold; MouseArea { width: p.width; height: 60; x: -24; y: -20; property real y0; onPressed: ev => y0 = ev.y; onReleased: ev => { if (ev.y - y0 > 50) p.sh.inicio() } } }
        Texto { visible: !p.halladas.length; x: 24; anchors { top: t.bottom; topMargin: 20 } width: parent.width - 48; text: "Ninguna app coincide. Prueba con otro nombre."; t: 18; color: Tema.suave }
        GridView {
            id: g; visible: !p.lista; clip: true
            anchors { top: t.bottom; topMargin: 16; left: parent.left; leftMargin: 12; right: parent.right; rightMargin: 12; bottom: busca.top; bottomMargin: 8 }
            cellWidth: Math.floor(width / Tema.columnas); cellHeight: Tema.a.nombres === "si" ? 84 + Tema.f(14) * 2.3 : 90
            model: p.halladas; boundsBehavior: Flickable.StopAtBounds
            delegate: CeldaApp { required property var modelData; app: modelData; width: g.cellWidth; onToque: p.sh.abrir(modelData) }
        }
        ListView {
            visible: p.lista; clip: true; anchors.fill: g; model: p.halladas; boundsBehavior: Flickable.StopAtBounds
            delegate: Item { required property var modelData; required property int index; width: ListView.view.width; height: 62
                readonly property string l: Catalogo.llano(modelData.nombre)[0].toUpperCase()
                Texto { x: 12; anchors.verticalCenter: parent.verticalCenter; visible: index === 0 || Catalogo.llano(p.halladas[index - 1].nombre)[0].toUpperCase() !== parent.l; text: parent.l; t: 24; font.weight: Font.Bold; color: Tema.suave }
                IconoApp { x: 46; app: modelData; lado: 46; anchors.verticalCenter: parent.verticalCenter }
                Texto { x: 106; width: parent.width - 112; anchors.verticalCenter: parent.verticalCenter; text: modelData.nombre; t: 21; font.weight: Font.Medium; maximumLineCount: 1; elide: Text.ElideRight }
                Toque { onToque: p.sh.abrir(modelData) } }
        }
        Campo { id: busca; pista: "Buscar apps"; icono: "M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13zM15.5 15.5L20 20"; r: 28; anchors { left: parent.left; right: parent.right; margins: 20; bottom: b.top; bottomMargin: 6 } onAceptar: if (p.halladas.length === 1) p.sh.abrir(p.halladas[0]) }
        Pildora { id: b; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: Teclado.abierto ? 272 : 32; sh: p.sh; onInicio: p.sh.inicio(); onRecientes: p.sh.ir("recientes") }
    }
}
