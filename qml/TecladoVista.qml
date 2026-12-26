import QtQuick
import "."
Rectangle {
    id: k
    color: Tema.teclado
    property bool siempre: false
    readonly property bool pega: Teclado.pega
    readonly property int barra: siempre || Teclado.barra ? 46 : 0
    height: 4 * 54 + 56 + barra
    readonly property var letras: Teclado.simbolos ? ["1234567890", "@#$&-+()/*", "¿?¡!\":;_"] : ["qwertyuiop", "asdfghjklñ", "zxcvbnm"]
    readonly property var variantes: ({ a: "áàäâ", e: "éèëê", i: "íìï", o: "óòöô", u: "úùü", n: "ñ", c: "ç" })
    property string pop: ""
    property real popX: 0
    property real popY: 0
    function cap(x) { return Teclado.mayus ? x.toLocaleUpperCase() : x }
    MouseArea { anchors.fill: parent }
    component Tecla: Item {
        id: q
        property string rot: ""
        property string d: ""
        property bool alt: false
        property bool fuerte: false
        property bool letra: false
        property bool repite: false
        property real n: 1
        signal toque()
        width: 38.5 * n; height: 54
        Accessible.role: Accessible.Button; Accessible.name: rot
        Rectangle {
            id: cara
            anchors { fill: parent; margins: 2.5; topMargin: 3; bottomMargin: 3 }
            topLeftRadius: 12; topRightRadius: 12; bottomRightRadius: 12; bottomLeftRadius: 4
            color: zona.pressed || q.fuerte ? Tema.encendido : q.alt ? Tema.teclaAlt : Tema.tecla
            border.width: Tema.linea; border.color: Tema.borde
            readonly property color tinta: zona.pressed || q.fuerte ? Tema.sobreEncendido : Tema.texto
            Texto { visible: !q.d; anchors.centerIn: parent; text: q.rot; font.pixelSize: q.letra ? 24 : 17; font.weight: Font.Medium; color: cara.tinta; wrapMode: Text.NoWrap }
            Trazo { visible: q.d; d: q.d; anchors.centerIn: parent; color: cara.tinta; width: 25; height: 25 }
        }
        MouseArea {
            id: zona; anchors.fill: parent; pressAndHoldInterval: 400
            property bool larga: false
            onPressed: { larga = false; k.pop = ""; if (Tema.a.vibraTecla === "si") nucleo.orden({ o: "vibrar_tecla" }) }
            Timer { interval: 60; repeat: true; running: q.repite && zona.pressed && zona.larga; onTriggered: q.toque() }
            onClicked: if (!larga) q.toque()
            onPressAndHold: if (q.repite) larga = true; else if (q.letra && k.variantes[q.rot.toLowerCase()]) { larga = true; k.pop = q.rot.toLowerCase(); const p = q.mapToItem(k, 0, 0); k.popX = p.x; k.popY = p.y }
        }
    }
    Item { visible: k.barra > 0; width: parent.width; height: k.barra; z: 1
        Item { id: cp; visible: k.pega; width: visible ? 50 : 0; height: parent.height; Accessible.role: Accessible.Button; Accessible.name: "Lo copiado"; Trazo { anchors.centerIn: parent; width: 24; height: 24; d: "M9 4h6v3H9zM15 5.5h3V20H6V5.500h3M9 11h6M9 15h4"; color: Teclado.verCopiados ? Tema.acento || Tema.encendido : Tema.texto } MouseArea { anchors.fill: parent; onClicked: Teclado.verCopiados = !Teclado.verCopiados } }
        Row { x: cp.width; height: parent.height; Repeater { model: Teclado.ayuda ? Teclado.sugeridas : []; Item { required property string modelData; required property int index; width: (k.width - cp.width) / 3; height: k.barra; Accessible.role: Accessible.Button; Accessible.name: "Sugerencia " + modelData; Rectangle { visible: index > 0; width: 1; height: 22; anchors.verticalCenter: parent.verticalCenter; color: Tema.suave; opacity: 0.4 } Texto { anchors.centerIn: parent; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; wrapMode: Text.NoWrap; text: modelData; font.pixelSize: 18; font.weight: Font.Medium } MouseArea { anchors.fill: parent; onClicked: Teclado.elegir(modelData) } } } }
    }
    Rectangle { visible: Teclado.verCopiados && k.pega; anchors { fill: parent; topMargin: k.barra; bottomMargin: 48 } z: 2; color: Tema.teclado; MouseArea { anchors.fill: parent }
        ListView { anchors { fill: parent; margins: 8; bottomMargin: 56 } clip: true; spacing: 6; model: Teclado.verCopiados ? Teclado.copiados : []; delegate: Rectangle { required property string modelData; width: ListView.view.width; height: 50; radius: 14; color: Tema.tecla; Texto { anchors { left: parent.left; right: parent.right; margins: 14; verticalCenter: parent.verticalCenter } text: modelData.replace(/\s+/g, " ").slice(0, 120); elide: Text.ElideRight; wrapMode: Text.NoWrap; font.pixelSize: 17 } MouseArea { anchors.fill: parent; onClicked: Teclado.pegar(modelData) } } }
        Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 } height: 44; radius: 14; color: Tema.teclaAlt; Texto { anchors.centerIn: parent; text: "Borrar lo copiado"; font.pixelSize: 17 } MouseArea { anchors.fill: parent; onClicked: { nucleo.orden({ o: "olvidar_copiados" }); Teclado.verCopiados = false } } }
    }
    Column {
        y: 4 + k.barra; x: 4
        Row { Repeater { model: [...k.letras[0]]; Tecla { required property string modelData; letra: true; rot: k.cap(modelData); onToque: Teclado.escribir(modelData) } } }
        Row { Repeater { model: [...k.letras[1]]; Tecla { required property string modelData; letra: true; rot: k.cap(modelData); onToque: Teclado.escribir(modelData) } } }
        Row {
            Tecla { visible: !Teclado.simbolos; n: 1.5; alt: true; fuerte: Teclado.mayus > 0; rot: "Mayúsculas"; d: "M12 4l8 8h-4.5v5h-7v-5H4z" + (Teclado.mayus === 2 ? "M8.5 20.5h7" : ""); onToque: Teclado.mayus = (Teclado.mayus + 1) % 3 }
            Repeater { model: [...k.letras[2]]; Tecla { required property string modelData; letra: true; n: Teclado.simbolos ? 8.5 / 8 : 1; rot: k.cap(modelData); onToque: Teclado.escribir(modelData) } }
            Tecla { n: 1.5; alt: true; rot: "Borrar"; repite: true; d: "M9 5h11v14H9l-6-7zM12 9.5l5 5M17 9.5l-5 5"; onToque: Teclado.borrar() }
        }
        Row {
            Tecla { n: 1.5; alt: true; rot: Teclado.simbolos ? "abc" : "123"; onToque: Teclado.simbolos = !Teclado.simbolos }
            Tecla { letra: true; rot: ","; onToque: Teclado.escribir(",") }
            Tecla { n: 4.5; rot: "español"; onToque: Teclado.escribir(" ") }
            Tecla { letra: true; rot: "."; onToque: Teclado.escribir(".") }
            Tecla { n: 2; alt: true; fuerte: true; rot: Teclado.fuera ? "Intro" : "Listo"; onToque: Teclado.listo() }
        }
    }
    Pieza {
        visible: k.pop; r: 20; color: Tema.encendido
        width: f.width + 8; height: 60; y: k.popY - 58; x: Math.max(4, Math.min(k.width - width - 4, k.popX - 8))
        Row { id: f; x: 4; y: 4; Repeater { model: k.pop ? [...k.variantes[k.pop]] : []; Item { required property string modelData; width: 48; height: 52; Texto { anchors.centerIn: parent; text: k.cap(modelData); font.pixelSize: 26; font.weight: Font.DemiBold; color: Tema.sobreEncendido } MouseArea { anchors.fill: parent; onClicked: { Teclado.escribir(modelData); k.pop = "" } } } } }
    }
    Item { anchors { bottom: parent.bottom; left: parent.left; right: parent.right } height: 48
        Trazo { anchors.centerIn: parent; width: 26; height: 26; d: "M6 9.5l6 6 6-6"; grueso: 2.2 }
        MouseArea { anchors.fill: parent; onClicked: Teclado.esconder() }
    }
}
