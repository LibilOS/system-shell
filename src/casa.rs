//! Lo que muestran el inicio, el panel y el bloqueo: widgets de las apps, lo que suena, alarmas y contactos.
use crate::{bus::{self, *}, emitir, hilo};
use libilos_kit::{contactos::Agenda, datos, leer_json, texto::numero_clave};
use serde_json::{json, Value};
use std::{collections::BTreeMap, fs, sync::Mutex, thread::sleep, time::Duration};

pub fn vigilar() {
    hilo("musica", medios);
    hilo("alarmas", alarmas);
    let (mut w0, mut c0) = (Value::Null, None);
    loop {
        // Cada app escribe un archivo con lo que quiere mostrar; la Shell lo dibuja. No se ejecuta nada suyo aquí.
        let mut w = BTreeMap::new();
        for a in fs::read_dir(datos().join("widgets")).into_iter().flatten().flatten().map(|a| a.path()) {
            if a.extension().is_some_and(|x| x == "json") && fs::metadata(&a).is_ok_and(|m| m.len() < 200_000) {
                let j = leer_json(&a);
                if j["v"].is_object() {
                    w.insert(a.file_stem().unwrap_or_default().to_string_lossy().into_owned(), j);
                }
            }
        }
        let w = json!(w);
        if w != w0 {
            emitir(json!({"t": "widgets", "v": w}));
            w0 = w;
        }
        let marca = || ["contactos.db", "contactos.db-wal"].map(|n| fs::metadata(datos().join(n)).and_then(|m| m.modified()).ok());
        let m = marca();
        if c0 != Some(m) {
            // Sin base todavía no se crea: eso le toca a Teléfono.
            if m[0].is_some() {
                if let Ok(l) = Agenda::abrir().and_then(|a| a.lista()) {
                    emitir(json!({"t": "contactos", "v": l.iter().map(|c| json!({"id": c["id"], "nombre": c["nombre"], "favorito": c["favorito"], "numeros": c["datos"].as_array().into_iter().flatten().filter(|d| d["clase"] == "tel").map(|d| { let n = d["valor"].as_str().unwrap_or_default(); json!([n, numero_clave(n)]) }).collect::<Vec<_>>()})).collect::<Vec<_>>()}));
                }
            }
            // Abrir la base también cambia sus archivos.
            c0 = Some(marca());
        }
        sleep(Duration::from_secs(2));
    }
}

const MPRIS: &str = "org.mpris.MediaPlayer2";
static SUENA: Mutex<String> = Mutex::new(String::new());
fn medios() {
    let mut antes = Value::Null;
    loop {
        let v = mirar().unwrap_or(Value::Null);
        if v != antes {
            emitir(json!({"t": "medios", "v": v}));
            antes = v;
        }
        sleep(Duration::from_millis(if antes.is_null() { 2500 } else { 1000 }));
    }
}
fn mirar() -> Option<Value> {
    let c = bus::sesion().ok()?;
    let n: Vec<String> = bus::proxy(&c, "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus").ok()?.call("ListNames", &()).ok()?;
    let mut l: Vec<_> = n.into_iter().filter(|x| x.starts_with(MPRIS)).filter_map(|x| {
        let p = bus::props(&c, &x, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player").ok()?;
        let e = texto(&p, "PlaybackStatus");
        (e != "Stopped").then_some((x, e == "Playing", p))
    }).collect();
    let fijo = SUENA.lock().unwrap_or_else(|e| e.into_inner()).clone();
    // Manda lo que suena; en pausa, lo último que sonó.
    l.sort_by_key(|x| (!x.1, x.0 != fijo));
    let (n, suena, p) = l.into_iter().next()?;
    let m: std::collections::HashMap<String, zbus::zvariant::OwnedValue> = p.get("Metadata").and_then(|v| v.try_clone().ok()).and_then(|v| v.try_into().ok()).unwrap_or_default();
    let t = |k: &str| m.get(k).and_then(|v| v.downcast_ref::<&str>().ok()).unwrap_or_default().to_string();
    let art = m.get("xesam:artist").and_then(|v| v.downcast_ref::<zbus::zvariant::Array>().ok()).map(|a| a.iter().filter_map(|x| x.downcast_ref::<&str>().ok()).collect::<Vec<_>>().join(", ")).unwrap_or_default();
    let raiz = bus::props(&c, &n, "/org/mpris/MediaPlayer2", MPRIS).ok();
    let car = t("mpris:artUrl");
    *SUENA.lock().unwrap_or_else(|e| e.into_inner()) = n.clone();
    Some(json!({"de": n, "suena": suena, "titulo": t("xesam:title"), "artista": art,
        // Solo carátulas guardadas: la Shell no baja nada de internet.
        "caratula": if car.starts_with("file://") { car } else { String::new() },
        "app": raiz.map(|r| texto(&r, "DesktopEntry")).unwrap_or_default(), "sigue": si(&p, "CanGoNext"), "vuelve": si(&p, "CanGoPrevious")}))
}
pub fn musica(o: &str) -> Result<(), String> {
    let n = SUENA.lock().unwrap_or_else(|e| e.into_inner()).clone();
    if n.is_empty() || !["PlayPause", "Next", "Previous"].contains(&o) {
        return Err("No hay nada sonando.".into());
    }
    bus::proxy(&bus::sesion()?, &n, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player")?.call::<_, _, ()>(o, &()).map_err(|e| e.to_string())
}

const ALARMAS: (&str, &str) = ("org.libilos.Alarmas", "/org/libilos/Alarmas");
fn publicar_alarma(v: &str) {
    emitir(json!({"t": "alarma", "v": serde_json::from_str::<Value>(v).unwrap_or(Value::Null)}));
}
fn alarmas() {
    hilo("alarma-proxima", || {
        let mut antes = -1i64;
        loop {
            let ahora = libilos_kit::ahora();
            let p = libilos_kit::alarmas::todas().iter().filter(|a| a["clase"] == "alarma").filter_map(|a| a["cuando"].as_i64()).filter(|x| *x > ahora).min().unwrap_or(0);
            if p != antes {
                emitir(json!({"t": "proxima", "v": p}));
                antes = p;
            }
            sleep(Duration::from_secs(5));
        }
    });
    loop {
        let r = || -> Result<(), String> {
            let c = bus::sesion()?;
            let p = bus::proxy(&c, ALARMAS.0, ALARMAS.1, ALARMAS.0)?;
            let s = p.receive_signal("Cambio").map_err(|e| e.to_string())?;
            // Por si ya sonaba cuando se abrió la Shell.
            if let Ok(v) = p.call::<_, _, String>("Sonando", &()) {
                if !v.is_empty() {
                    publicar_alarma(&v);
                }
            }
            for m in s {
                publicar_alarma(&m.body().deserialize::<String>().unwrap_or_default());
            }
            Ok(())
        };
        let _ = r();
        sleep(Duration::from_secs(5));
    }
}
pub fn alarma(o: &str) -> Result<(), String> {
    let m = if o == "posponer" { "Posponer" } else { "Apagar" };
    bus::proxy(&bus::sesion()?, ALARMAS.0, ALARMAS.1, ALARMAS.0)?.call::<_, _, ()>(m, &()).map_err(|_| "Las alarmas no responden.".into())
}
