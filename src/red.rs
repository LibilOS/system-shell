//! Wi-Fi, datos móviles, Bluetooth y búsqueda de pantallas.
use crate::bus::{self, *};
use crate::emitir;
use serde_json::{json, Value as Json};
use std::collections::HashMap;
use std::io::{BufRead, BufReader, Write};
use std::os::unix::net::UnixStream;
use std::sync::atomic::{AtomicU32, Ordering};
use std::thread;
use std::time::Duration;
use zbus::blocking::Connection;
use zbus::zvariant::{ObjectPath, OwnedObjectPath, Value};

const NM: &str = "org.freedesktop.NetworkManager";
const RUTA: &str = "/org/freedesktop/NetworkManager";
pub const MM: &str = "org.freedesktop.ModemManager1";

fn dispositivo(c: &Connection, tipo: u32) -> Option<String> {
    let d: Vec<OwnedObjectPath> = bus::proxy(c, NM, RUTA, NM).ok()?.call("GetDevices", &()).ok()?;
    d.into_iter().map(|x| x.to_string()).find(|x| bus::props(c, NM, x, "org.freedesktop.NetworkManager.Device").map(|p| u32_(&p, "DeviceType") == tipo).unwrap_or(false))
}

fn ssid(p: &Props) -> String {
    let b: Vec<u8> = p.get("Ssid").and_then(|v| v.try_clone().ok()).and_then(|v| Vec::<u8>::try_from(v).ok()).unwrap_or_default();
    String::from_utf8_lossy(&b).into_owned()
}

/// Cada red puede llevar su proxy: se aplica al cambiar de una a otra.
fn proxy_de(red: &str) {
    static PUESTA: std::sync::Mutex<Option<String>> = std::sync::Mutex::new(None);
    let mut g = PUESTA.lock().unwrap_or_else(|e| e.into_inner());
    if g.as_deref() == Some(red) {
        return;
    }
    *g = Some(red.to_string());
    crate::hilo("proxy", || {
        if let Err(e) = libilos_kit::proxy::al_dia() {
            eprintln!("libilos: proxy: {e}");
        }
    });
}
pub fn estado() -> Json {
    let Ok(c) = bus::sistema() else { return json!({}) };
    let g = bus::props(&c, NM, RUTA, NM).unwrap_or_default();
    let (mut red, mut fuerza) = (String::new(), 0);
    if let Some(d) = dispositivo(&c, 2) {
        let w = bus::props(&c, NM, &d, "org.freedesktop.NetworkManager.Device.Wireless").unwrap_or_default();
        let ap = ruta(&w, "ActiveAccessPoint");
        if ap.len() > 1 {
            if let Ok(p) = bus::props(&c, NM, &ap, "org.freedesktop.NetworkManager.AccessPoint") {
                red = ssid(&p);
                fuerza = p.get("Strength").and_then(|v| v.downcast_ref::<u8>().ok()).unwrap_or(0);
            }
        }
    }
    proxy_de(&red);
    let (mut m, mut datos, mut fase) = (modem(&c), si(&g, "WwanEnabled"), String::new());
    if crate::clave::propio() {
        let d = servicio_datos(json!({"o": "estado"})).unwrap_or(Json::Null);
        (datos, fase) = (d["encendidos"] == true, d["fase"].as_str().unwrap_or("error").into());
        if m.is_object() {
            m["datos"] = json!(fase == "conectados");
        }
    }
    json!({
        "wifi": si(&g, "WirelessEnabled"), "ssid": red, "fuerza": fuerza,
        "internet": u32_(&g, "Connectivity") == 4 || fase == "conectados",
        "datos": datos, "fase": fase, "modem": m, "bt": bt(&c).map(|(_, e)| e), "bt_nombre": bt_conectado(&c),
        "compartir": activa_compartida(&c).is_some()
    })
}

