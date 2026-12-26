import QtQuick
import QtQuick.Window
import "."
Window {
    id: w
    property var sh
    color: Tema.p.dock
    Estado { sh: w.sh; chica: true; tinta: Tema.sobreFondo; width: 393; height: w.height * 393 / Math.max(1, w.width); scale: w.width / 393; transformOrigin: Item.TopLeft; onToque: w.sh.panel = true }
}
