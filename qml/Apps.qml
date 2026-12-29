import QtQuick
import "."
// Todas las apps y el buscador: apps, contactos, ajustes y la web.
Item {
    id: p
    property var sh
    readonly property string q: Catalogo.llano(busca.valor.trim())
    readonly property var halladas: sh ? sh.apps.filter(a => Catalogo.llano(a.nombre).includes(q)) : []
    readonly property var gente: q.length > 1 ? sh.contactos.filter(c => Catalogo.llano(c.nombre).includes(q) || c.numeros.some(n => n[1].includes(q.replace(/\D/g, "") || "x"))).slice(0, 4) : []
    readonly property var secciones: [["wifi", "Wi-Fi", "redes internet"], ["sim", "SIM y datos móviles", "operador roaming"], ["bluetooth", "Bluetooth", "audifonos bocina"], ["compartir", "Compartir red", "hotspot"], ["pantalla", "Pantalla", "brillo reposo"], ["sonido", "Sonido y vibración", "volumen timbre"], ["bateria", "Batería", "carga ahorro"], ["apariencia", "Apariencia", "tema color fondo oscuro iconos"], ["bloqueo", "Bloqueo y seguridad", "pin contraseña"], ["avisos", "Notificaciones", "no molestar"], ["accesibilidad", "Accesibilidad", "texto contraste letra"], ["idioma", "Idioma y teclado", ""], ["fecha", "Fecha y hora", "zona horaria"], ["almacenamiento", "Almacenamiento", "espacio"], ["apps", "Apps", "permisos desinstalar"], ["privacidad", "Privacidad", "ubicacion camara microfono"], ["copias", "Copias de seguridad", "respaldo"], ["actualizar", "Actualizaciones", "version"], ["informacion", "Información del teléfono", "modelo kernel"]]
    readonly property var ajustes: q.length > 1 ? secciones.filter(s => Catalogo.llano(s[1] + " " + s[2]).includes(q)).slice(0, 4) : []
    readonly property bool lista: Tema.a.lista === "lista"
    readonly property bool mezcla: q.length > 1
    onVisibleChanged: if (!visible) { busca.valor = ""; g.contentY = 0; lv.contentY = 0 }
    Estado { id: e; sh: p.sh; tinta: Tema.sobreFondo; width: parent.width; onToque: p.sh.panel = true
        onArrastrar: dy => p.sh.arrastrarPanel(dy / (p.height * 0.55))
        onSoltarArrastre: dy => p.sh.soltarPanel(dy > 55 || p.sh.panelProgreso > 0.25)
        onCancelarArrastre: p.sh.soltarPanel(false) }
    function menu(a) { const ya = JSON.stringify(sh.disposicion).includes('"' + a.id + '"'); sh.menuApp(a, ya ? [] : [{ n: "Agregar al inicio", i: Iconos.mas, f: () => { sh.agregarInicio({ k: "app", id: a.id }); sh.avisar(a.nombre + " está en el inicio.") } }]) }
    Rectangle {
        readonly property real yAbierto: e.height + 8
        x: 0; width: parent.width; height: parent.height - yAbierto
        y: yAbierto + height * (1 - (p.sh ? p.sh.appsProgreso : 1))
        color: Tema.hoja; topLeftRadius: 36; topRightRadius: 36
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 8; width: 42; height: 4; radius: 2; color: Tema.suave; opacity: 0.45 }
        Texto { id: t; x: 24; y: 22; text: p.mezcla ? "Buscar" : "Todas las apps"; t: 28; font.weight: Font.Bold
            MouseArea { width: p.width; height: 68; x: -24; y: -22; property real y0; property bool movio: false
                onPressed: ev => { y0 = mapToItem(p, 0, ev.y).y; movio = false }
                onPositionChanged: ev => { const dy = mapToItem(p, 0, ev.y).y - y0; if (dy > 8 || movio) { movio = true; p.sh.arrastrarApps(1 - Math.max(0, dy) / (p.height * 0.55)) } }
                onReleased: ev => { const dy = mapToItem(p, 0, ev.y).y - y0; if (movio) p.sh.soltarApps(!(dy > 55 || p.sh.appsProgreso < 0.78)); else if (dy > 50) p.sh.inicio(); movio = false }
                onCanceled: { if (movio) p.sh.soltarApps(true); movio = false } } }
        GridView {
            id: g; visible: !p.lista && !p.mezcla; clip: true
            anchors { top: t.bottom; topMargin: 16; left: parent.left; leftMargin: 12; right: parent.right; rightMargin: 12; bottom: busca.top; bottomMargin: 8 }
            cellWidth: Math.floor(width / Tema.columnas); cellHeight: Tema.a.nombres === "si" ? 84 + Tema.f(14) * 2.3 : 90
            model: p.halladas; boundsBehavior: Flickable.DragOverBounds
            onVerticalOvershootChanged: if (dragging && (verticalOvershoot < 0 || p.sh.appsArrastre)) p.sh.arrastrarApps(1 + Math.min(0, verticalOvershoot) / (p.height * 0.45))
            onDragEnded: { if (p.sh.appsArrastre) p.sh.soltarApps(verticalOvershoot >= -55 && p.sh.appsProgreso > 0.72); else if (verticalOvershoot < -60) p.sh.inicio() }
            delegate: CeldaApp { required property var modelData; app: modelData; width: g.cellWidth; onToque: p.sh.abrir(modelData); onLarga: p.menu(modelData) }
        }
        ListView {
            id: lv; visible: p.lista && !p.mezcla; clip: true; anchors.fill: g; model: p.halladas; boundsBehavior: Flickable.DragOverBounds
            onVerticalOvershootChanged: if (dragging && (verticalOvershoot < 0 || p.sh.appsArrastre)) p.sh.arrastrarApps(1 + Math.min(0, verticalOvershoot) / (p.height * 0.45))
            onDragEnded: { if (p.sh.appsArrastre) p.sh.soltarApps(verticalOvershoot >= -55 && p.sh.appsProgreso > 0.72); else if (verticalOvershoot < -60) p.sh.inicio() }
            delegate: Item { required property var modelData; required property int index; width: ListView.view.width; height: 62
                readonly property string l: Catalogo.llano(modelData.nombre)[0].toUpperCase()
                Texto { x: 12; anchors.verticalCenter: parent.verticalCenter; visible: index === 0 || Catalogo.llano(p.halladas[index - 1].nombre)[0].toUpperCase() !== parent.l; text: parent.l; t: 24; font.weight: Font.Bold; color: Tema.suave }
                IconoApp { x: 46; app: modelData; lado: 46; anchors.verticalCenter: parent.verticalCenter }
                Texto { x: 106; width: parent.width - 112; anchors.verticalCenter: parent.verticalCenter; text: modelData.nombre; t: 21; font.weight: Font.Medium; maximumLineCount: 1; elide: Text.ElideRight }
                Toque { onToque: p.sh.abrir(modelData); onPressAndHold: p.menu(modelData) } }
        }
        Flickable { visible: p.mezcla; clip: true; anchors.fill: g; contentHeight: cr.height; boundsBehavior: Flickable.StopAtBounds
            Column { id: cr; width: parent.width; spacing: 12
                Texto { visible: !p.halladas.length && !p.gente.length && !p.ajustes.length; x: 12; width: parent.width - 24; text: "Nada en el teléfono coincide."; t: 18; color: Tema.suave }
                Flow { width: parent.width; Repeater { model: p.mezcla ? p.halladas.slice(0, 8) : []; CeldaApp { required property var modelData; app: modelData; width: Math.floor(cr.width / Tema.columnas); onToque: p.sh.abrir(modelData); onLarga: p.menu(modelData) } } }
                Grupo { Repeater { model: p.gente; Fila { required property var modelData; titulo: modelData.nombre; detalle: modelData.numeros.length ? modelData.numeros[0][0] : ""; icono: Iconos.persona; onToque: p.sh.opcionesContacto(modelData) } } }
                Grupo { Repeater { model: p.ajustes; Fila { required property var modelData; titulo: modelData[1]; detalle: "Ajustes"; icono: Iconos.ajustes; onToque: p.sh.ajustar(modelData[0]) } } }
                Grupo { visible: p.sh.apps.some(a => a.pieza === "Navegador"); Fila { titulo: "Buscar «" + busca.valor.trim() + "» en internet"; icono: Iconos.mundo; onToque: p.sh.buscarWeb(busca.valor.trim()) } } } }
        Campo { id: busca; pista: "Apps, contactos y ajustes"; icono: "M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13zM15.5 15.5L20 20"; r: 28; anchors { left: parent.left; right: parent.right; margins: 20; bottom: b.top; bottomMargin: 6 } onAceptar: if (p.halladas.length === 1) p.sh.abrir(p.halladas[0]) }
        Pildora { id: b; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: Teclado.abierto ? Teclado.alto : 32; sh: p.sh; onInicio: p.sh.inicio(); onRecientes: p.sh.ir("recientes") }
    }
}
