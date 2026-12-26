import QtQuick
import QtQuick.Window
import "."

// Raíz: recibe los mensajes del núcleo y decide qué ventana se ve.
QtObject {
    id: shell
    property bool bloqueado: true
    // Bloqueo propio: cerrado hasta que el núcleo diga lo contrario.
    property bool candado: nucleo.base === "debian"
    property string candadoTipo: ""      // "pin", "clave" o nada
    property int candadoFallos: 0
    property int candadoEspera: 0
    property var claveModo: ({ quitar: false, tipo: "pin" })
    onCandadoChanged: {
        nucleo.teclado(principal, candado)
        if (!candado) return
        Teclado.cerrar(); panel = false; esperando = null; avisoTexto = ""; banner = false; nota = null
        if (pantalla === "clave") atras()
        if (llamada && llamada.estado === "entrante") verLlamada = true
    }
    readonly property QtObject parte8: Timer { interval: 1000; repeat: true; running: shell.candadoEspera > 0; onTriggered: shell.candadoEspera-- }
    function ponerClave(tipo, quitar) { claveModo = { tipo: tipo, quitar: !!quitar }; ir("clave") }
    property bool apagada: false         // pantalla apagada con el botón
    property bool afuera: false          // hay una app del sistema delante
    property string pantalla: "inicio"
    property string seccion: ""
    property var pila: []
    property bool panel: false
    property var estado: ({})
    property var red: estado.red || ({})
    property var modem: red.modem || ({})
    property var apps: []
    property var ventanas: []
    property var redes: []
    property bool buscandoRedes: false
    property var pantallas: []
    property bool buscandoPantallas: false
    property var conexion: ({})
    property var registro: []
    property var notas: []
    property var nota: null              // la que se muestra encima
    onAfueraChanged: if (afuera) Teclado.cerrar()
    readonly property QtObject parte9: Timer { id: notaFin; interval: 6000; onTriggered: shell.nota = null }
    readonly property QtObject parte10: Timer { id: tecladoFin; interval: 150; onTriggered: Teclado.soltar() }
    readonly property QtObject parte11: Connections { target: Teclado; function onEnviar(orden) { nucleo.orden(orden) } }
    function appDe(n) { const k = minimo(n.escritorio); return apps.find(a => k && minimo(a.id) === k) || { id: "", nombre: n.app || "Sistema", pieza: "", icono: "" } }
    function quitarNota(n) { notas = notas.filter(x => x !== n); if (nota === n) nota = null; if (n.id) nucleo.orden({ o: "nota", id: n.id, accion: "" }) }
    function borrarNotas() { notas.slice().forEach(quitarNota) }
    function usarNota(n, k) {
        const a = appDe(n), v = a.id ? ventanaDe(a.id) : null, tiene = (n.acciones || []).some(x => x.k === k)
        if (tiene) nucleo.orden({ o: "nota", id: n.id, accion: k }); else quitarNota(n)
        notas = notas.filter(x => x !== n); if (nota === n) nota = null
        if (k !== "default" || !a.id) return
        // Si la app atiende el toque, ella abre su ventana; si no, la abre la Shell.
        if (v || !tiene) abrir(a); else { esperando = a; abriendo.restart() }
    }
    property bool noMolestar: false
    property var llamada: null
    property bool verLlamada: false
    property bool banner: false
    property bool altavoz: true
    property bool silencio: false
    property real inicioLlamada: 0
    property date hora: new Date()
    readonly property var actual: ventanas.find(v => v.activa) || null

    function ir(p) {
        if (p === pantalla) return
        pila = p === "inicio" ? [] : pila.concat([pantalla])
        pantalla = p; panel = false; Teclado.cerrar()
    }
    function atras() {
        if (Teclado.abierto) { Teclado.cerrar(); return }
        if (panel) { panel = false; return }
        if (verLlamada) { verLlamada = false; return }
        if (!pila.length) { pantalla = "inicio"; return }
        const p = pila[pila.length - 1]; pila = pila.slice(0, -1); pantalla = p
    }
    function inicio() { afuera = false; verLlamada = false; panel = false; pila = []; pantalla = "inicio"; Teclado.cerrar() }
    function avisar(t) { avisoTexto = t; avisoFin.restart() }
    property string avisoTexto: ""
    readonly property QtObject parte1: Timer { id: avisoFin; interval: 3200; onTriggered: shell.avisoTexto = "" }

    function minimo(id) { return (id || "").replace(/\.desktop$/, "").toLowerCase() }
    function ventanaDe(id) { return ventanas.find(v => minimo(v.app) === minimo(id)) }
    function abrir(a) {
        Teclado.cerrar()
        if (a.propia) { ir(a.propia); return }
        const v = ventanaDe(a.id)
        if (v) { activar(v.id); return }
        esperando = a; abriendo.restart()
        nucleo.orden({ o: "abrir", id: a.id })
    }
    function activar(id) { nucleo.orden({ o: "ventana", accion: "activar", id: id }); panel = false; esperando = null; afuera = true }
    // Mientras la app crea su ventana se muestra su icono.
    property var esperando: null
    readonly property QtObject parte2: Timer { id: abriendo; interval: 15000; onTriggered: if (shell.esperando) { shell.avisar(shell.esperando.nombre + " tarda en abrir."); shell.esperando = null } }
    function llamar(n) { nucleo.orden({ o: "llamar", numero: n }) }

    readonly property QtObject parte3: Timer { interval: 1000; running: !shell.bloqueado; repeat: true; triggeredOnStart: true; onTriggered: shell.hora = new Date() }

    readonly property QtObject parte4: Connections {
        target: nucleo
        function onEvento(m) { if (nucleo.depura) console.log(JSON.stringify(m).slice(0, 300), shell.completa, principal.visible)
            switch (m.t) {
            case "prueba": if (nucleo.depura) { if (m.ir) { inicio(); seccion = m.seccion || ""; ir(m.ir) } if (m.tema) Tema.cargar(m.tema) } break
            case "ajustes": Tema.cargar(m.v); break
            case "bloqueo":
                shell.bloqueado = m.v
                if (m.v) { Teclado.cerrar(); shell.panel = false }
                break
            case "candado":
                shell.candadoTipo = m.tipo; shell.candadoFallos = m.fallos || 0; shell.candadoEspera = m.espera || 0; shell.candado = m.v
                break
            case "pantalla": shell.apagada = !m.v; break
            case "volumen": shell.avisar("Volumen " + m.v + " %"); break
            case "estado": shell.estado = m.v; break
            case "apps": shell.apps = Catalogo.ordenar(m.v); break
            case "ventanas": {
                const antes = shell.ventanas.map(v => v.id), previa = shell.actual ? shell.actual.id : -1
                shell.ventanas = m.v
                const nueva = m.v.find(v => !antes.includes(v.id) || (v.activa && v.id !== previa))
                if (nueva && shell.esperando) { shell.esperando = null; abriendo.stop(); shell.panel = false; shell.afuera = true }
                if (!m.v.length) shell.afuera = false
                break
            }
            case "redes": shell.redes = m.v; shell.buscandoRedes = m.buscando; break
            case "pantallas": shell.pantallas = m.v; shell.buscandoPantallas = m.buscando; break
            case "conexion":
                shell.conexion = m
                if (m.estado === "lista") shell.avisar("Conectado a " + m.ssid)
                if (m.estado === "error") shell.avisar(m.motivo)
                break
            case "registro": shell.registro = m.v; break
            case "notificacion":
            {
                const n = Object.assign({ hora: Date.now() }, m), igual = x => m.id > 0 && x.id === m.id
                const nueva = !shell.notas.some(igual)
                if (!m.pasajera) shell.notas = [n].concat(shell.notas.filter(x => !igual(x))).slice(0, 30)
                if (shell.noMolestar || m.urgencia === 0) break
                if (!shell.candado && !shell.apagada && !shell.panel && !shell.verLlamada) { shell.nota = n; notaFin.restart() }
                if (nueva) nucleo.orden({ o: "avisar" })
                break
            }
            case "notificacion_fin":
                shell.notas = shell.notas.filter(x => x.id !== m.id)
                if (shell.nota && shell.nota.id === m.id) shell.nota = null
                break
            case "nota_sola": if (shell.esperando) { const a = shell.esperando; shell.esperando = null; shell.abrir(a) } break
            case "teclado": if (m.v) { tecladoFin.stop(); Teclado.abrirFuera(m) } else tecladoFin.restart(); break
            case "llamada": {
                const antes = shell.llamada
                shell.llamada = m.v || null
                if (!m.v) { shell.verLlamada = false; shell.banner = false; shell.silencio = false; if (antes) shell.avisar("Llamada terminada"); break }
                if (m.v.estado === "activa" && (!antes || antes.estado !== "activa")) shell.inicioLlamada = Date.now() - 1000 * m.v.segundos
                if (m.v.estado === "entrante") { if (!antes) { if (shell.candado) shell.verLlamada = true; else shell.banner = true; if (nucleo.base === "debian") nucleo.orden({ o: "pantalla", v: true }) } }
                else { shell.banner = false; if (!antes || antes.estado === "entrante") shell.verLlamada = true }
                break
            }
            case "aviso": shell.avisar(m.texto); break
            }
        }
    }

    // La ventana completa se ve en la Shell, con una llamada o con el panel abierto sobre una app.
    readonly property bool completa: !bloqueado && (!afuera || candado || apagada || panel || verLlamada || banner || nota !== null || esperando !== null)
    // Un aviso sobre una app no la mueve ni le quita los toques.
    readonly property bool soloAviso: afuera && !candado && !apagada && (banner || nota !== null) && !panel && !verLlamada && !esperando
    readonly property bool sobra: !Teclado.pedido && !!actual && Catalogo.conTeclas.includes(minimo(actual.app))
    readonly property bool enApp: !bloqueado && afuera && (!completa || soloAviso)
    readonly property QtObject parte5: Principal { id: principal; objectName: "principal"; visible: false; sh: shell }
    readonly property QtObject parte6: BarraArriba { id: arriba; objectName: "arriba"; visible: false; sh: shell }
    readonly property QtObject parte7: BarraAbajo { id: abajo; objectName: "abajo"; visible: false; sh: shell }
    readonly property QtObject parte12: TecladoApp { id: teclas; objectName: "teclado"; visible: false }
    Component.onCompleted: {
        nucleo.capa(principal, "todo", 0)
        nucleo.teclado(principal, candado)
        nucleo.capa(arriba, "arriba", 32)
        nucleo.capa(abajo, "abajo", 18)
        nucleo.capa(teclas, "teclado", teclas.alto)
        principal.visible = Qt.binding(() => shell.completa)
        arriba.visible = Qt.binding(() => shell.enApp)
        abajo.visible = Qt.binding(() => shell.enApp)
        teclas.visible = Qt.binding(() => shell.enApp && Teclado.fuera && !shell.sobra)
    }
}
