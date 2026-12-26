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
pub fn guardar(v: &Value) -> Result<(), String> {
    if !v.is_object() {
        return Err("ajustes no válidos".into());
    }
    escribir(&archivo(), &v.to_string())
}
