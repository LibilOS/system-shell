import QtQuick
import QtQuick.Window
import "."
Window {
    id: w
    property var sh
    color: Tema.p.dock
    // Saca el teclado cuando la app tiene un campo de texto y está escondido.
    readonly property bool falta: sh.tecladoActivo && !sh.tecladoVisible
    Pildora {
        sh: w.sh; tinta: Tema.sobreFondo
        // La app aún se ve entera: es el momento de guardar su imagen para Recientes.
        onEmpieza: if (w.sh.actual) nucleo.orden({ o: "previa", id: w.sh.actual.id })
        width: 393; height: w.height * 393 / Math.max(1, w.width); scale: w.width / 393; transformOrigin: Item.TopLeft
        onInicio: w.sh.inicio()
        onRecientes: { w.sh.inicio(); w.sh.ir("recientes") }
        MouseArea {
            visible: w.falta; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 84
            Accessible.role: Accessible.Button; Accessible.name: "Mostrar teclado"
            onPressed: nucleo.orden({ o: "mostrar_teclado" })
            Trazo { anchors { right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter } width: 17; height: 17; color: Tema.sobreFondo; grueso: 2; d: "M2 5h20v14H2zM6 9.5h.01M10 9.5h.01M14 9.5h.01M18 9.5h.01M7 14.5h10" }
        }
        onPrevia: { const o = w.sh.ventanas.find(v => !v.activa); if (o) w.sh.activar(o.id) }
    }
}
