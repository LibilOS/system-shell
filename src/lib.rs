//! Núcleo de la Shell de LibilOS: habla con el sistema y avisa a la interfaz con mensajes JSON.
mod ajustes;
mod aparatos;
mod apps;
mod avisos;
mod barras;
mod bus;
mod casa;
mod clave;
mod equipo;
mod escritorio;
mod gustos;
mod llamadas;
mod lugar;
mod memorias;
mod nfc;
mod pantalla;
mod red;
mod sensores;
mod sistema;
mod teclado_bus;
mod usb;
mod ventanas;

use libilos_kit::bt;
use serde_json::{json, Value};
use std::ffi::{c_char, c_void, CStr, CString};
use std::sync::OnceLock;

type Aviso = extern "C" fn(*mut c_void, *const c_char);
struct Salida {
    f: Aviso,
    ctx: usize,
}
static SALIDA: OnceLock<Salida> = OnceLock::new();

/// Envía un mensaje a la interfaz. Se puede llamar desde cualquier hilo.
pub fn emitir(v: Value) {
    if let (Some(s), Ok(c)) = (SALIDA.get(), CString::new(v.to_string())) {
        (s.f)(s.ctx as *mut c_void, c.as_ptr());
    }
}

pub fn aviso(texto: &str) {
    emitir(json!({"t": "aviso", "texto": texto}));
}

/// Ejecuta en segundo plano; un fallo nunca detiene la interfaz.
pub fn hilo(nombre: &str, f: impl FnOnce() + Send + 'static) {
    let _ = std::thread::Builder::new().name(nombre.into()).spawn(f);
}

/// # Safety
/// `f` debe seguir siendo válida mientras viva el proceso y aceptar llamadas desde otros hilos.
#[no_mangle]
pub unsafe extern "C" fn libilos_iniciar(f: Aviso, ctx: *mut c_void) {
    if SALIDA.set(Salida { f, ctx: ctx as usize }).is_err() {
        return;
    }
    libilos_kit::salida(emitir);
    emitir(json!({"t": "ajustes", "v": ajustes::leer()}));
    hilo("ajustes", ajustes::vigilar);
    hilo("casa", casa::vigilar);
    hilo("bloqueo", sistema::vigilar_bloqueo);
    hilo("estado", sistema::vigilar_estado);
    hilo("llamadas", llamadas::vigilar);
    hilo("ventanas", ventanas::vigilar);
    equipo::limpiar(|_| true);
    pantalla::vigilar_botones();
    hilo("avisos", avisos::vigilar);
    hilo("teclado", teclado_bus::vigilar);
    hilo("apps", apps::vigilar);
    hilo("sensores", sensores::vigilar);
    hilo("oreja", sensores::vigilar_oreja);
    hilo("lugar", lugar::vigilar);
    hilo("nfc", nfc::vigilar);
    hilo("usb", usb::vigilar);
    hilo("memorias", memorias::vigilar);
}

/// La barra de tareas del modo escritorio: solo apps, ventanas y ajustes. No toca llamadas, avisos ni bloqueo.
/// # Safety
/// Lo mismo que `libilos_iniciar`.
#[no_mangle]
pub unsafe extern "C" fn libilos_escritorio(f: Aviso, ctx: *mut c_void) {
    if SALIDA.set(Salida { f, ctx: ctx as usize }).is_err() {
        return;
    }
    emitir(json!({"t": "ajustes", "v": ajustes::leer()}));
    hilo("ajustes", ajustes::vigilar);
    hilo("apps", apps::vigilar);
    hilo("escritorio", escritorio::vigilar);
}

/// # Safety
/// `texto` debe ser una cadena UTF-8 terminada en cero.
#[no_mangle]
pub unsafe extern "C" fn libilos_orden(texto: *const c_char) {
    let Ok(t) = CStr::from_ptr(texto).to_str() else { return };
    let Ok(v) = serde_json::from_str::<Value>(t) else { return };
    if escritorio::es() {
        if let Err(x) = escritorio::orden(&v) {
            aviso(&bus::explicar(&x));
        }
        return;
    }
    hilo("orden", move || ejecutar(v));
}

