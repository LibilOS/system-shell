import QtQuick
import "."
Hoja {
    id: p
    titulo: "Ajustes"
    readonly property var grupos: [
        [["Wi-Fi", p.sh.red.wifi ? (p.sh.red.ssid || "Sin conectar") : "Apagado", "wifi", "wifi"], ["Datos móviles", p.sh.modem.operador ? p.sh.modem.operador + (p.sh.modem.tec ? ", " + p.sh.modem.tec : "") : "Sin señal", "datos", "Datos móviles"], ["Bluetooth", p.sh.red.bt ? "Encendido" : "Apagado", "bt", "Bluetooth"], ["Transmitir", "Buscar pantallas cercanas", "Transmitir", "transmitir"]],
        [["Apariencia", "Colores, iconos y lista de apps", "Apariencia", "apariencia"], ["Pantalla", "Brillo", "Pantalla", "Pantalla"], ["Sonido", "Volumen", "Sonido y vibración", "Sonido"], ["Batería", (p.sh.estado.bateria && p.sh.estado.bateria.nivel >= 0) ? p.sh.estado.bateria.nivel + " %" : "", "Batería", "Batería"]],
        [["Accesibilidad", "Tamaño del texto y contraste", "Accesibilidad", "accesibilidad"], ["Bloqueo y seguridad", nucleo.base !== "debian" ? "Lo gestiona el sistema de pruebas" : p.sh.candadoTipo === "pin" ? "PIN" : p.sh.candadoTipo ? "Contraseña" : "Sin bloqueo", "Bloqueo y seguridad", "Bloqueo y seguridad"], ["Sistema", "Versión de la demo y salida", "Sistema", "Sistema"]]]
    Campo { id: q; width: parent.width; pista: "Buscar en Ajustes"; icono: "M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13zM15.5 15.5L20 20" }
    Repeater { model: p.sh ? p.grupos.map(g => g.filter(x => Catalogo.llano(x[0] + " " + x[1]).includes(Catalogo.llano(q.valor.trim())))).filter(g => g.length) : []
        Grupo { required property var modelData; Repeater { model: modelData; Fila { required property var modelData; titulo: modelData[0]; detalle: modelData[1]; icono: Tema.trazo(modelData[2]); flecha: true
            onToque: { const d = modelData[3]; if (["wifi", "transmitir", "apariencia", "accesibilidad"].includes(d)) p.sh.ir(d); else { p.sh.seccion = d; p.sh.ir("seccion") } } } } } }
}
