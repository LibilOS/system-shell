//! Etiquetas NFC. Solo se buscan con el NFC activado, la pantalla encendida y sin bloqueo.
//! Lo que trae una etiqueta lo escribe cualquiera: se muestra completo y nunca se hace nada sin que la persona lo toque.
use crate::{ajustes, apps, aviso, avisos, bus, clave, pantalla, red};
use serde_json::{json, Value};
use std::sync::Mutex;
use std::{io::Write, process::{Command, Stdio}, thread::sleep, time::Duration};

const N: &str = "org.libilos.Nfc";
const RUTA: &str = "/org/libilos/Nfc";
/// Aviso a la vista y lo que traía su etiqueta. La clave de una red no sale de aquí.
static ULTIMA: Mutex<(u32, Value)> = Mutex::new((0, Value::Null));

pub fn hay() -> bool {
    std::fs::read_dir(std::env::var("LIBILOS_NFC").unwrap_or("/sys/class/nfc".into())).is_ok_and(|mut d| d.next().is_some())
}
pub fn poner(v: bool) -> Result<(), String> {
    ajustes::poner(&json!({"nfc": v}))
}
pub fn vigilar() {
    if !hay() {
        return;
    }
    crate::hilo("etiquetas", || loop {
        if let Err(e) = recibir() {
            eprintln!("libilos: sin etiquetas NFC: {e}");
        }
        sleep(Duration::from_secs(5));
    });
    let (mut pedido, mut turno) = (false, 0u32);
    loop {
        sleep(Duration::from_millis(700));
        let v = pantalla::encendida() && !clave::cerrado() && ajustes::leer()["nfc"] == true;
        // Se repite de vez en cuando por si el servicio se reinició.
        turno = turno.wrapping_add(1);
        if v != pedido || (v && turno % 20 == 0) {
            let r = bus::sistema().and_then(|c| bus::proxy(&c, N, RUTA, N)).and_then(|p| p.call::<_, _, ()>("Buscar", &(v,)).map_err(|e| e.to_string()));
            pedido = v && r.is_ok();
        }
    }
}
fn recibir() -> Result<(), String> {
    // La misma conexión que pide buscar: el servicio solo responde a ella.
    let c = bus::sistema()?;
    for m in bus::proxy(&c, N, RUTA, N)?.receive_signal("Etiqueta").map_err(|e| e.to_string())? {
        let Some(v) = m.body().deserialize::<String>().ok().and_then(|t| serde_json::from_str(&t).ok()) else { continue };
        if !clave::cerrado() && ajustes::leer()["nfc"] == true {
            mostrar(v);
        }
    }
    Err("el bus se cerró".into())
}
/// Sitio al que lleva de verdad un enlace: lo que va antes de «@» no cuenta y suele usarse para engañar.
fn sitio(u: &str) -> &str {
    let r = u.split_once("://").map_or("", |x| x.1);
    let r = r.split(['/', '?', '#', '\\']).next().unwrap_or_default();
    r.rsplit('@').next().unwrap_or_default().trim_start_matches("www.")
}
fn enlace(u: &str) -> (String, bool) {
    let p = u.split(':').next().unwrap_or_default().to_ascii_lowercase();
    match p.as_str() {
        "http" | "https" => (format!("Enlace a {}", sitio(u)), true),
        "tel" => ("Número de teléfono".into(), true),
        "sms" => ("Mensaje para enviar".into(), true),
        "geo" => ("Lugar en el mapa".into(), true),
        // Lo demás (archivos del teléfono, por ejemplo) no se abre desde una etiqueta.
        _ => ("Dirección en la etiqueta".into(), false),
    }
}
fn nombre(vcard: &str) -> &str {
    vcard.lines().find_map(|l| l.split_once(':').filter(|(k, _)| k.split(';').next().is_some_and(|k| k.eq_ignore_ascii_case("FN")))).map_or("Contacto", |x| x.1.trim())
}
fn mostrar(v: Value) {
    let s = |k: &str| v[k].as_str().unwrap_or_default();
    let (titulo, texto, botones): (String, String, &[(&str, &str)]) = match s("t") {
        "enlace" => match enlace(s("v")) {
            (t, true) => (t, s("v").into(), &[("abrir", "Abrir"), ("copiar", "Copiar")]),
            (t, false) => (t, s("v").into(), &[("copiar", "Copiar")]),
        },
        "texto" => ("Texto en la etiqueta".into(), s("v").into(), &[("copiar", "Copiar")]),
        "wifi" if s("clave").is_empty() => (format!("Red Wi-Fi {}", s("red")), "La red no tiene contraseña: otras personas podrían ver lo que envíes.".into(), &[("abrir", "Conectar")]),
        "wifi" => (format!("Red Wi-Fi {}", s("red")), "La contraseña viene en la etiqueta.".into(), &[("abrir", "Conectar")]),
        "contacto" => (nombre(s("v")).into(), "Contacto en la etiqueta.".into(), &[("abrir", "Ver contacto")]),
        "vacia" => ("Etiqueta vacía".into(), "No tiene nada guardado.".into(), &[]),
        "fallo" => ("No se pudo leer".into(), "Acércala otra vez y mantenla quieta.".into(), &[]),
        _ => ("Tarjeta detectada".into(), "No trae nada que LibilOS pueda abrir.".into(), &[]),
    };
    let mut u = ULTIMA.lock().unwrap_or_else(|e| e.into_inner());
    // Una sola a la vista: la nueva sustituye a la anterior.
    let id = avisos::propio(u.0, "NFC", &titulo, &texto, botones);
    *u = (id, v);
}
/// La persona tocó un botón del aviso. Tocar el aviso sin elegir botón solo lo cierra.
pub fn usar(id: u32, accion: &str) {
    let v = {
        let mut u = ULTIMA.lock().unwrap_or_else(|e| e.into_inner());
        if u.0 != id {
            return;
        }
        std::mem::take(&mut *u).1
    };
    let s = |k: &str| v[k].as_str().unwrap_or_default().to_string();
    let r = match (accion, s("t").as_str()) {
        ("copiar", _) => copiar(&s("v")).map(|_| aviso("Copiado.")),
        ("abrir", "enlace") if enlace(&s("v")).1 => apps::abrir_direccion(&s("v")),
        ("abrir", "wifi") => {
            aviso(&format!("Conectando a {}…", s("red")));
            red::intentar(&s("red"), &s("clave"), &s("seguridad")).map(|_| {
                aviso(&format!("Conectado a {}", s("red")));
                crate::sistema::publicar();
            })
        }
        ("abrir", "contacto") => contacto(&s("v")),
        _ => Ok(()),
    };
    if let Err(e) = r {
        aviso(&bus::explicar(&e));
    }
}
fn copiar(t: &str) -> Result<(), String> {
    let mut h = Command::new("wl-copy").stdin(Stdio::piped()).stdout(Stdio::null()).stderr(Stdio::null()).spawn().map_err(|e| e.to_string())?;
    h.stdin.take().ok_or("sin entrada")?.write_all(t.as_bytes()).map_err(|e| e.to_string())?;
    h.wait().map_err(|e| e.to_string())?;
    Ok(())
}
fn contacto(t: &str) -> Result<(), String> {
    let f = std::path::PathBuf::from(std::env::var_os("XDG_RUNTIME_DIR").ok_or("sin carpeta temporal")?).join("libilos-contacto.vcf");
    ajustes::escribir(&f, t)?;
    apps::abrir_direccion(&format!("file://{}", f.display()))
}

#[cfg(test)]
mod pruebas {
    use super::*;
    #[test]
    fn el_sitio_no_engana() {
        assert_eq!(sitio("https://www.libilos.org/a?b"), "libilos.org");
        assert_eq!(sitio("https://banco.mx@malo.com/entrar"), "malo.com");
        assert_eq!(sitio("https://malo.com\\@banco.mx"), "malo.com");
        assert_eq!(sitio("https://malo.com?x=@banco.mx"), "malo.com");
        assert!(!enlace("file:///etc/passwd").1 && !enlace("javascript:x").1 && enlace("TEL:123").1);
    }
    #[test]
    fn nombre_del_contacto() {
        assert_eq!(nombre("BEGIN:VCARD\r\nN:X\r\nFN;CHARSET=UTF-8:Ana Ruiz\r\n"), "Ana Ruiz");
        assert_eq!(nombre("BEGIN:VCARD"), "Contacto");
    }
}
