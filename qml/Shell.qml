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
    onCandadoChanged: {
        nucleo.teclado(principal, candado)
        if (!candado) { bienvenida(); return }
        cerrarPregunta()
        Teclado.cerrar(); panel = false; panelArrastre = false; panelProgreso = 0; appsArrastre = false; appsProgreso = 0; recientesArrastre = false; recientesProgreso = 0; esperando = null; avisoTexto = ""; banner = false; nota = null; foto = null
        if (llamada && llamada.estado === "entrante") verLlamada = true
    }
    readonly property QtObject parte8: Timer { interval: 1000; repeat: true; running: shell.candadoEspera > 0; onTriggered: shell.candadoEspera-- }
    property bool energia: false         // menú del botón de encendido
    onApagadaChanged: if (apagada) energia = false
    property bool apagada: false         // pantalla apagada con el botón
    property bool afuera: false          // hay una app del sistema delante
    property string pantalla: "inicio"
    onPantallaChanged: { appsArrastre = false; appsProgreso = pantalla === "apps" ? 1 : 0; recientesArrastre = false; recientesProgreso = pantalla === "recientes" ? 1 : 0 }
    property var pila: []
    property bool panel: false
    property bool panelArrastre: false
    property real panelProgreso: 0
    Behavior on panelProgreso { enabled: !shell.panelArrastre; NumberAnimation { duration: Tema.medio; easing.type: Easing.OutCubic } }
    property bool appsArrastre: false
    property real appsProgreso: 0
    Behavior on appsProgreso { enabled: !shell.appsArrastre; NumberAnimation { duration: Tema.medio; easing.type: Easing.OutCubic } }
    property bool recientesArrastre: false
    property real recientesProgreso: 0
    Behavior on recientesProgreso { enabled: !shell.recientesArrastre; NumberAnimation { duration: Tema.medio; easing.type: Easing.OutCubic } }
    function arrastrarPanel(p) { if (estreno || candado || verLlamada) return; panelArrastre = true; panelProgreso = Math.max(0, Math.min(1, p)) }
    function soltarPanel(abrir) { panelArrastre = false; if (panel !== abrir) panel = abrir; else panelProgreso = panel ? 1 : 0 }
    function arrastrarApps(p) { if (estreno || candado || verLlamada) return; appsArrastre = true; appsProgreso = Math.max(0, Math.min(1, p)) }
    function soltarApps(abrir) { appsArrastre = false; if (abrir) { if (pantalla !== "apps") ir("apps"); else appsProgreso = 1 } else { if (pantalla === "apps") inicio(); else appsProgreso = 0 } }
    function arrastrarRecientes(p) { if (estreno || candado || verLlamada) return; recientesArrastre = true; recientesProgreso = Math.max(0, Math.min(1, p)) }
    function soltarRecientes(abrir) { recientesArrastre = false; if (abrir) { if (pantalla !== "recientes") ir("recientes"); else recientesProgreso = 1 } else { if (pantalla === "recientes") inicio(); else recientesProgreso = 0 } }
    property var estado: ({})
    property var red: estado.red || ({})
    property var modem: red.modem || ({})
    property var apps: []
    property var ventanas: []
    property var pantallas: []
    property bool buscandoPantallas: false
    property var notas: []
    property var nota: null              // la que se muestra encima
    // Al terminar, Ajustes se cierra antes de que llegue aquí lo guardado: por eso se espera.
    onAfueraChanged: if (afuera) Teclado.cerrar(); else { nucleo.orden({ o: "ocultar_teclado" }); if (estreno) regreso.restart() }
    property bool tecladoActivo: false
    property bool tecladoVisible: false
    readonly property bool tecladoCerrado: !enApp
    onTecladoCerradoChanged: nucleo.orden({ o: "bloqueo_teclado", v: tecladoCerrado })
    onEnAppChanged: nucleo.orden({ o: "en_app", v: enApp })
    readonly property QtObject parte9: Timer { id: notaFin; interval: 6000; onTriggered: shell.nota = null }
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
    property bool nmMano: false
    readonly property bool nmHora: { if (Tema.a.nmHora !== "si") return false; const h = Qt.formatTime(hora, "HH:mm"), d = Tema.a.nmDe || "22:00", a = Tema.a.nmA || "07:00"; return d <= a ? h >= d && h < a : h >= d || h < a }
    readonly property bool noMolestar: nmMano || nmHora
    // Inicio, widgets y datos de otras apps
    property var guardado: null          // disposición elegida; sin ella vale la de fábrica
    property bool guardadoListo: false
    readonly property var disposicion: guardado ? guardado : Catalogo.fabrica(apps)
    property var widgets: ({})
    property var contactos: []
    property var medios: null
    property real proxima: 0             // hora de la próxima alarma, en segundos
    property var alarma: null            // la que está sonando
    property var previas: ({})
    property var trasAbrir: null         // lo que se pidió desde el bloqueo
    function guardarInicio(d) { guardado = d; nucleo.orden({ o: "guardar_inicio", v: d }) }
    function paginaNueva() { const d = JSON.parse(JSON.stringify(disposicion)); d.paginas.push([]); guardado = d }
    function agregarInicio(it) { const d = JSON.parse(JSON.stringify(disposicion)); d.paginas[d.paginas.length - 1].push(it); guardarInicio(d) }
    function appPorId(id) { return apps.find(a => a.id === id) || null }
    function abrirPropia(n) { const a = apps.find(x => x.pieza === n); if (a) { afuera = false; abrir(a) } else if (n === "Transmitir") { afuera = false; ir("transmitir") } else avisar(n + " no está instalada.") }
    // Primer encendido: la bienvenida se queda hasta terminarla, y nunca encima del bloqueo.
    // Si Ajustes falla tres veces se deja usar el teléfono; vuelve a salir en el siguiente encendido.
    property int saludos: 0
    readonly property bool estreno: leido && Tema.a.iniciado !== "si" && saludos < 4 && apps.some(x => x.id === "org.libilos.Ajustes.desktop")
    readonly property QtObject parte15: Timer { id: regreso; interval: 2000; onTriggered: shell.bienvenida() }
    onEsperandoChanged: if (!esperando && estreno) regreso.restart()
    onPanelChanged: { if (panel) nucleo.orden({ o: "ocultar_teclado" }); if (panel && estreno) { panel = false; return } panelArrastre = false; panelProgreso = panel ? 1 : 0 }
    property bool leido: false
    function bienvenida() {
        if (!estreno || bloqueado || candado || afuera || esperando) return
        const id = "org.libilos.Ajustes.desktop", v = ventanaDe(id)
        if (v) { activar(v.id); return }
        saludos++; if (saludos < 4) abrirEn(id, "bienvenida")
    }
    onBloqueadoChanged: if (!bloqueado) bienvenida()
    function abrirEn(id, v) { const a = appPorId(id); if (!a) { avisar("Esa app no está instalada."); return } panel = false; esperando = a; abriendo.restart(); nucleo.orden({ o: "abrir_en", id: id, v: v }) }
    function abrirAtajo(it) {
        if (it.tipo === "accion") { const a = appPorId(it.id); if (!a) { avisar("Esa app ya no está instalada."); return } esperando = a; abriendo.restart(); nucleo.orden({ o: "abrir", id: it.id, accion: it.accion }) }
        else if (it.tipo === "contacto") preguntar({ titulo: it.n, texto: it.u, opciones: [{ n: "Llamar", i: Iconos.llamar, f: () => llamar(it.u) }, { n: "Mensaje", i: Iconos.mensaje, f: () => nucleo.orden({ o: "direccion", v: "sms:" + it.u }) }] })
        else nucleo.orden({ o: "direccion", v: it.u })
    }
    function opcionesContacto(c) { if (!c.numeros.length) { avisar("Ese contacto no tiene número."); return } abrirAtajo({ tipo: "contacto", n: c.nombre, u: c.numeros[0][0] }) }
    function buscarWeb(t) { nucleo.orden({ o: "direccion", v: "https://duckduckgo.com/?q=" + encodeURIComponent(t) }) }
    function ajustar(s) { const a = apps.find(x => x.id === "org.libilos.Ajustes.desktop"); panel = false; if (a && s) abrirEn(a.id, s); else if (a) { afuera = false; abrir(a) } else avisar("Ajustes no está instalada.") }
    // Mantener pulsada una app: sus acciones, y lo que agregue cada pantalla.
    function menuApp(a, otras) {
        if (!a) return
        preguntar({ titulo: a.nombre, opciones: (a.acciones || []).map(x => ({ n: x.n, i: Iconos.compartir, f: () => abrirAtajo({ tipo: "accion", id: a.id, accion: x.k }) })).concat(otras || []).concat([{ n: "Información de la app", i: Iconos.info, f: () => ajustar("app=" + a.id) }]) })
    }
    function preguntar(o) { principal.dialogo.abrir(o) }
    function cerrarPregunta() { principal.dialogo.cerrar() }
    // El nombre del contacto, si está; si no, el número.
    function nombreDe(n) { if (!n) return "Número oculto"; const k = n.replace(/\D/g, "").slice(-10), c = k.length > 6 ? contactos.find(x => x.numeros.some(y => y[1].slice(-10) === k)) : null; return c ? c.nombre : n }
    function modoAvisos(id) { return (Tema.a.avisosApps || {})[id] || "si" }
    function ponerAvisos(id, v) { const o = Object.assign({}, Tema.a.avisosApps || {}); if (v === "si") delete o[id]; else o[id] = v; Tema.poner("avisosApps", o); avisar(v === "no" ? "Esta app ya no enviará avisos." : v === "callada" ? "Sus avisos llegarán sin sonido." : "Avisos permitidos.") }
    // La que se veía se fue al escritorio. Se espera un poco: al pasar de una app a otra hay un instante sin ninguna.
    readonly property QtObject parte14: Timer { id: sinFrente; interval: 200; onTriggered: if (shell.afuera && !shell.actual && !shell.esperando) shell.afuera = false }
    readonly property QtObject parte13: Timer { id: captura; interval: 450; onTriggered: nucleo.orden({ o: "capturar" }) }
    function capturar() { panel = false; captura.restart() }
    // Lo recién capturado o grabado: { ruta, video }. Se ve unos segundos, también sobre una app.
    property var foto: null
    readonly property QtObject parte16: Timer { id: fotoFin; interval: 6000; onTriggered: shell.foto = null }
    function verFoto() { const f = foto; foto = null; if (f) abrirEn(f.video ? "org.libilos.Video.desktop" : "org.libilos.Galeria.desktop", "file://" + encodeURI(f.ruta).replace(/#/g, "%23").replace(/\?/g, "%3F")) }
    property var llamada: null
    property bool verLlamada: false
    property bool banner: false
    // Una llamada no se ve en la pantalla a la que se transmite.
    readonly property bool reservado: verLlamada || banner
    onReservadoChanged: nucleo.orden({ o: "reservar", v: reservado })
    // El aviso fijo de Transmitir dura lo mismo que la transmisión.
    readonly property bool transmite: notas.some(n => minimo(n.escritorio) === "org.libilos.transmitir")
    property bool altavoz: false
    property bool silencio: false
    property real inicioLlamada: 0
    property date hora: new Date()
    readonly property var actual: ventanas.find(v => v.activa) || null

    function ir(p) {
        if (p === pantalla || estreno) return
        pila = p === "inicio" ? [] : pila.concat([pantalla])
        pantalla = p; panel = false; Teclado.cerrar()
    }
    function atras() {
        if (Teclado.abierto) { Teclado.cerrar(); return }
        if (energia) { energia = false; return }
        if (principal.dialogo.visible) { cerrarPregunta(); return }
        if (panel) { panel = false; return }
        if (verLlamada) { verLlamada = false; return }
        if (!pila.length) { pantalla = "inicio"; return }
        const p = pila[pila.length - 1]; pila = pila.slice(0, -1); pantalla = p
    }
    function inicio() { cerrarPregunta(); if (estreno) { verLlamada = false; Teclado.cerrar(); return } afuera = false; verLlamada = false; panel = false; pila = []; pantalla = "inicio"; Teclado.cerrar() }
    function avisar(t) { avisoTexto = t; avisoFin.restart() }
    property string avisoTexto: ""
    readonly property QtObject parte1: Timer { id: avisoFin; interval: 3200; onTriggered: shell.avisoTexto = "" }

    function minimo(id) { return (id || "").replace(/\.desktop$/, "").toLowerCase() }
    function ventanaDe(a) {
        const id = minimo(typeof a === "string" ? a : a && a.id)
        const cl = minimo(typeof a === "string" ? "" : a && a.clase)
        return ventanas.find(v => { const x = minimo(v.app); return x === id || (cl && x === cl) })
    }
    function abrir(a) {
        Teclado.cerrar()
        if (a.propia) { ir(a.propia); return }
        const v = ventanaDe(a)
        if (v) { activar(v.id); return }
        esperando = a; abriendo.restart()
        nucleo.orden({ o: "abrir", id: a.id })
    }
    // Qué app abrió a cuál, para volver a ella al cerrar la segunda. Lo que se abre desde la Shell no tiene origen.
    // Son números reales porque los identificadores no caben en un entero.
    property var origen: ({}); property real frente: -1; property real elegida: -1
    function activar(id) { elegida = id; nucleo.orden({ o: "ventana", accion: "activar", id: id }); panel = false; esperando = null; afuera = true }
    // Mientras la app crea su ventana se muestra su icono.
    property var esperando: null
    readonly property QtObject parte2: Timer { id: abriendo; interval: 15000; onTriggered: if (shell.esperando) { shell.avisar(shell.esperando.nombre + " tarda en abrir."); shell.esperando = null } }
    function llamar(n) { nucleo.orden({ o: "llamar", numero: n }) }

    readonly property QtObject parte3: Timer { interval: 1000; running: !shell.bloqueado; repeat: true; triggeredOnStart: true; onTriggered: shell.hora = new Date() }

    readonly property QtObject parte4: Connections {
        target: nucleo
        function onEvento(m) { if (nucleo.depura) console.log(JSON.stringify(m).slice(0, 300), shell.completa, principal.visible)
            switch (m.t) {
            case "prueba": if (nucleo.depura) { if (m.ir) { inicio(); ir(m.ir) } if (m.tema) Tema.cargar(m.tema) } break
            case "ajustes": Tema.cargar(m.v); leido = true; bienvenida(); break
            case "inicio": shell.guardado = m.v && m.v.paginas ? m.v : null; shell.guardadoListo = true; break
            case "widgets": shell.widgets = m.v; break
            case "contactos": shell.contactos = m.v; break
            case "medios": shell.medios = m.v || null; break
            case "proxima": shell.proxima = m.v; break
            case "alarma": shell.alarma = m.v && m.v.titulo !== undefined ? m.v : null; if (shell.alarma) { shell.panel = false; nucleo.orden({ o: "pantalla", v: true }) } break
            case "previa": { const o = Object.assign({}, shell.previas); o[m.id] = m.ruta; shell.previas = o; break }
            case "despeja": shell.foto = null; shell.avisoTexto = ""; break
            case "captura": if (!shell.candado) { shell.foto = m; fotoFin.restart() } break
            case "bloqueo":
                shell.bloqueado = m.v
                if (m.v) { Teclado.cerrar(); shell.panel = false; shell.panelArrastre = false; shell.panelProgreso = 0 }
                break
            case "candado":
                shell.candadoTipo = m.tipo; shell.candadoFallos = m.fallos || 0; shell.candadoEspera = m.espera || 0; shell.candado = m.v
                if (!m.v && shell.trasAbrir) { const f = shell.trasAbrir; shell.trasAbrir = null; Qt.callLater(f) }
                break
            case "pantalla": shell.apagada = !m.v; break
            case "energia": Teclado.cerrar(); shell.energia = true; break
            case "volumen": shell.avisar("Volumen " + m.v + " %"); break
            case "estado": shell.estado = m.v; break
            case "apps": shell.apps = Catalogo.ordenar(m.v); bienvenida(); break
            case "ventanas": {
                const antes = shell.ventanas.map(v => v.id), previa = shell.actual ? shell.actual.id : -1
                shell.ventanas = m.v
                const nueva = m.v.find(v => !antes.includes(v.id) || (v.activa && v.id !== previa))
                const act = m.v.find(v => v.activa), de = shell.origen[previa], viva = id => m.v.some(v => v.id === id)
                // Los identificadores se reutilizan: lo de las apps cerradas se olvida.
                const o = {}; for (const k in shell.origen) if (viva(Number(k)) && viva(shell.origen[k])) o[k] = shell.origen[k]
                if (!viva(shell.frente)) shell.frente = -1
                if (act && act.id !== shell.frente) {
                    if (shell.esperando || shell.elegida === act.id || !shell.afuera || shell.frente < 0) delete o[act.id]
                    else if (o[shell.frente] !== act.id) o[act.id] = shell.frente
                    shell.frente = act.id; shell.elegida = -1
                }
                shell.origen = o
                if (nueva && shell.esperando) { shell.esperando = null; abriendo.stop(); shell.panel = false; shell.afuera = true }
                // Se cerró la que se veía y ninguna tomó su lugar: se vuelve a la que la abrió o, si no, a Inicio.
                if (act) sinFrente.stop(); else if (previa >= 0 && viva(previa)) sinFrente.restart()
                if (!m.v.length || (previa >= 0 && !m.v.some(v => v.id === previa || v.activa))) {
                    if (shell.afuera && de !== undefined && viva(de)) shell.activar(de); else shell.afuera = false
                }
                break
            }
            case "pantallas": shell.pantallas = m.v; shell.buscandoPantallas = m.buscando; break
            case "notificacion":
            {
                const modo = shell.modoAvisos(shell.appDe(m).id)
                if (modo === "no") { nucleo.orden({ o: "nota", id: m.id, accion: "" }); break }
                const n = Object.assign({ hora: Date.now() }, m), igual = x => m.id > 0 && x.id === m.id
                const nueva = !shell.notas.some(igual)
                if (!m.pasajera) shell.notas = [n].concat(shell.notas.filter(x => !igual(x))).slice(0, 30)
                if (!m.directa && (shell.noMolestar || m.urgencia === 0 || modo === "callada")) break
                if (!shell.candado && !shell.apagada && !shell.panel && !shell.verLlamada && !shell.estreno) { shell.nota = n; notaFin.restart() }
                if (nueva) nucleo.orden({ o: "avisar" })
                break
            }
            case "notificacion_fin":
                shell.notas = shell.notas.filter(x => x.id !== m.id)
                if (shell.nota && shell.nota.id === m.id) shell.nota = null
                break
            case "nota_sola": if (shell.esperando) { const a = shell.esperando; shell.esperando = null; shell.abrir(a) } break
            case "teclado_estado": shell.tecladoActivo = !!m.activo; shell.tecladoVisible = !!m.visible; break
            case "llamada": {
                const antes = shell.llamada
                shell.llamada = m.v || null
                if (!m.v) { shell.verLlamada = false; shell.banner = false; shell.silencio = false; if (antes) shell.avisar("Llamada terminada"); break }
                if (m.v.estado === "activa" && (!antes || antes.estado !== "activa")) shell.inicioLlamada = Date.now() - 1000 * m.v.segundos
                if (m.v.estado === "entrante") { if (!antes) { if (shell.candado) shell.verLlamada = true; else shell.banner = true; if (nucleo.base === "debian") nucleo.orden({ o: "pantalla", v: true }) } }
                else { shell.banner = false; if (!antes || antes.estado === "entrante") shell.verLlamada = true }
                break
            }
            case "altavoz": shell.altavoz = m.v; break
            case "aviso": shell.avisar(m.texto); break
            }
        }
    }

    // La ventana completa se ve en la Shell, con una llamada o con el panel abierto sobre una app.
    readonly property bool panelActivo: panel || panelProgreso > 0.001 || panelArrastre
    readonly property bool completa: !bloqueado && (!afuera || candado || apagada || panelActivo || verLlamada || banner || nota !== null || foto !== null || esperando !== null || alarma !== null || energia)
    // Un aviso sobre una app no la mueve ni le quita los toques.
    readonly property bool soloAviso: afuera && !candado && !apagada && (banner || nota !== null || foto !== null) && !panelActivo && !verLlamada && !esperando && !alarma && !energia
    readonly property bool sobra: !!actual && Catalogo.conTeclas.includes(minimo(actual.app))
    onSobraChanged: nucleo.orden({ o: "suprimir_teclado", v: sobra })
    readonly property bool enApp: !bloqueado && afuera && (!completa || soloAviso)
    readonly property QtObject parte5: Principal { id: principal; objectName: "principal"; visible: false; sh: shell }
    readonly property QtObject parte6: BarraArriba { id: arriba; objectName: "arriba"; visible: false; sh: shell }
    readonly property QtObject parte7: BarraAbajo { id: abajo; objectName: "abajo"; visible: false; sh: shell }
    Component.onCompleted: {
        nucleo.capa(principal, "todo", 0)
        nucleo.teclado(principal, candado)
        nucleo.capa(arriba, "arriba", 32)
        nucleo.capa(abajo, "abajo", 18)
        principal.visible = Qt.binding(() => shell.completa)
        arriba.visible = Qt.binding(() => shell.enApp)
        abajo.visible = Qt.binding(() => shell.enApp)
        nucleo.orden({ o: "bloqueo_teclado", v: tecladoCerrado })
        nucleo.orden({ o: "suprimir_teclado", v: sobra })
    }
}
