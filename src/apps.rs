//! Apps instaladas: lee los archivos .desktop y las abre en su propio grupo de recursos.
use serde_json::{json, Value};
use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::{env, fs};

fn carpetas() -> Vec<PathBuf> {
    let casa = PathBuf::from(env::var_os("HOME").unwrap_or_default());
    let mut v = vec![casa.join(".local/share")];
    let datos = env::var("XDG_DATA_DIRS").unwrap_or_default();
    let datos = if datos.is_empty() { "/usr/local/share:/usr/share".into() } else { datos };
    v.extend(datos.split(':').filter(|x| !x.is_empty()).map(PathBuf::from));
    v
}

fn leer(p: &Path) -> Option<BTreeMap<String, String>> {
    let t = fs::read_to_string(p).ok()?;
    let mut m = BTreeMap::new();
    let mut dentro = false;
    for l in t.lines().map(str::trim) {
        if l.starts_with('[') {
            dentro = l == "[Desktop Entry]";
        } else if dentro && !l.starts_with('#') {
            if let Some((k, v)) = l.split_once('=') {
                m.insert(k.trim().to_string(), v.trim().to_string());
            }
        }
    }
    Some(m)
}

fn icono(nombre: &str, bases: &[PathBuf]) -> String {
    if nombre.starts_with('/') {
        return nombre.into();
    }
    for b in bases {
        for r in ["icons/hicolor/scalable/apps", "icons/hicolor/512x512/apps", "icons/hicolor/256x256/apps", "icons/hicolor/128x128/apps", "icons/hicolor/64x64/apps", "icons/hicolor/48x48/apps", "icons/Adwaita/scalable/apps", "pixmaps"] {
            for e in ["svg", "png"] {
                let p = b.join(r).join(format!("{nombre}.{e}"));
                if p.exists() {
                    return p.to_string_lossy().into();
                }
            }
        }
    }
    String::new()
}

pub fn lista() -> Value {
    let bases = carpetas();
    let mut vistas: BTreeMap<String, Value> = BTreeMap::new();
    for b in &bases {
        let Ok(d) = fs::read_dir(b.join("applications")) else { continue };
        for a in d.flatten() {
            let id = a.file_name().to_string_lossy().into_owned();
            if !id.ends_with(".desktop") || vistas.contains_key(&id) {
                continue;
            }
            let Some(m) = leer(&a.path()) else { continue };
            let g = |k: &str| m.get(k).cloned().unwrap_or_default();
            let solo = g("OnlyShowIn");
            let nunca = g("NotShowIn");
            let visible = g("Type") == "Application"
                && g("NoDisplay") != "true"
                && g("Hidden") != "true"
                && (solo.is_empty() || solo.split(';').any(|x| x == "Phosh" || x == "GNOME"))
                && !nunca.split(';').any(|x| x == "Phosh" || x == "GNOME");
            let nombre = ["Name[es_MX]", "Name[es]", "Name"].iter().map(|k| g(k)).find(|x| !x.is_empty()).unwrap_or_default();
            // Se guarda también lo oculto: así una copia del usuario puede ocultar la del sistema.
            let v = if visible && !nombre.is_empty() {
                json!({"id": id, "nombre": nombre, "icono": icono(&g("Icon"), &bases), "ruta": a.path().to_string_lossy()})
            } else {
                Value::Null
            };
            vistas.insert(id, v);
        }
    }
    Value::Array(vistas.into_values().filter(|v| !v.is_null()).collect())
}

pub fn abrir(id: &str) -> Result<(), String> {
    if id.contains('/') || !id.ends_with(".desktop") {
        return Err("Esta app no se puede abrir.".into());
    }
    let ruta = carpetas().into_iter().map(|b| b.join("applications").join(id)).find(|p| p.exists());
    let ruta = ruta.ok_or("Esta app ya no está instalada.")?;
    // Un grupo aparte: si la app falla o se cierra la Shell, no se afectan.
    let mut c = Command::new("systemd-run");
    c.args(["--user", "--scope", "--quiet", "--collect", "--slice=app.slice", "gio", "launch"]).arg(&ruta);
    for (k, _) in env::vars_os() {
        let k = k.to_string_lossy().into_owned();
        if (k.starts_with("QT_") && k != "QT_WAYLAND_DISABLE_WINDOWDECORATION") || k.starts_with("QML") || k.starts_with("LIBILOS_") {
            c.env_remove(k);
        }
    }
    let mut h = c.stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).spawn().map_err(|e| e.to_string())?;
    crate::hilo("espera", move || {
        let _ = h.wait();
    });
    Ok(())
}
