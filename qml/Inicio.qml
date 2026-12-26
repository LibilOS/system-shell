import QtQuick
import "."
Item {
    id: p
    property var sh
    readonly property var sem: ["Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"]
    readonly property var meses: ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
    // Deslizar hacia arriba abre las apps; hacia abajo, el centro de control.
    MouseArea { anchors.fill: parent; property real y0; onPressed: e => y0 = e.y; onReleased: e => { if (y0 - e.y > 60) p.sh.ir("apps"); else if (e.y - y0 > 60) p.sh.panel = true } }
    Estado { id: e; sh: p.sh; tinta: Tema.sobreFondo; width: parent.width; onToque: p.sh.panel = true }
    Row {
        id: arriba
        anchors { top: e.bottom; topMargin: 8 } x: 20; spacing: 14
        readonly property real lado: (p.width - 54) / 2
        Pieza { r: 30; width: arriba.lado; height: 168
            Texto { x: 18; y: 14; text: p.sem[p.sh.hora.getDay()]; t: 18; font.weight: Font.DemiBold }
            Texto { x: 18; y: 36; text: p.sh.hora.getDate(); font.pixelSize: 68; font.weight: Font.Bold }
            Texto { x: 18; anchors { bottom: parent.bottom; bottomMargin: 16 } width: parent.width - 30; text: "de " + p.meses[p.sh.hora.getMonth()]; t: 16; color: Tema.suave }
            Toque { onToque: { const c = p.sh.apps.find(a => a.pieza === "Calendario"); if (c) p.sh.abrir(c) } }
        }
        Pieza { r: 30; width: arriba.lado; height: 168; color: Tema.sol
            Cuarto { visible: !Tema.alto; anchors { right: parent.right; top: parent.top } lado: 104; esquina: 30; color: Tema.solClaro }
            Trazo { x: 18; y: 16; width: 44; height: 44; d: Tema.trazo("Transmitir"); color: Tema.tinta; grueso: 1.7 }
            Texto { x: 18; anchors { bottom: parent.bottom; bottomMargin: 16 } width: parent.width - 32; text: "Transmitir a una pantalla"; font.pixelSize: Math.min(Tema.f(21), 23); font.weight: Font.Bold; lineHeight: 0.95; color: Tema.tinta }
            Toque { onToque: p.sh.ir("transmitir") }
        }
    }
    Grid {
        id: g
        anchors { bottom: flecha.top; horizontalCenter: parent.horizontalCenter } width: parent.width - 24; columns: Tema.columnas; rowSpacing: 8
        Repeater {
            model: { const l = Tema.a.lista === "sin" ? p.sh.apps.filter(a => !Catalogo.enMuelle.includes(a.pieza)) : Catalogo.elegir(p.sh.apps, Catalogo.enInicio); return l.slice(0, Tema.columnas * (Tema.escala > 1.3 ? 3 : 4)) }
            CeldaApp { required property var modelData; app: modelData; width: g.width / Tema.columnas; tinta: Tema.sobreFondo; onToque: p.sh.abrir(modelData) }
        }
    }
    Item { id: flecha; anchors.bottom: m.top; width: parent.width; height: 48; Accessible.name: "Todas las apps"
        Trazo { anchors.centerIn: parent; width: 28; height: 28; d: "M6 14.5l6-6 6 6"; grueso: 2.2; color: Tema.sobreFondo }
        MouseArea { anchors.fill: parent; property real y0; onPressed: ev => y0 = ev.y; onReleased: ev => { if (ev.y - y0 < 40) p.sh.ir("apps") } } }
    Pieza { id: m; anchors { bottom: b.top; horizontalCenter: parent.horizontalCenter } r: 34; width: parent.width - 24; height: 90; color: Tema.muelle
        Row { y: 14; width: parent.width
            Repeater { model: Catalogo.elegir(p.sh.apps, Catalogo.enMuelle); CeldaApp { required property var modelData; app: modelData; nombre: false; width: m.width / 4; onToque: p.sh.abrir(modelData) } } }
    }
    Pildora { id: b; anchors { bottom: parent.bottom; left: parent.left; right: parent.right } sh: p.sh; tinta: Tema.sobreFondo; onInicio: p.sh.ir("apps"); onRecientes: p.sh.ir("recientes") }
}