fn modem(c: &Connection) -> Json {
    let Ok(o) = bus::objetos(c, MM, "/org/freedesktop/ModemManager1") else { return Json::Null };
    for i in o.values() {
        let Some(m) = i.get("org.freedesktop.ModemManager1.Modem") else { continue };
        let vacio = Props::new();
        let g = i.get("org.freedesktop.ModemManager1.Modem.Modem3gpp").unwrap_or(&vacio);
        let senal = m.get("SignalQuality").and_then(|v| v.downcast_ref::<zbus::zvariant::Structure>().ok()).and_then(|s| s.fields().first().and_then(|x| x.downcast_ref::<u32>().ok())).unwrap_or(0);
        let t = u32_(m, "AccessTechnologies");
        let tec = if t & (1 << 15) != 0 { "5G" } else if t & (1 << 14) != 0 { "4G" } else if t & 0x3FE0 != 0 { "3G" } else if t & 0x1E != 0 { "2G" } else { "" };
        let e = i32_(m, "State");
        return json!({"operador": nombre_operador(c, m, g), "senal": senal, "tec": tec, "estado": e, "registrado": e >= 8, "datos": e >= 11});
    }
    Json::Null
}

/// El nombre de la SIM manda; algunas redes solo anuncian su código.
fn nombre_operador(c: &Connection, m: &Props, g: &Props) -> String {
    let red = texto(g, "OperatorName");
    let con_letras = |x: &str| x.chars().any(char::is_alphabetic);
    if con_letras(&red) {
        return red;
    }
    let sim = ruta(m, "Sim");
    let de_sim = if sim.len() > 1 { bus::props(c, MM, &sim, "org.freedesktop.ModemManager1.Sim").map(|p| texto(&p, "OperatorName")).unwrap_or_default() } else { String::new() };
    if con_letras(&de_sim) {
        return de_sim;
    }
    match texto(g, "OperatorCode").as_str() {
        "334140" => "Altán".into(),
        "334050" | "334090" => "AT&T".into(),
        "334020" => "Telcel".into(),
        "334030" | "33403" => "Movistar".into(),
        _ => red,
    }
}

pub fn wifi(v: bool) -> Result<(), String> {
    bus::poner(&bus::sistema()?, NM, RUTA, NM, "WirelessEnabled", Value::from(v))
}
/// En Debian los datos los lleva `libilos-datos`: apagarlos en NetworkManager apaga el módem entero.
fn servicio_datos(v: Json) -> Result<Json, String> {
    let f = || -> std::io::Result<Json> {
        let mut s = UnixStream::connect("/run/libilos-datos/zocalo")?;
        s.set_read_timeout(Some(Duration::from_secs(2)))?;
        s.write_all(format!("{v}\n").as_bytes())?;
        let mut t = String::new();
        BufReader::new(s).read_line(&mut t)?;
        Ok(serde_json::from_str(&t)?)
    };
    f().map_err(|_| "No se pudieron cambiar los datos móviles.".to_string())
}
pub fn datos(v: bool) -> Result<(), String> {
    if crate::clave::propio() {
        let r = servicio_datos(json!({"o": "poner", "v": v}))?;
        return if r["ok"] == true { Ok(()) } else { Err("No se pudieron cambiar los datos móviles.".into()) };
    }
    bus::poner(&bus::sistema()?, NM, RUTA, NM, "WwanEnabled", Value::from(v))
}

