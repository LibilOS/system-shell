//! Llamadas por ModemManager. El sonido lo prepara el servicio de llamadas del sistema.
use crate::bus::{self, *};
use crate::{ajustes, emitir, red::MM};
use serde_json::{json, Value as Json};
use std::collections::HashMap;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Mutex;
use std::thread;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};
use zbus::blocking::Connection;
use zbus::zvariant::{OwnedObjectPath, Value};

const VOZ: &str = "org.freedesktop.ModemManager1.Modem.Voice";
const LLAMADA: &str = "org.freedesktop.ModemManager1.Call";

#[derive(Clone)]
struct Una {
    ruta: String,
    numero: String,
    entrante: bool,
    estado: i32,
    activa: Option<Instant>,
}
static ACTUAL: Mutex<Option<Una>> = Mutex::new(None);
static ALTAVOZ: AtomicBool = AtomicBool::new(false);

fn actual() -> Option<Una> {
    ACTUAL.lock().unwrap_or_else(|e| e.into_inner()).clone()
}
pub fn en_curso() -> bool {
    actual().is_some()
}
/// Marcando, hablando o en espera: el teléfono puede ir a la oreja. Timbrando, no.
pub fn hablando() -> bool {
    actual().is_some_and(|u| matches!(u.estado, 1 | 2 | 4 | 5))
}
fn poner_actual(u: Option<Una>) {
    *ACTUAL.lock().unwrap_or_else(|e| e.into_inner()) = u;
}

fn modem(c: &Connection) -> Result<String, String> {
    bus::objetos(c, MM, "/org/freedesktop/ModemManager1")?.iter().find(|(_, i)| i.contains_key(VOZ)).map(|(p, _)| p.to_string()).ok_or("El módem no está listo para llamar.".into())
}

/// Lo que llega antes de abrir los datos cifrados espera en memoria: nunca se escribe en el sistema.
const ESPERA: &str = "/run/libilos-sesion/llamadas.json";
fn registro() -> std::path::PathBuf {
    if std::path::Path::new("/run/libilos-cifrado/cerrado").exists() {
        return ESPERA.into();
    }
    ajustes::carpeta("XDG_DATA_HOME", ".local/share").join("llamadas.json")
}
fn leer_lista(r: &std::path::Path) -> Vec<Json> {
    std::fs::read_to_string(r).ok().and_then(|t| serde_json::from_str(&t).ok()).unwrap_or_default()
}
fn leer_registro() -> Vec<Json> {
    leer_lista(&registro())
}
/// Con los datos ya abiertos, pasa a su sitio lo que esperaba. Lo más nuevo va primero.
fn recoger(espera: &std::path::Path, en: &std::path::Path) {
    let mut l = leer_lista(espera);
    if l.is_empty() || espera == en {
        return;
    }
    l.extend(leer_lista(en));
    l.truncate(100);
    if ajustes::escribir(en, &Json::Array(l).to_string()).is_ok() {
        let _ = std::fs::remove_file(espera);
    }
}
fn publicar_registro() {
    emitir(json!({"t": "registro", "v": leer_registro()}));
}
fn anotar(u: &Una) {
    let mut l = leer_registro();
    let hora = SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_millis() as u64).unwrap_or(0);
    let s = u.activa.map(|a| a.elapsed().as_secs());
    l.insert(0, json!({"numero": u.numero, "entrante": u.entrante, "perdida": u.entrante && s.is_none(), "segundos": s.unwrap_or(0), "hora": hora}));
    l.truncate(100);
    let _ = ajustes::escribir(&registro(), &Json::Array(l).to_string());
    publicar_registro();
}
pub fn borrar_registro() -> Result<(), String> {
    ajustes::escribir(&registro(), "[]")?;
    publicar_registro();
    Ok(())
}

pub fn vigilar() {
    recoger(std::path::Path::new(ESPERA), &registro());
    publicar_registro();
    loop {
        let r = mirar();
        // Con una llamada en curso se mira más seguido.
        thread::sleep(Duration::from_millis(if r { 400 } else { 700 }));
    }
}

fn mirar() -> bool {
    let Ok(c) = bus::sistema() else { return false };
    let Ok(m) = modem(&c) else { return false };
    let rutas: Vec<OwnedObjectPath> = match bus::proxy(&c, MM, &m, VOZ).and_then(|p| p.call("ListCalls", &()).map_err(|e| e.to_string())) {
        Ok(r) => r,
        Err(_) => return actual().is_some(),
    };
    let mut viva = None;
    for r in rutas {
        let Ok(p) = bus::props(&c, MM, &r, LLAMADA) else { continue };
        let e = i32_(&p, "State");
        // 0 sin empezar, 7 terminada.
        if e == 7 || e == 0 {
            continue;
        }
        let u = Una { ruta: r.to_string(), numero: texto(&p, "Number"), entrante: i32_(&p, "Direction") == 1, estado: e, activa: None };
        // Se atiende primero la que ya se seguía.
        if viva.is_none() || actual().is_some_and(|a| a.ruta == u.ruta) {
            viva = Some(u);
        }
    }
    match (actual(), viva) {
        (None, None) => return false,
        (Some(a), None) => {
            poner_actual(None);
            anotar(&a);
            emitir(json!({"t": "llamada", "v": Json::Null}));
        }
        (antes, Some(mut u)) => {
            let misma = antes.as_ref().is_some_and(|a| a.ruta == u.ruta);
            if let (false, Some(a)) = (misma, &antes) {
                anotar(a);
            }
            u.activa = antes.as_ref().filter(|_| misma).and_then(|a| a.activa);
            if u.estado == 4 && u.activa.is_none() {
                u.activa = Some(Instant::now());
            }
            if !misma {
                // El altavoz es de la llamada: la música espera en pausa.
                crate::hilo("silencio", || drop(libilos_kit::medios::callar_otros()));
            }
            if !misma || antes.is_some_and(|a| a.estado != u.estado || a.numero != u.numero) {
                let e = match u.estado {
                    1 => "marcando",
                    2 => "sonando",
                    3 | 6 => "entrante",
                    5 => "espera",
                    _ => "activa",
                };
                publicar_salida();
                emitir(json!({"t": "llamada", "v": {"numero": u.numero, "entrante": u.entrante, "estado": e, "segundos": u.activa.map_or(0, |a| a.elapsed().as_secs())}}));
            }
            poner_actual(Some(u));
        }
    }
    actual().is_some()
}

