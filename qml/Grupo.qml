import QtQuick
import "."
Pieza { id: g; default property alias filas: c.data; width: parent ? parent.width : 0; r: 26; height: c.height + 8; visible: c.height > 0; Column { id: c; y: 4; width: parent.width } }