fn bt(c: &Connection) -> Option<(String, bool)> {
    let o = bus::objetos(c, "org.bluez", "/").ok()?;
    o.iter().find_map(|(p, i)| i.get("org.bluez.Adapter1").map(|a| (p.to_string(), si(a, "Powered"))))
}
/// Nombre del aparato conectado, para mostrarlo en el panel.
fn bt_conectado(c: &Connection) -> String {
    bus::objetos(c, "org.bluez", "/").ok().and_then(|o| o.values().filter_map(|i| i.get("org.bluez.Device1")).find(|d| si(d, "Connected")).map(|d| texto(d, "Alias"))).unwrap_or_default()
}
/// Modo avión: el módem deja de transmitir, pero sigue presente.
pub fn antena(v: bool) -> Result<(), String> {
    let c = bus::sistema()?;
    let Ok(o) = bus::objetos(&c, MM, "/org/freedesktop/ModemManager1") else { return Ok(()) };
    for p in o.iter().filter(|(_, i)| i.contains_key("org.freedesktop.ModemManager1.Modem")).map(|(p, _)| p.to_string()) {
        let m = bus::proxy(&c, MM, &p, "org.freedesktop.ModemManager1.Modem")?;
        // 2 es bajo consumo y 3, encendido.
        if v {
            m.call::<_, _, ()>("SetPowerState", &(3u32,)).map_err(|e| e.to_string())?;
            m.call::<_, _, ()>("Enable", &(true,)).map_err(|e| e.to_string())?;
        } else {
            m.call::<_, _, ()>("Enable", &(false,)).map_err(|e| e.to_string())?;
            m.call::<_, _, ()>("SetPowerState", &(2u32,)).map_err(|e| e.to_string())?;
        }
    }
    Ok(())
}
/// La red que comparte este teléfono se guarda con este nombre; Ajustes le cambia nombre y clave.
const COMPARTIDA: &str = "libilos-compartir";
fn activa_compartida(c: &Connection) -> Option<String> {
    let l: Vec<OwnedObjectPath> = bus::props(c, NM, RUTA, NM).ok()?.get("ActiveConnections")?.try_clone().ok()?.try_into().ok()?;
    l.into_iter().map(|x| x.to_string()).find(|p| bus::props(c, NM, p, "org.freedesktop.NetworkManager.Connection.Active").is_ok_and(|x| texto(&x, "Id") == COMPARTIDA))
}
pub fn compartir(v: bool) -> Result<(), String> {
    let c = bus::sistema()?;
    let nm = bus::proxy(&c, NM, RUTA, NM)?;
    if !v {
        let Some(a) = activa_compartida(&c) else { return Ok(()) };
        return nm.call::<_, _, ()>("DeactivateConnection", &(ObjectPath::try_from(a).map_err(|e| e.to_string())?,)).map_err(|e| e.to_string());
    }
    let d = dispositivo(&c, 2).ok_or("No se encontró el Wi-Fi del equipo.")?;
    let rutas: Vec<OwnedObjectPath> = bus::proxy(&c, NM, "/org/freedesktop/NetworkManager/Settings", "org.freedesktop.NetworkManager.Settings")?.call("ListConnections", &()).map_err(|e| e.to_string())?;
    let mia = rutas.into_iter().find(|p| {
        let s: Result<HashMap<String, Props>, _> = bus::proxy(&c, NM, p, "org.freedesktop.NetworkManager.Settings.Connection").and_then(|x| x.call("GetSettings", &()).map_err(|e| e.to_string()));
        s.is_ok_and(|s| s.get("connection").is_some_and(|x| texto(x, "id") == COMPARTIDA))
    });
    let (dp, nada) = (ObjectPath::try_from(d.as_str()).map_err(|e| e.to_string())?, ObjectPath::try_from("/").map_err(|e| e.to_string())?);
    if let Some(m) = mia {
        return nm.call::<_, _, OwnedObjectPath>("ActivateConnection", &(m, dp, nada)).map(|_| ()).map_err(|e| e.to_string());
    }
    // Clave de doce letras y números sin los que se confunden.
    let mut b = [0u8; 12];
    std::fs::File::open("/dev/urandom").and_then(|mut f| std::io::Read::read_exact(&mut f, &mut b)).map_err(|e| e.to_string())?;
    let clave: String = b.iter().map(|x| b"abcdefghijkmnpqrstuvwxyz23456789"[(x % 32) as usize] as char).collect();
    let s: HashMap<&str, HashMap<&str, Value>> = HashMap::from([
        ("connection", HashMap::from([("type", Value::from("802-11-wireless")), ("id", Value::from(COMPARTIDA)), ("autoconnect", Value::from(false))])),
        ("802-11-wireless", HashMap::from([("ssid", Value::from(b"LibilOS".to_vec())), ("mode", Value::from("ap")), ("band", Value::from("bg"))])),
        ("802-11-wireless-security", HashMap::from([("key-mgmt", Value::from("wpa-psk")), ("psk", Value::from(clave)), ("proto", Value::from(vec!["rsn"])), ("pairwise", Value::from(vec!["ccmp"])), ("group", Value::from(vec!["ccmp"]))])),
        ("ipv4", HashMap::from([("method", Value::from("shared"))])),
        ("ipv6", HashMap::from([("method", Value::from("ignore"))])),
    ]);
    nm.call::<_, _, (OwnedObjectPath, OwnedObjectPath)>("AddAndActivateConnection", &(s, dp, nada)).map(|_| ()).map_err(|e| e.to_string())
}
pub fn bluetooth(v: bool) -> Result<(), String> {
    let c = bus::sistema()?;
    let (p, _) = bt(&c).ok_or("No se encontró Bluetooth en el equipo.")?;
    bus::poner(&c, "org.bluez", &p, "org.bluez.Adapter1", "Powered", Value::from(v))
}

