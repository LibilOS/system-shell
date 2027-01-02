//! Estado del equipo: bloqueo, batería, brillo, volumen y linterna.
use crate::bus::{self, *};
use crate::{clave, emitir, llamadas, red};
use serde_json::{json, Value};
use std::process::Command;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Mutex;
use std::time::Duration;
use std::{fs, thread};

/// En los ensayos se usa un archivo corriente.
fn luz_linterna() -> String {
    std::env::var("LIBILOS_LINTERNA").ok().filter(|_| cfg!(debug_assertions)).unwrap_or_else(|| "/sys/class/leds/white:flash/brightness".into())
}
/// En los ensayos se usa una carpeta corriente en vez del control real.
fn luz_pantalla() -> String {
    std::env::var("LIBILOS_BRILLO").ok().filter(|_| cfg!(debug_assertions)).unwrap_or_else(|| "/sys/class/backlight/backlight".into())
}
/// Mientras no se confirme que está abierto, se considera bloqueado.
static BLOQUEADO: AtomicBool = AtomicBool::new(true);

/// La interfaz solo se muestra con el equipo desbloqueado. El bloqueo sigue siendo el del sistema.
pub fn vigilar_bloqueo() {
    if clave::propio() {
        BLOQUEADO.store(false, Ordering::Relaxed);
        emitir(json!({"t": "bloqueo", "v": false}));
        return clave::iniciar();
    }
    emitir(json!({"t": "candado", "v": false, "tipo": ""}));
    let mut antes = None;
    loop {
        let ahora = bus::sesion()
            .and_then(|c| bus::proxy(&c, "org.gnome.ScreenSaver", "/org/gnome/ScreenSaver", "org.gnome.ScreenSaver"))
            .and_then(|p| p.call::<_, _, bool>("GetActive", &()).map_err(|e| e.to_string()))
            // Para la pantalla virtual de pruebas y la base Debian, que todavía no tienen bloqueo.
            .unwrap_or(std::env::var_os("LIBILOS_SIN_BLOQUEO").is_none());
        let ahora = ahora && std::env::var_os("LIBILOS_SIN_BLOQUEO").is_none();
        BLOQUEADO.store(ahora, Ordering::Relaxed);
        if antes != Some(ahora) {
            emitir(json!({"t": "bloqueo", "v": ahora}));
            antes = Some(ahora);
        }
        thread::sleep(Duration::from_millis(250));
    }
}

pub fn vigilar_estado() {
    let mut n = 0u32;
    loop {
        // Bloqueado y sin mostrarse nada, basta con mirar de vez en cuando.
        if !BLOQUEADO.load(Ordering::Relaxed) || n % 10 == 0 {
            publicar();
        }
        n = n.wrapping_add(1);
        thread::sleep(Duration::from_secs(3));
    }
}

fn numero(p: &str) -> f64 {
    fs::read_to_string(p).ok().and_then(|t| t.trim().parse().ok()).unwrap_or(0.0)
}

pub fn bateria() -> Value {
    let p = bus::sistema().and_then(|c| bus::props(&c, "org.freedesktop.UPower", "/org/freedesktop/UPower/devices/DisplayDevice", "org.freedesktop.UPower.Device"));
    let Ok(p) = p else { return json!({"nivel": -1, "carga": false}) };
    if !bus::si(&p, "IsPresent") {
        return json!({"nivel": -1, "carga": false});
    }
    let nivel = p.get("Percentage").and_then(|v| v.downcast_ref::<f64>().ok()).unwrap_or(-1.0);
    json!({"nivel": nivel.round(), "carga": matches!(u32_(&p, "State"), 1 | 4), "conocido": u32_(&p, "State") != 0})
}

fn pactl(a: &[&str]) -> Result<String, String> {
    let o = Command::new("pactl").env("LC_ALL", "C").args(a).output().map_err(|e| e.to_string())?;
    if o.status.success() { Ok(String::from_utf8_lossy(&o.stdout).into_owned()) } else { Err("No se pudo cambiar el volumen.".into()) }
}

pub fn leer_volumen() -> (i64, bool) {
    if let Some(v) = llamadas::en_curso().then(llamadas::leer_volumen).flatten() {
        return (v, false);
    }
    let t = pactl(&["get-sink-volume", "@DEFAULT_SINK@"]).unwrap_or_default();
    let v = t.split_whitespace().find_map(|x| x.strip_suffix('%')).and_then(|x| x.parse().ok()).unwrap_or(-1);
    (v, pactl(&["get-sink-mute", "@DEFAULT_SINK@"]).unwrap_or_default().contains("yes"))
}

pub fn publicar() {
    static TURNO: Mutex<()> = Mutex::new(());
    let _t = TURNO.lock().unwrap_or_else(|e| e.into_inner());
    let max = numero(&format!("{}/max_brightness", luz_pantalla())).max(1.0);
    let brillo = (numero(&format!("{}/brightness", luz_pantalla())) / max * 100.0).round();
    let (vol, mudo) = leer_volumen();
    crate::equipo::revisar();
    let mut e = crate::equipo::estado();
    for (k, x) in json!({
        "bateria": bateria(), "brillo": brillo, "volumen": vol, "mudo": mudo,
        "linterna": numero(&luz_linterna()) > 0.0, "luz": nivel_linterna(), "red": red::estado()
    }).as_object().into_iter().flatten() {
        e[k] = x.clone();
    }
    emitir(json!({"t": "estado", "v": e}));
}

