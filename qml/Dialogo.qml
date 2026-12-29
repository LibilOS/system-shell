import QtQuick
import "."
// abrir({ titulo, texto, campo: { pista, valor }, opciones: [{ n, d, i, si, f }], aceptar, peligro, cancelar, hacer(valor) })
Item {
    id: d
    property var o: ({})
    property bool abierto: false
    property real prog: abierto ? 1 : 0
    Behavior on prog { NumberAnimation { duration: Tema.medio; easing.type: Easing.OutCubic } }
    visible: abierto || prog > 0.001
    function abrir(x) { o = x; campo.valor = x.campo ? x.campo.valor || "" : ""; abierto = true; fl.contentY = 0; if (x.campo) Teclado.abrir(campo) }
    function cerrar() { abierto = false; if (Teclado.campo === campo) Teclado.cerrar() }
    function hacer(f, v) { cerrar(); if (f) f(v) }
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.45 * d.prog }
    MouseArea { anchors.fill: parent; onClicked: d.cerrar() }
    Pieza { r: 32; color: Tema.hojaSolida; width: parent.width - 24; x: 12; height: Math.min(parent.height - 80 - (Teclado.abierto ? Teclado.alto : 0), cc.height + 40)
        y: (parent.height - height - (Teclado.abierto ? Teclado.alto + 12 : 20)) + (1 - d.prog) * (height + 40)
        opacity: Math.min(1, d.prog * 1.4)
        MouseArea { anchors.fill: parent }
        Flickable { id: fl; anchors { fill: parent; margins: 20 } contentHeight: cc.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column { id: cc; width: parent.width; spacing: 14
                Texto { visible: text; width: parent.width; text: d.o.titulo || ""; t: 22; font.weight: Font.Bold }
                Texto { visible: text; width: parent.width; text: d.o.texto || ""; t: 17; color: Tema.suave }
                Campo { id: campo; visible: !!d.o.campo; width: parent.width; frase: true; pista: d.o.campo ? d.o.campo.pista || "" : ""; onAceptar: d.hacer(d.o.hacer, valor) }
                Grupo { visible: !!d.o.opciones; Repeater { model: d.o.opciones || []; Fila { required property var modelData; titulo: modelData.n; detalle: modelData.d || ""; icono: modelData.i || ""; fin: modelData.si ? "✓" : ""; onToque: d.hacer(modelData.f) } } }
                Row { width: parent.width; spacing: 10; visible: !!d.o.aceptar
                    Boton { width: (parent.width - 10) / 2; texto: d.o.cancelar || "Cancelar"; color: Tema.campo; tinta: Tema.texto; onToque: d.cerrar() }
                    Boton { width: (parent.width - 10) / 2; texto: d.o.aceptar || ""; color: d.o.peligro ? Tema.parar : Tema.encendido; tinta: d.o.peligro ? "#FFFFFF" : Tema.sobreEncendido; onToque: d.hacer(d.o.hacer, campo.valor) } } } } }
}
