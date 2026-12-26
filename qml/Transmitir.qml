import QtQuick
import "."
Hoja {
    id: p
    titulo: "Transmitir"
    onShChanged: if (sh) nucleo.orden({ o: "buscar_pantallas", v: true })
    Component.onDestruction: nucleo.orden({ o: "buscar_pantallas", v: false })
    readonly property var halladas: sh ? sh.pantallas.filter(x => x.pantalla) : []
    Texto { width: parent.width; t: 18; text: p.sh.buscandoPantallas ? "Buscando pantallas cercanas. Activa la función inalámbrica en tu TV." : p.halladas.length ? "Pantallas cercanas" : "No se encontró ninguna pantalla." }
    Grupo { visible: p.halladas.length > 0; Repeater { model: p.halladas; Fila { required property var modelData; titulo: modelData.nombre || "Pantalla"; detalle: modelData.modelo; icono: Tema.trazo("Transmitir"); flecha: true; onToque: p.sh.avisar("Encontrada. Conectar y transmitir llegará en otra versión.") } } }
    Boton { visible: !p.sh.buscandoPantallas; width: parent.width; texto: "Buscar de nuevo"; onToque: nucleo.orden({ o: "buscar_pantallas", v: true }) }
    Texto { width: parent.width; t: 16; color: Tema.suave; text: "Esta demo busca pantallas Miracast de verdad, pero todavía no transmite la imagen." }
}