/// Conexiones guardadas: nombre de red y ruta.
fn guardadas(c: &Connection) -> HashMap<String, String> {
    let mut r = HashMap::new();
    let rutas: Vec<OwnedObjectPath> = bus::proxy(c, NM, "/org/freedesktop/NetworkManager/Settings", "org.freedesktop.NetworkManager.Settings").and_then(|p| p.call("ListConnections", &()).map_err(|e| e.to_string())).unwrap_or_default();
    for p in rutas {
        let s: Result<HashMap<String, Props>, _> = bus::proxy(c, NM, &p, "org.freedesktop.NetworkManager.Settings.Connection").and_then(|x| x.call("GetSettings", &()).map_err(|e| e.to_string()));
        if let Some(b) = s.ok().and_then(|s| s.get("802-11-wireless").and_then(|w| w.get("ssid")).and_then(|v| v.try_clone().ok())).and_then(|v| Vec::<u8>::try_from(v).ok()) {
            r.insert(String::from_utf8_lossy(&b).into_owned(), p.to_string());
        }
    }
    r
}

fn publicar_redes(c: &Connection, d: &str, buscando: bool) {
    let aps: Vec<OwnedObjectPath> = bus::proxy(c, NM, d, "org.freedesktop.NetworkManager.Device.Wireless").and_then(|p| p.call("GetAllAccessPoints", &()).map_err(|e| e.to_string())).unwrap_or_default();
    let (g, actual) = (guardadas(c), estado()["ssid"].as_str().unwrap_or_default().to_string());
    let mut m: HashMap<String, (u8, &str)> = HashMap::new();
    for a in aps {
        let Ok(p) = bus::props(c, NM, &a, "org.freedesktop.NetworkManager.AccessPoint") else { continue };
        let n = ssid(&p);
        let f = p.get("Strength").and_then(|v| v.downcast_ref::<u8>().ok()).unwrap_or(0);
        let k = u32_(&p, "WpaFlags") | u32_(&p, "RsnFlags");
        let s = if k & 0x200 != 0 { "empresa" } else if k & 0x100 != 0 { "psk" } else if k & 0x400 != 0 { "sae" } else if u32_(&p, "Flags") & 1 != 0 { "wep" } else { "" };
        if !n.is_empty() && m.get(&n).map_or(true, |x| x.0 < f) {
            m.insert(n, (f, s));
        }
    }
    let mut l: Vec<_> = m.into_iter().map(|(n, (f, s))| json!({"ssid": n, "fuerza": f, "seguridad": s, "guardada": g.contains_key(&n), "activa": n == actual})).collect();
    l.sort_by_key(|x| (!x["activa"].as_bool().unwrap_or(false), !x["guardada"].as_bool().unwrap_or(false), -x["fuerza"].as_i64().unwrap_or(0)));
    emitir(json!({"t": "redes", "v": l, "buscando": buscando}));
}

pub fn buscar() -> Result<(), String> {
    let c = bus::sistema()?;
    let d = dispositivo(&c, 2).ok_or("No se encontró el Wi-Fi del equipo.")?;
    publicar_redes(&c, &d, true);
    let o: HashMap<&str, Value> = HashMap::new();
    // Falla si acaba de buscar; en ese caso valen los resultados que ya tiene.
    let _ = bus::proxy(&c, NM, &d, "org.freedesktop.NetworkManager.Device.Wireless")?.call::<_, _, ()>("RequestScan", &(o,));
    thread::sleep(Duration::from_secs(4));
    publicar_redes(&c, &d, false);
    Ok(())
}