fn ejecutar(v: Value) {
    let s = |k: &str| v[k].as_str().unwrap_or_default().to_string();
    let n = |k: &str| v[k].as_f64().unwrap_or(0.0);
    let b = |k: &str| v[k].as_bool().unwrap_or(false);
    // La interfaz tapa la pantalla; esta es la segunda barrera.
    if clave::cerrado() && !clave::permitida(&s("o")) {
        return;
    }
    let r: Result<(), String> = match s("o").as_str() {
        "desbloquear" => clave::desbloquear(&s("clave")),
        "poner_clave" => clave::cambiar("poner", &v),
        "comprobar_clave" => clave::comprobar(&s("actual")),
        "quitar_clave" => clave::cambiar("quitar", &v),
        "ajustes" => ajustes::poner(&v["v"]),
        "guardar_inicio" => ajustes::guardar_inicio(&v["v"]),
        "direccion" => apps::abrir_direccion(&s("v")),
        "abrir_en" => apps::abrir_en(&s("id"), &s("v")),
        "musica" => casa::musica(&s("v")),
        "alarma" => casa::alarma(&s("v")),
        "apps" => {
            emitir(json!({"t": "apps", "v": apps::lista()}));
            Ok(())
        }
        "abrir" => apps::abrir(&s("id"), &s("accion")),
        "ventana" => ventanas::orden(&s("accion"), n("id") as u32),
        "brillo" => {
            barras::brillo(n("v"));
            Ok(())
        }
        "olvidar_palabras" => teclado_bus::olvidar_palabras(),
        "mostrar_teclado" => teclado_bus::mostrar(),
        "ocultar_teclado" => teclado_bus::ocultar(),
        "bloqueo_teclado" => teclado_bus::fijar_bloqueo(b("v")),
        "suprimir_teclado" => teclado_bus::fijar_suprimido(b("v")),
        "girar" => ajustes::poner(&json!({"girar": b("v")})),
        "en_app" => {
            sensores::en_app(b("v"));
            Ok(())
        }
        "volumen" => {
            barras::volumen(n("v"));
            Ok(())
        }
        "linterna" => sistema::linterna(b("v")),
        "fuerza_linterna" => {
            barras::linterna(n("v"));
            Ok(())
        }
        "bloquear" => sistema::bloquear(),
        "pantalla" => pantalla::encender(b("v")),
        "apagar" => sistema::energia("PowerOff"),
        "reiniciar" => sistema::energia("Reboot"),
        "salir" => sistema::salir(),
        "wifi" => red::wifi(b("v")),
        "datos" => red::datos(b("v")),
        "bt" => red::bluetooth(b("v")),
        "avion" => equipo::avion(b("v")),
        "compartir" => red::compartir(b("v")),
        "ahorro" => equipo::ahorro(b("v")),
        "ubicacion" => equipo::ubicacion(b("v")),
        "nfc" => nfc::poner(b("v")),
        "silencio" => sistema::silenciar(b("v")),
        "vibrar_tecla" => { std::thread::spawn(libilos_kit::vibra::toque); Ok(()) }
        "capturar" => equipo::capturar(),
        "captura_borrar" => equipo::borrar_captura(),
        "grabar" => equipo::grabar(b("v")),
        "previa" => equipo::previa(n("id") as u32),
        "buscar_wifi" => red::buscar(),
        "ver_wifi" => red::ver(b("v")),
        "ver_bt" => aparatos::ver(b("v")),
        "bt_vincular" => aparatos::usar(|| bt::vincular(&s("ruta"))),
        "bt_conectar" => aparatos::usar(|| bt::conectar(&s("ruta"), b("v"))),
        "bt_responder" => {
            bt::responder(b("v"));
            Ok(())
        }
        "conectar_wifi" => red::conectar(&s("ssid"), &s("clave"), &s("seguridad")),
        "olvidar_wifi" => red::olvidar(&s("ssid")),
        "buscar_pantallas" => red::pantallas(b("v")),
        "llamar" => llamadas::llamar(&s("numero")),
        "emergencia" => llamadas::llamar("911"),
        "contestar" => llamadas::contestar(),
        "colgar" => llamadas::colgar(),
        "tono" => llamadas::tono(&s("v")),
        "altavoz" => llamadas::altavoz(b("v")),
        "microfono" => llamadas::microfono(b("v")),
        "nota" => {
            avisos::usar(n("id") as u32, &s("accion"));
            Ok(())
        }
        "avisar" => {
            pantalla::despertar();
            std::thread::spawn(gustos::avisar);
            Ok(())
        }
        "reservar" => escritorio::reservar(b("v")),
        "borrar_registro" => llamadas::borrar_registro(),
        otra => Err(format!("orden desconocida: {otra}")),
    };
    if let Err(e) = r {
        eprintln!("libilos: {} falló: {e}", s("o"));
        aviso(&bus::explicar(&e));
    }
    if ["wifi", "datos", "bt", "linterna", "avion", "compartir", "ahorro", "ubicacion", "nfc", "silencio", "grabar", "girar"].contains(&s("o").as_str()) {
        std::thread::sleep(std::time::Duration::from_millis(350));
        sistema::publicar();
    }
}
