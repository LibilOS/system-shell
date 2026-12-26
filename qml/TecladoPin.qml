import QtQuick
import "."
// Seis puntos y teclas de números. Avisa al llegar a la sexta.
Column {
    id: k
    property string valor: ""
    property color punto: Tema.texto
    property bool espera: false
    signal lleno(string pin)
    spacing: 22
    opacity: espera ? 0.45 : 1
    function limpiar() { valor = "" }
    function pulsar(x) {
        if (espera) return
        if (x === "") { valor = valor.slice(0, -1); return }
        if (valor.length >= 6) return
        valor += x
        if (valor.length === 6) k.lleno(valor)
    }
    Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 16; Accessible.name: k.valor.length + " de 6 números"
        Repeater { model: 6; Rectangle { required property int index; width: 16; height: 16; radius: 8; color: index < k.valor.length ? k.punto : "transparent"; border.width: 2; border.color: k.punto } } }
    Grid { anchors.horizontalCenter: parent.horizontalCenter; columns: 3; spacing: 10
        Repeater { model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", "<"]
            Item { id: q; required property string modelData; width: 104; height: 70
                Pieza { visible: q.modelData !== ""; anchors.fill: parent; r: 25; color: Tema.teclaPin
                    Accessible.role: Accessible.Button; Accessible.name: q.modelData === "<" ? "Borrar" : q.modelData
                    Texto { visible: q.modelData !== "<"; anchors.centerIn: parent; text: q.modelData; font.pixelSize: 30; font.weight: Font.DemiBold; color: "#FFFFFF" }
                    Trazo { visible: q.modelData === "<"; anchors.centerIn: parent; width: 28; height: 28; d: "M9 5h11v14H9l-6-7zM12 9.5l5 5M17 9.5l-5 5"; color: "#FFFFFF" }
                    Toque { enabled: !k.espera; onToque: k.pulsar(q.modelData === "<" ? "" : q.modelData); onPressAndHold: if (q.modelData === "<") k.limpiar() } } } } }
}
