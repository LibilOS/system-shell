import QtQuick
import QtQuick.Window
import "."
// El teclado sobre una app del sistema. Reserva su sitio: la app se encoge y no queda tapada.
Window {
    id: w
    color: Tema.teclado
    readonly property int alto: Math.round(vista.height * Screen.width / 393)
    TecladoVista { id: vista; siempre: true; width: 393; scale: w.width / 393; transformOrigin: Item.TopLeft }
}
