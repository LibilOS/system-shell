//! Modo escritorio: conversa con el compositor por su canal. Lo usa solo la barra de tareas.
use serde_json::{json, Value};
use std::{io::{BufRead, BufReader, Write}, os::unix::net::UnixStream, sync::Mutex};

static CANAL: Mutex<Option<UnixStream>> = Mutex::new(None);
static ES: std::sync::atomic::AtomicBool = std::sync::atomic::AtomicBool::new(false);

pub fn es() -> bool {
    ES.load(std::sync::atomic::Ordering::Relaxed)
}
fn conectar() -> Result<UnixStream, String> {
    let r = std::path::PathBuf::from(std::env::var_os("XDG_RUNTIME_DIR").ok_or("sin carpeta de sesión")?).join("libilos-escritorio");
    UnixStream::connect(r).map_err(|e| e.to_string())
}
fn decir(l: &str) -> Result<(), String> {
    let mut g = CANAL.lock().unwrap_or_else(|e| e.into_inner());
    g.as_mut().ok_or("El escritorio no responde.")?.write_all(format!("{l}\n").as_bytes()).map_err(|e| e.to_string())
}
/// Cada vez que algo cambia llega el estado entero, y termina en «fin».
fn entender(l: &str, v: &mut Vec<Value>, cerrado: &mut bool) -> bool {
    let p: Vec<&str> = l.split('\t').collect();
    match p[..] {
        ["estado", _, c] => (*cerrado, _) = (c == "1", v.clear()),
        ["ventana", id, fuera, activa, mini, app, titulo] => v.push(json!({"id": id.parse::<u32>().unwrap_or(0), "fuera": fuera == "1", "activa": activa == "1", "mini": mini == "1", "app": app, "titulo": titulo})),
        ["fin"] => return true,
        _ => (),
    }
    false
}
pub fn vigilar() {
    ES.store(true, std::sync::atomic::Ordering::Relaxed);
    let r = conectar().and_then(|s| {
        *CANAL.lock().unwrap_or_else(|e| e.into_inner()) = Some(s.try_clone().map_err(|e| e.to_string())?);
        decir("mira")?;
        let (mut v, mut c) = (vec![], false);
        for l in BufReader::new(s).lines().map_while(Result::ok) {
            if entender(&l, &mut v, &mut c) {
                crate::emitir(json!({"t": "escritorio", "cerrado": c, "v": v}));
            }
        }
        Ok(())
    });
    if let Err(e) = r {
        eprintln!("escritorio: {e}");
    }
    // Sin compositor no queda nada que mostrar.
    std::process::exit(0);
}
/// La Shell muestra una llamada, o deja de mostrarla: al duplicar no debe verse. Dura lo que dure la conexión.
pub fn reservar(si: bool) -> Result<(), String> {
    let mut g = CANAL.lock().unwrap_or_else(|e| e.into_inner());
    // Con otro compositor no hay canal, y tampoco nada que ocultar.
    *g = if si { conectar().ok() } else { None };
    if let Some(s) = g.as_mut() {
        s.write_all(b"privado 1\n").map_err(|e| e.to_string())?;
    }
    Ok(())
}
pub fn orden(v: &Value) -> Result<(), String> {
    let id = v["id"].as_u64().unwrap_or(0);
    match v["o"].as_str().unwrap_or_default() {
        k @ ("toca" | "trae" | "lleva" | "mini" | "maxi" | "cierra") => decir(&format!("{k} {id}")),
        "abrir" => {
            let a = v["id"].as_str().unwrap_or_default();
            if a.contains(char::is_control) {
                return Err("Esta app no se puede abrir.".into());
            }
            decir(&format!("abre {a}"))?;
            // Si ya estaba abierta en cualquier lado, basta con traerla.
            if v["ya"] == true { Ok(()) } else { crate::apps::abrir(a, "") }
        }
        _ => Ok(()),
    }
}
#[cfg(test)]
mod pruebas {
    use super::*;
    #[test]
    fn entiende_el_estado() {
        let (mut v, mut c) = (vec![json!(1)], false);
        assert!(!entender("estado\t1\t1", &mut v, &mut c));
        assert!(c && v.is_empty());
        entender("ventana\t7\t1\t0\t1\torg.libilos.Notas\tNotas · Compras", &mut v, &mut c);
        assert_eq!((v[0]["id"].as_u64(), v[0]["mini"].as_bool(), v[0]["titulo"].as_str()), (Some(7), Some(true), Some("Notas · Compras")));
        assert!(entender("fin", &mut v, &mut c));
        entender("ventana\trota", &mut v, &mut c);
        assert_eq!(v.len(), 1);
    }
}
