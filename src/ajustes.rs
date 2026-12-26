//! Ajustes de la Shell, guardados en la carpeta del usuario.
use serde_json::{json, Value};
use std::{env, fs, path::PathBuf};

pub fn carpeta(var: &str, resto: &str) -> PathBuf {
    let base = env::var_os(var).filter(|x| !x.is_empty()).map(PathBuf::from);
    base.unwrap_or_else(|| PathBuf::from(env::var_os("HOME").unwrap_or_default()).join(resto)).join("libilos")
}
fn archivo() -> PathBuf {
    carpeta("XDG_CONFIG_HOME", ".config").join("shell.json")
}
pub fn leer() -> Value {
    // Un archivo dañado o ausente vuelve a Mosaico.
    fs::read_to_string(archivo()).ok().and_then(|t| serde_json::from_str(&t).ok()).filter(Value::is_object).unwrap_or_else(|| json!({}))
}
/// Escribe en un archivo aparte y lo cambia de una vez, para no dejar datos a medias.
pub fn escribir(ruta: &std::path::Path, texto: &str) -> Result<(), String> {
    use std::io::Write;
    use std::os::unix::fs::OpenOptionsExt;
    let f = || -> std::io::Result<()> {
        if let Some(d) = ruta.parent() {
            fs::create_dir_all(d)?;
        }
        let tmp = ruta.with_extension("tmp");
        let mut a = fs::OpenOptions::new().write(true).create(true).truncate(true).mode(0o600).open(&tmp)?;
        a.write_all(texto.as_bytes())?;
        a.sync_all()?;
        fs::rename(tmp, ruta)
    };
    f().map_err(|e| e.to_string())
}
/// Cambia una sola preferencia. Ajustes escribe en el mismo archivo: guardar todo borraría lo suyo.
pub fn poner(cambios: &Value) -> Result<(), String> {
    static TURNO: std::sync::Mutex<()> = std::sync::Mutex::new(());
    let _t = TURNO.lock().unwrap_or_else(|e| e.into_inner());
    let mut v = leer();
    for (k, x) in cambios.as_object().ok_or("ajustes no válidos")? {
        v[k] = x.clone();
    }
    escribir(&archivo(), &v.to_string())
}
fn inicio() -> PathBuf {
    carpeta("XDG_CONFIG_HOME", ".config").join("inicio.json")
}
pub fn guardar_inicio(v: &Value) -> Result<(), String> {
    if !v["paginas"].is_array() || !v["muelle"].is_array() {
        return Err("inicio no válido".into());
    }
    escribir(&inicio(), &v.to_string())
}
/// Publica las preferencias al empezar y cada vez que otra app las cambia.
pub fn vigilar() {
    let v = fs::read_to_string(inicio()).ok().and_then(|t| serde_json::from_str::<Value>(&t).ok()).unwrap_or(Value::Null);
    crate::emitir(json!({"t": "inicio", "v": v}));
    let mut antes = None;
    loop {
        let m = fs::metadata(archivo()).and_then(|m| m.modified()).ok();
        if antes != Some(m) {
            antes = Some(m);
            crate::emitir(json!({"t": "ajustes", "v": leer()}));
            crate::pantalla::fijar_reposo();
            crate::gustos::aplicar();
            crate::lugar::revisar();
        }
        std::thread::sleep(std::time::Duration::from_millis(700));
    }
}