/// Mientras el panel enseña las redes: la lista sale enseguida y se renueva cada pocos segundos.
pub fn ver(v: bool) -> Result<(), String> {
    static TURNO: AtomicU32 = AtomicU32::new(0);
    let yo = TURNO.fetch_add(1, Ordering::SeqCst) + 1;
    let sigue = || TURNO.load(Ordering::SeqCst) == yo;
    // Cinco minutos como mucho, por si el panel se queda abierto.
    let fin = std::time::Instant::now() + Duration::from_secs(300);
    let mut fallos = 0;
    while v && sigue() && std::time::Instant::now() < fin {
        let c = bus::sistema()?;
        let on = bus::props(&c, NM, RUTA, NM).is_ok_and(|g| si(&g, "WirelessEnabled"));
        // Buscar a media conexión la retrasa.
        let libre = on && !OCUPADA.load(Ordering::SeqCst);
        let mut bien = false;
        if libre {
            // Recién encendido, el Wi-Fi tarda unos segundos en aparecer.
            match buscar() {
                Ok(()) => (bien, fallos) = (true, 0),
                Err(_) if fallos < 8 => fallos += 1,
                Err(e) => {
                    emitir(json!({"t": "redes", "v": [], "buscando": false}));
                    return Err(e);
                }
            }
        }
        for _ in 0..if bien { 16 } else { 2 } {
            thread::sleep(Duration::from_millis(500));
            if !sigue() {
                return Ok(());
            }
        }
    }
    Ok(())
}

static OCUPADA: std::sync::atomic::AtomicBool = std::sync::atomic::AtomicBool::new(false);
pub fn conectar(nombre: &str, clave: &str, seguridad: &str) -> Result<(), String> {
    let avisa = |e: &str, m: &str| emitir(json!({"t": "conexion", "ssid": nombre, "estado": e, "motivo": m}));
    if seguridad == "empresa" || seguridad == "wep" {
        avisa("error", "Este tipo de red todavía no se puede usar.");
        return Ok(());
    }
    avisa("conectando", "");
    OCUPADA.store(true, Ordering::SeqCst);
    let r = intentar(nombre, clave, seguridad);
    OCUPADA.store(false, Ordering::SeqCst);
    match &r {
        Ok(()) => avisa("lista", ""),
        Err(e) => avisa("error", &bus::explicar(e)),
    }
    crate::sistema::publicar();
    if let Ok(c) = bus::sistema() {
        if let Some(d) = dispositivo(&c, 2) {
            publicar_redes(&c, &d, false);
        }
    }
    Ok(())
}

pub fn intentar(nombre: &str, clave: &str, seguridad: &str) -> Result<(), String> {
    let c = bus::sistema()?;
    let d = dispositivo(&c, 2).ok_or("No se encontró el Wi-Fi del equipo.")?;
    let nm = bus::proxy(&c, NM, RUTA, NM)?;
    let (dp, nada) = (ObjectPath::try_from(d.as_str()).map_err(|e| e.to_string())?, ObjectPath::try_from("/").map_err(|e| e.to_string())?);
    let previa = guardadas(&c).remove(nombre);
    let (activa, nueva): (String, Option<String>) = if let (Some(p), true) = (&previa, clave.is_empty()) {
        let p = ObjectPath::try_from(p.as_str()).map_err(|e| e.to_string())?;
        let a: OwnedObjectPath = nm.call("ActivateConnection", &(p, dp, nada)).map_err(|e| e.to_string())?;
        (a.to_string(), None)
    } else {
        let mut s: HashMap<&str, HashMap<&str, Value>> = HashMap::new();
        s.insert("connection", HashMap::from([("type", Value::from("802-11-wireless")), ("id", Value::from(nombre))]));
        s.insert("802-11-wireless", HashMap::from([("ssid", Value::from(nombre.as_bytes().to_vec()))]));
        if !seguridad.is_empty() {
            if clave.chars().count() < 8 {
                return Err("La contraseña tiene al menos 8 caracteres.".into());
            }
            let k = if seguridad == "sae" { "sae" } else { "wpa-psk" };
            s.insert("802-11-wireless-security", HashMap::from([("key-mgmt", Value::from(k)), ("psk", Value::from(clave))]));
        }
        let (n, a): (OwnedObjectPath, OwnedObjectPath) = nm.call("AddAndActivateConnection", &(s, dp, nada)).map_err(|e| e.to_string())?;
        (a.to_string(), Some(n.to_string()))
    };
    let mut bien = false;
    for _ in 0..90 {
        thread::sleep(Duration::from_millis(500));
        match bus::props(&c, NM, &activa, "org.freedesktop.NetworkManager.Connection.Active").map(|p| u32_(&p, "State")) {
            Ok(2) => {
                bien = true;
                break;
            }
            Ok(0) | Ok(1) => continue,
            _ => break,
        }
    }
    let borrar = |p: &str| bus::proxy(&c, NM, p, "org.freedesktop.NetworkManager.Settings.Connection").and_then(|x| x.call::<_, _, ()>("Delete", &()).map_err(|e| e.to_string()));
    if bien {
        // La red guardada con la contraseña anterior ya no sirve.
        if let (Some(v), Some(_)) = (&previa, &nueva) {
            let _ = borrar(v);
        }
        Ok(())
    } else {
        // Solo se quita lo que se acaba de crear.
        if let Some(n) = &nueva {
            let _ = borrar(n);
        }
        Err("No se pudo conectar. Revisa la contraseña y la señal.".into())
    }
}

