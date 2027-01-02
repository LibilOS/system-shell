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

fn leer(p: &Path, grupo: &str) -> Option<BTreeMap<String, String>> {
    let t = fs::read_to_string(p).ok()?;
    let mut m = BTreeMap::new();
    let mut dentro = false;
    for l in t.lines().map(str::trim) {
        if l.starts_with('[') {
            dentro = l == grupo;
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

const PRINCIPAL: &str = "[Desktop Entry]";
fn traducido(m: &BTreeMap<String, String>, k: &str) -> String {
    [format!("{k}[es_MX]"), format!("{k}[es]"), k.to_string()].iter().filter_map(|k| m.get(k)).find(|x| !x.is_empty()).cloned().unwrap_or_default()
}
/// Atajos que la app ofrece: «Nota nueva», «Ventana privada»…
fn acciones(p: &Path, m: &BTreeMap<String, String>) -> Vec<Value> {
    m.get("Actions").map(String::as_str).unwrap_or_default().split(';').filter(|x| !x.is_empty()).take(5).filter_map(|k| {
        let n = traducido(&leer(p, &format!("[Desktop Action {k}]"))?, "Name");
        (!n.is_empty()).then(|| json!({"k": k, "n": n}))
    }).collect()
}
/// Vuelve a publicar la lista cuando se instala o se quita una app.
pub fn vigilar() {
    let marca = || carpetas().iter().map(|b| fs::metadata(b.join("applications")).and_then(|m| m.modified()).ok()).collect::<Vec<_>>();
    let mut antes = marca();
    crate::emitir(json!({"t": "apps", "v": lista()}));
    loop {
        std::thread::sleep(std::time::Duration::from_secs(3));
        let m = marca();
        if m != antes {
            // La instalación puede seguir escribiendo.
            std::thread::sleep(std::time::Duration::from_millis(800));
            antes = marca();
            crate::emitir(json!({"t": "apps", "v": lista()}));
        }
    }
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
            let Some(m) = leer(&a.path(), PRINCIPAL) else { continue };
            let g = |k: &str| m.get(k).cloned().unwrap_or_default();
            let solo = g("OnlyShowIn");
            let nunca = g("NotShowIn");
            let visible = g("Type") == "Application"
                && g("NoDisplay") != "true"
                && g("Hidden") != "true"
                && (solo.is_empty() || solo.split(';').any(|x| x == "Phosh" || x == "GNOME"))
                && !nunca.split(';').any(|x| x == "Phosh" || x == "GNOME");
            let nombre = traducido(&m, "Name");
            // Se guarda también lo oculto: así una copia del usuario puede ocultar la del sistema.
            let v = if visible && !nombre.is_empty() {
                json!({"id": id, "nombre": nombre, "icono": icono(&g("Icon"), &bases), "ruta": a.path().to_string_lossy(), "clase": g("StartupWMClass"), "trazo": g("X-LibilOS-Trazo"), "color": g("X-LibilOS-Color"), "acciones": acciones(&a.path(), &m)})
            } else {
                Value::Null
            };
            vistas.insert(id, v);
        }
    }
    Value::Array(vistas.into_values().filter(|v| !v.is_null()).collect())
}

/// Separa una línea `Exec` en argumentos, sin pasar por un intérprete de órdenes.
fn partir(t: &str) -> Vec<String> {
    let (mut v, mut x, mut hay, mut com) = (vec![], String::new(), false, false);
    let mut i = t.chars();
    while let Some(c) = i.next() {
        match c {
            '"' => {
                com = !com;
                hay = true;
            }
            '\\' if com => x.extend(i.next()),
            ' ' if !com => {
                if hay || !x.is_empty() {
                    v.push(std::mem::take(&mut x));
                }
                hay = false;
            }
            _ => x.push(c),
        }
    }
    if hay || !x.is_empty() {
        v.push(x);
    }
    // Los campos como %U se quitan: aquí no se abre ningún archivo.
    v.into_iter().filter(|a| !(a.len() == 2 && a.starts_with('%'))).map(|a| a.replace("%%", "%")).collect()
}
/// Un grupo aparte: si la app falla o se cierra la Shell, no se afectan.
fn lanzar(a: &[&std::ffi::OsStr]) -> Result<(), String> {
    let mut c = Command::new("systemd-run");
    c.args(["--user", "--scope", "--quiet", "--collect", "--slice=app.slice"]).args(a);
    if env::var_os("LIBILOS_PRUEBA").is_some() {
        c = Command::new(a[0]);
        c.args(&a[1..]);
    }
    for (k, _) in env::vars_os() {
        let k = k.to_string_lossy().into_owned();
        if (k.starts_with("QT_") && k != "QT_WAYLAND_DISABLE_WINDOWDECORATION") || k.starts_with("QML") || k.starts_with("LIBILOS_") {
            c.env_remove(k);
        }
    }
    c.envs(libilos_kit::proxy::entorno());
    let mut h = c.stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).spawn().map_err(|e| e.to_string())?;
    crate::hilo("espera", move || {
        let _ = h.wait();
    });
    Ok(())
}
pub fn abrir(id: &str, accion: &str) -> Result<(), String> {
    if id.contains('/') || !id.ends_with(".desktop") {
        return Err("Esta app no se puede abrir.".into());
    }
    let ruta = carpetas().into_iter().map(|b| b.join("applications").join(id)).find(|p| p.exists());
    let ruta = ruta.ok_or("Esta app ya no está instalada.")?;
    if accion.is_empty() {
        return lanzar(&["gio".as_ref(), "launch".as_ref(), ruta.as_os_str()]);
    }
    let a = leer(&ruta, &format!("[Desktop Action {accion}]")).and_then(|m| m.get("Exec").map(|x| partir(x))).filter(|a| !a.is_empty()).ok_or("Ese atajo ya no existe.")?;
    lanzar(&a.iter().map(|x| x.as_ref()).collect::<Vec<_>>())
}
/// Direcciones de atajos y de la búsqueda. Solo tipos que abren una app conocida.
pub fn abrir_direccion(u: &str) -> Result<(), String> {
    if !["https://", "http://", "tel:", "sms:", "geo:", "file://"].iter().any(|p| u.starts_with(p)) {
        return Err("Esta dirección no se puede abrir.".into());
    }
    lanzar(&["gio".as_ref(), "open".as_ref(), u.as_ref()])
}
/// Abre Ajustes u otra app propia en una de sus secciones.
pub fn abrir_en(id: &str, donde: &str) -> Result<(), String> {
    let ruta = carpetas().into_iter().map(|b| b.join("applications").join(id)).find(|p| p.exists()).ok_or("Esta app ya no está instalada.")?;
    let mut a = leer(&ruta, PRINCIPAL).and_then(|m| m.get("Exec").map(|x| partir(x))).filter(|a| !a.is_empty()).ok_or("Esta app no se puede abrir.")?;
    a.push(donde.into());
    lanzar(&a.iter().map(|x| x.as_ref()).collect::<Vec<_>>())
}

#[cfg(test)]
mod pruebas {
    use super::*;
    #[test]
    fn separa_argumentos() {
        assert_eq!(partir(r#"env A=1 "mi app" --x "a \"b\"" %U"#), ["env", "A=1", "mi app", "--x", "a \"b\""]);
        assert_eq!(partir("app 50%% %f"), ["app", "50%"]);
    }
}
