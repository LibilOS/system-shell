import QtQuick
import "."
Hoja {
    id: p
    titulo: "Apariencia"; hueco: 20
    Selector { titulo: "Modo"; clave: "modo"; opciones: [["claro", "Claro"], ["oscuro", "Oscuro"], ["auto", "Automático"]] }
    Column { width: parent.width; spacing: 8
        Texto { text: "Color"; font.weight: Font.DemiBold }
        Row { spacing: 8; Repeater { model: [["cobalto", "Cobalto", "#2447B4"], ["verde", "Verde", "#056347"], ["grana", "Grana", "#91263E"], ["carbon", "Carbón", "#454C5C"]]
            Item { required property var modelData; width: (p.width - 56) / 4; height: 62 + nm.height; Accessible.role: Accessible.RadioButton; Accessible.name: modelData[1]
                Pieza { anchors.horizontalCenter: parent.horizontalCenter; r: 21; width: 60; height: 60; color: "transparent"; border.width: Tema.a.tono === modelData[0] ? 3 : 0; border.color: Tema.encendido; Pieza { anchors.fill: parent; anchors.margins: 6; r: 17; color: modelData[2]; border.width: 0 } }
                Texto { id: nm; y: 62; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData[1]; t: 15 }
                Toque { onToque: Tema.poner("tono", modelData[0]) } } } }
    }
    Selector { titulo: "Lista de apps"; clave: "lista"; opciones: [["cuadricula", "Cuadrícula"], ["lista", "Lista"]] }
    Selector { titulo: "Forma de los iconos"; clave: "forma"; opciones: [["mosaico", "Mosaico"], ["circulo", "Círculo"], ["cuadrado", "Cuadrado"]] }
    Selector { titulo: "Nombres de las apps"; clave: "nombres"; opciones: [["si", "Mostrar"], ["no", "Ocultar"]] }
    Selector { titulo: "Fondo"; clave: "fondo"; opciones: [["piezas", "Piezas"], ["liso", "Liso"]] }
    Column { width: parent.width; spacing: 8; Texto { text: "Transparencia: " + Tema.a.transp + " %"; font.weight: Font.DemiBold }
        Deslizador { width: parent.width; nombre: "Transparencia"; icono: Tema.trazo("Apariencia"); valor: Tema.a.transp * 2.5; onCambio: v => { const n = Math.round(v / 2.5 / 5) * 5; if (n !== Tema.a.transp) Tema.poner("transp", n) } } }
    Boton { visible: Tema.cambiado; width: parent.width; texto: "Volver a Mosaico"; color: Tema.campo; tinta: Tema.texto; onToque: Tema.volver() }
}
