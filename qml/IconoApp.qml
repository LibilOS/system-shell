import QtQuick
import "."
Item {
    id: i
    property var app
    property real lado: 62
    readonly property var c: Tema.icono(app && app.color ? app.color : app && app.pieza ? Tema.colorDe(app.pieza) : "loza")
    readonly property string dibujo: !app ? "" : app.trazo ? app.trazo : app.pieza && Tema.hay(app.pieza) ? Tema.trazo(app.pieza) : ""
    width: lado; height: lado
    Rectangle {
        id: base
        anchors.fill: parent; color: i.c[0]; clip: false
        readonly property real k: i.lado / 62
        readonly property real grande: ({ mosaico: 22, circulo: 31, cuadrado: 17 })[Tema.a.forma] * k
        topLeftRadius: grande; topRightRadius: grande; bottomRightRadius: grande
        bottomLeftRadius: Tema.a.forma === "mosaico" ? 7 * k : grande
        border.width: Tema.linea; border.color: Tema.borde
        // Cuarto de círculo en la esquina: la pieza de azulejo.
        Cuarto { visible: !Tema.alto; anchors { right: parent.right; top: parent.top } lado: 34 * base.k; esquina: base.grande; color: i.c[1] }
    }
    Trazo { visible: i.dibujo; anchors.centerIn: parent; width: i.lado * 32 / 62; height: width; d: i.dibujo; color: i.c[2] }
    Image { visible: source != ""; anchors.centerIn: parent; width: i.lado * 0.68; height: width; sourceSize: Qt.size(160, 160); asynchronous: true; fillMode: Image.PreserveAspectFit; source: i.app && !i.dibujo && i.app.icono ? "file://" + i.app.icono : "" }
    Texto { visible: i.app && !i.dibujo && !i.app.icono; anchors.centerIn: parent; text: i.app ? (i.app.nombre || "?")[0].toUpperCase() : ""; t: 26; font.weight: Font.Bold; color: i.c[2] }
}