pub fn olvidar(nombre: &str) -> Result<(), String> {
    let c = bus::sistema()?;
    let p = guardadas(&c).remove(nombre).ok_or("Esa red no está guardada.")?;
    bus::proxy(&c, NM, &p, "org.freedesktop.NetworkManager.Settings.Connection")?.call::<_, _, ()>("Delete", &()).map_err(|e| e.to_string())?;
    thread::sleep(Duration::from_millis(500));
    crate::sistema::publicar();
    if let Some(d) = dispositivo(&c, 2) {
        publicar_redes(&c, &d, false);
    }
    Ok(())
}

/// Busca pantallas Wi-Fi Direct cercanas. Cada búsqueda anula la anterior.
pub fn pantallas(activa: bool) -> Result<(), String> {
    static TURNO: AtomicU32 = AtomicU32::new(0);
    let yo = TURNO.fetch_add(1, Ordering::SeqCst) + 1;
    let c = bus::sistema()?;
    let d = dispositivo(&c, 30).ok_or("Este equipo no ofrece Wi-Fi Direct ahora.")?;
    let i = "org.freedesktop.NetworkManager.Device.WifiP2P";
    let p = bus::proxy(&c, NM, &d, i)?;
    if !activa {
        let _ = p.call::<_, _, ()>("StopFind", &());
        return Ok(());
    }
    let o: HashMap<&str, Value> = HashMap::from([("timeout", Value::from(30i32))]);
    p.call::<_, _, ()>("StartFind", &(o,)).map_err(|e| e.to_string())?;
    for n in 0..30 {
        thread::sleep(Duration::from_secs(1));
        if TURNO.load(Ordering::SeqCst) != yo {
            return Ok(());
        }
        let rutas = bus::props(&c, NM, &d, i).ok().and_then(|x| x.get("Peers").and_then(|v| v.try_clone().ok())).and_then(|v| Vec::<OwnedObjectPath>::try_from(v).ok()).unwrap_or_default();
        let l: Vec<_> = rutas.iter().filter_map(|r| bus::props(&c, NM, r, "org.freedesktop.NetworkManager.WifiP2PPeer").ok()).map(|x| {
            // Solo las pantallas anuncian datos de Wi-Fi Display.
            let wfd = x.get("WfdIEs").and_then(|v| v.try_clone().ok()).and_then(|v| Vec::<u8>::try_from(v).ok()).is_some_and(|b| !b.is_empty());
            json!({"nombre": texto(&x, "Name"), "modelo": texto(&x, "Model"), "pantalla": wfd})
        }).collect();
        emitir(json!({"t": "pantallas", "v": l, "buscando": n < 29}));
    }
    Ok(())
}