pub fn llamar(numero: &str) -> Result<(), String> {
    let n: String = numero.chars().filter(|x| x.is_ascii_digit() || "+*#".contains(*x)).collect();
    if n.is_empty() {
        return Err("Escribe un número.".into());
    }
    if actual().is_some() {
        return Err("Ya hay una llamada en curso.".into());
    }
    let c = bus::sistema()?;
    let m = modem(&c)?;
    let o: HashMap<&str, Value> = HashMap::from([("number", Value::from(n.as_str()))]);
    let r: OwnedObjectPath = bus::proxy(&c, MM, &m, VOZ)?.call("CreateCall", &(o,)).map_err(|e| e.to_string())?;
    let q = bus::proxy(&c, MM, &r, LLAMADA)?.call::<_, _, ()>("Start", &()).map_err(|e| e.to_string());
    if q.is_err() {
        let _ = bus::proxy(&c, MM, &m, VOZ)?.call::<_, _, ()>("DeleteCall", &(&r,));
        return Err("No se pudo llamar. Revisa la señal y el saldo.".into());
    }
    Ok(())
}

fn en_llamada(metodo: &str) -> Result<(), String> {
    let u = actual().ok_or("La llamada ya terminó.")?;
    let c = bus::sistema()?;
    bus::proxy(&c, MM, &u.ruta, LLAMADA)?.call::<_, _, ()>(metodo, &()).map_err(|e| e.to_string())
}
pub fn contestar() -> Result<(), String> {
    en_llamada("Accept")
}
pub fn colgar() -> Result<(), String> {
    en_llamada("Hangup")
}
pub fn tono(v: &str) -> Result<(), String> {
    let u = actual().ok_or("La llamada ya terminó.")?;
    bus::proxy(&bus::sistema()?, MM, &u.ruta, LLAMADA)?.call::<_, _, ()>("SendDtmf", &(v,)).map_err(|e| e.to_string())
}

/// El volumen y el silencio de la llamada los lleva el servicio libilos-voz.
fn servicio<R: serde::de::DeserializeOwned + zbus::zvariant::Type>(metodo: &str, a: &(impl serde::Serialize + zbus::zvariant::DynamicType)) -> Result<R, String> {
    let c = bus::sesion()?;
    let p = bus::proxy(&c, "org.libilos.Voz", "/org/libilos/Voz", "org.libilos.Voz")?;
    p.call(metodo, a).map_err(|_| "El sonido de llamadas no responde.".to_string())
}
/// Con una llamada entrante, calla el timbre. Dice si estaba sonando.
pub fn callar_timbre() -> bool {
    actual().is_some_and(|u| u.estado == 3) && servicio("CallarTimbre", &()).unwrap_or(false)
}
/// Sonido y vibración de una notificación. En llamada solo vibra: el altavoz es de la voz.
pub fn avisar(suena: bool) {
    let _ = servicio::<()>("Avisar", &(suena && !en_curso(),));
}
/// Pasa la voz al altavoz o al auricular. El servicio empieza cada llamada en el auricular.
pub fn altavoz(v: bool) -> Result<(), String> {
    let r = servicio("Altavoz", &(v,));
    publicar_salida();
    r
}
/// Sin servicio cuenta como altavoz: así la pantalla no se apaga por error.
fn publicar_salida() {
    let v = servicio("EsAltavoz", &()).unwrap_or(true);
    ALTAVOZ.store(v, Ordering::Relaxed);
    emitir(json!({"t": "altavoz", "v": v}));
}
/// La voz sale por el auricular: el teléfono va a la oreja.
pub fn en_oreja() -> bool {
    hablando() && !ALTAVOZ.load(Ordering::Relaxed)
}
pub fn microfono(silencio: bool) -> Result<(), String> {
    servicio("Silencio", &(silencio,))
}
pub fn volumen(v: u32) -> Result<(), String> {
    servicio("Volumen", &(v,))
}
pub fn leer_volumen() -> Option<i64> {
    servicio::<u32>("LeerVolumen", &()).ok().map(i64::from)
}

#[cfg(test)]
mod pruebas {
    use super::*;
    #[test]
    fn lo_que_espera_llega_una_vez() {
        let d = std::env::temp_dir().join(format!("llamadas-{}", std::process::id()));
        std::fs::create_dir_all(&d).unwrap();
        let (a, b) = (d.join("espera.json"), d.join("fijo.json"));
        std::fs::write(&a, r#"[{"numero":"2"}]"#).unwrap();
        std::fs::write(&b, r#"[{"numero":"1"}]"#).unwrap();
        recoger(&a, &a);
        recoger(&a, &b);
        recoger(&a, &b);
        assert_eq!(leer_lista(&b), vec![json!({"numero": "2"}), json!({"numero": "1"})]);
        assert!(!a.exists());
        std::fs::remove_dir_all(d).unwrap();
    }
}
