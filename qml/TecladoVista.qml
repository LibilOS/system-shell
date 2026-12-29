import QtQuick
import "."
// Teclado QWERTY mínimo embebido en la Shell (sin diccionario ni portapapeles).
Rectangle {
    id: k
    color: Tema.teclado
    height: 4 * 54 + 56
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
    Column {
        y: 4; x: 4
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
            Tecla { n: 2; alt: true; fuerte: true; rot: "Listo"; onToque: Teclado.listo() }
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