pub fn leer_brillo() -> f64 {
    numero(&format!("{}/brightness", luz_pantalla())) / numero(&format!("{}/max_brightness", luz_pantalla())).max(1.0) * 100.0
}
pub fn silenciar(v: bool) -> Result<(), String> {
    pactl(&["set-sink-mute", "@DEFAULT_SINK@", if v { "1" } else { "0" }]).map(|_| ())
}
pub fn brillo(v: f64) -> Result<(), String> {
    // Nunca del todo oscuro: habría que adivinar dónde tocar para volver.
    poner_brillo(v.clamp(3.0, 100.0))
}
fn poner_brillo(v: f64) -> Result<(), String> {
    let max = numero(&format!("{}/max_brightness", luz_pantalla()));
    if max < 1.0 {
        return Err("No se encontró el control de brillo.".into());
    }
    let v = (v / 100.0 * max).round().max(1.0) as u32;
    if luz_pantalla().starts_with("/tmp/") {
        return std::fs::write(format!("{}/brightness", luz_pantalla()), v.to_string()).map_err(|e| e.to_string());
    }
    static SESION: Mutex<Option<String>> = Mutex::new(None);
    let c = bus::sistema()?;
    let pon = |s: &str| bus::proxy(&c, "org.freedesktop.login1", s, "org.freedesktop.login1.Session")?.call::<_, _, ()>("SetBrightness", &("backlight", "backlight", v)).map_err(|e| e.to_string());
    // La sesión casi nunca cambia; si cambió, se vuelve a preguntar.
    let sabida = SESION.lock().unwrap_or_else(|e| e.into_inner()).clone();
    if sabida.is_some_and(|s| pon(&s).is_ok()) {
        return Ok(());
    }
    let u = bus::props(&c, "org.freedesktop.login1", "/org/freedesktop/login1/user/self", "org.freedesktop.login1.User")?;
    let (_, sesion) = u.get("Display").and_then(|d| d.downcast_ref::<zbus::zvariant::Structure>().ok()).and_then(|s| {
        let f = s.fields();
        Some((f.first()?.downcast_ref::<&str>().ok()?.to_string(), f.get(1)?.downcast_ref::<zbus::zvariant::ObjectPath>().ok()?.to_string()))
    }).ok_or("No hay una sesión activa.")?;
    pon(&sesion)?;
    *SESION.lock().unwrap_or_else(|e| e.into_inner()) = Some(sesion);
    Ok(())
}

/// Para la hora siempre a la vista: un uno por ciento.
pub fn brillo_minimo() -> Result<(), String> {
    poner_brillo(1.0)
}
pub fn volumen(v: f64) -> Result<(), String> {
    if !llamadas::en_curso() {
        let _ = pactl(&["set-sink-mute", "@DEFAULT_SINK@", "0"]);
    }
    sube_volumen(v)
}
/// Igual, sin quitar el silencio: para los pasos siguientes de un mismo arrastre.
pub fn sube_volumen(v: f64) -> Result<(), String> {
    if llamadas::en_curso() {
        return llamadas::volumen(v.clamp(0.0, 100.0).round() as u32);
    }
    pactl(&["set-sink-volume", "@DEFAULT_SINK@", &format!("{}%", v.clamp(0.0, 100.0).round())]).map(|_| ())
}

/// Un tercio de la potencia: suficiente para alumbrar sin calentar el módulo.
const NIVEL: f64 = 33.0;
fn nivel_linterna() -> f64 {
    crate::ajustes::leer()["linterna"].as_f64().unwrap_or(NIVEL).clamp(1.0, 100.0)
}
/// El 100 % es el máximo continuo que declara el equipo (150 mA), no el del destello.
fn alumbrar(nivel: f64) -> Result<(), String> {
    let f = luz_linterna();
    let max = numero(&f.replace("/brightness", "/max_brightness"));
    let n = if nivel > 0.0 { (max * nivel / 100.0).ceil().max(1.0) as u32 } else { 0 };
    fs::write(f, n.to_string()).map_err(|e| e.to_string())
}
pub fn linterna(v: bool) -> Result<(), String> {
    alumbrar(if v { nivel_linterna() } else { 0.0 })
}
/// Solo alumbra si ya estaba encendida.
pub fn prueba_linterna(v: f64) -> Result<(), String> {
    if numero(&luz_linterna()) > 0.0 { alumbrar(v) } else { Ok(()) }
}
/// Cambia la fuerza y la recuerda para la próxima vez.
pub fn fuerza_linterna(v: f64) -> Result<(), String> {
    let v = v.clamp(1.0, 100.0).round();
    prueba_linterna(v)?;
    crate::ajustes::poner(&json!({"linterna": v}))
}

pub fn bloquear() -> Result<(), String> {
    if clave::propio() {
        return if clave::cerrar() { Ok(()) } else { Err("Primero crea un PIN o una contraseña en Bloqueo y seguridad.".into()) };
    }
    let c = bus::sesion()?;
    bus::proxy(&c, "org.gnome.ScreenSaver", "/org/gnome/ScreenSaver", "org.gnome.ScreenSaver")?.call::<_, _, ()>("Lock", &()).map_err(|e| e.to_string())
}

/// Un paso de los botones de volumen.
pub fn volumen_paso(d: i64) {
    let (v, _) = leer_volumen();
    if v >= 0 && volumen((v + d) as f64).is_ok() {
        emitir(json!({"t": "volumen", "v": (v + d).clamp(0, 100)}));
        publicar();
    }
}

pub fn energia(accion: &str) -> Result<(), String> {
    let c = bus::sistema()?;
    bus::proxy(&c, "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager")?.call::<_, _, ()>(accion, &(false,)).map_err(|e| e.to_string())
}

/// Vuelve a la interfaz del banco de pruebas.
pub fn salir() -> Result<(), String> {
    let _ = linterna(false);
    Command::new("systemctl").args(["--user", "--no-block", "stop", "libilos-shell.service"]).status().map(|_| ()).map_err(|e| e.to_string())
}
