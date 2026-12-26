import QtQuick
import "."
Hoja {
    titulo: "Accesibilidad"; hueco: 20
    Pieza { r: 28; width: parent.width; height: m.height + 36; Column { id: m; x: 20; y: 18; width: parent.width - 40; spacing: 4
        Texto { text: "Mamá"; t: 20; font.weight: Font.Bold } Texto { width: parent.width; text: "¿A qué hora llegas? Hice sopa."; t: 18 } Texto { text: "Hace 5 minutos"; t: 15; color: Tema.suave } } }
    Selector { titulo: "Tamaño del texto"; clave: "texto"; opciones: [["normal", "Normal"], ["grande", "Grande"], ["enorme", "Muy grande"]] }
    Selector { titulo: "Contraste"; clave: "contraste"; opciones: [["no", "Normal"], ["si", "Alto"]] }
    Texto { width: parent.width; t: 16; color: Tema.suave; text: "En esta demo se aplica a las pantallas de LibilOS, no a las demás apps." }
}
