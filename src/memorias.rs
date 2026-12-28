//! Memorias y discos USB: se montan al conectarlos, solo con el teléfono desbloqueado, y se avisa.
//! Nada de la memoria se abre ni se ejecuta por su cuenta.
use crate::{apps, aviso, avisos, bus, clave};
use std::{collections::{BTreeMap, HashMap, HashSet}, sync::{mpsc::{channel, RecvTimeoutError}, Mutex}, thread::sleep, time::{Duration, Instant}};
use zbus::zvariant::{OwnedObjectPath, OwnedValue, Value};

const N: &str = "org.freedesktop.UDisks2";
const RAIZ: &str = "/org/freedesktop/UDisks2";
/// Una memoria a la vista, por su unidad en UDisks.
#[derive(Default, Clone, Debug, PartialEq)]
struct Memoria { nombre: String, partes: Vec<Parte> }
#[derive(Default, Clone, Debug, PartialEq)]
struct Parte { objeto: String, etiqueta: String, tipo: String, montada: String, abre: bool }
#[derive(Default)]
struct Vista { nota: u32, lugar: String, montada: bool, expulsada: bool, desde: Option<Instant>, dicho: bool }
static VISTAS: Mutex<BTreeMap<String, Vista>> = Mutex::new(BTreeMap::new());

fn opciones(v: &[(&'static str, &'static str)]) -> HashMap<&'static str, Value<'static>> {
    let mut o: HashMap<_, _> = v.iter().map(|x| (x.0, Value::from(x.1))).collect();
    // Aquí no hay a quién pedirle contraseña: lo que no está permitido, falla.
    o.insert("auth.no_user_interaction", Value::from(true));
    o
}
fn montajes(v: Option<&OwnedValue>) -> Vec<String> {
    v.and_then(|v| Vec::<Vec<u8>>::try_from(v.try_clone().ok()?).ok()).unwrap_or_default().into_iter().map(|b| String::from_utf8_lossy(&b).trim_end_matches('\0').to_string()).collect()
}
fn tamano(n: u64) -> String {
    let g = n as f64 / 1e9;
    if g >= 1.0 { format!("{} GB", g.round()) } else { format!("{} MB", n / 1_000_000) }
}
/// Solo lo que está en el USB: los discos del propio teléfono no se tocan.
fn ordena(o: &bus::Objetos) -> BTreeMap<String, Memoria> {
    let mut m = BTreeMap::<String, Memoria>::new();
    for (p, i) in o {
        let Some(b) = i.get("org.freedesktop.UDisks2.Block") else { continue };
        let d = bus::ruta(b, "Drive");
        let Some(u) = OwnedObjectPath::try_from(d.as_str()).ok().and_then(|x| o.get(&x)?.get("org.freedesktop.UDisks2.Drive")) else { continue };
        let largo = b.get("Size").and_then(|v| v.downcast_ref::<u64>().ok()).unwrap_or(0);
        if bus::texto(u, "ConnectionBus") != "usb" || largo == 0 { continue }
        let x = m.entry(d).or_default();
        if x.nombre.is_empty() || i.contains_key("org.freedesktop.UDisks2.PartitionTable") { x.nombre = format!("Memoria de {}", tamano(largo)); }
        // Las particiones de servicio (arranque de otra computadora) vienen marcadas para no mostrarse.
        if i.contains_key("org.freedesktop.UDisks2.PartitionTable") || bus::si(b, "HintIgnore") { continue }
        let f = i.get("org.freedesktop.UDisks2.Filesystem");
        let tipo = bus::texto(b, "IdType");
        x.partes.push(Parte {
            objeto: p.to_string(), etiqueta: bus::texto(b, "IdLabel").chars().filter(|c| !c.is_control()).take(40).collect(), montada: montajes(f.and_then(|f| f.get("MountPoints"))).into_iter().next().unwrap_or_default(),
            abre: f.is_some() && !matches!(tipo.as_str(), "hfsplus" | "hfs" | "apfs"), tipo,
        });
    }
    for x in m.values_mut() { x.partes.sort_by(|a, b| a.objeto.cmp(&b.objeto)); }
    m
}
/// Por qué no se puede abrir, dicho para quien la conecta.
fn motivo(m: &Memoria) -> &'static str {
    let hay = |f: fn(&str) -> bool| m.partes.iter().any(|p| f(&p.tipo));
    if hay(|t| matches!(t, "hfsplus" | "hfs" | "apfs")) { "Tiene formato de Mac, que LibilOS no lee. En la Mac, dale formato exFAT; eso borra lo que tenga." }
    else if hay(|t| t.starts_with("crypto") || t == "BitLocker") { "Está cifrada y LibilOS todavía no la abre." }
    else { "No tiene un formato que LibilOS pueda leer, o está dañada." }
}
fn montar(p: &str) -> Result<String, String> {
    let c = bus::sistema()?;
    // Sin ejecutar programas desde ella; UDisks ya añade nosuid y nodev.
    bus::proxy(&c, N, p, "org.freedesktop.UDisks2.Filesystem")?.call("Mount", &(opciones(&[("options", "noexec")]),)).map_err(|e| e.to_string())
}
fn revisa() -> Result<bool, String> {
    let c = bus::sistema()?;
    let m = ordena(&bus::objetos(&c, N, RAIZ)?);
    let mut espera = false;
    let mut v = VISTAS.lock().unwrap_or_else(|e| e.into_inner());
    let idas: Vec<_> = v.keys().filter(|k| !m.contains_key(*k)).cloned().collect();
    for k in idas {
        let x = v.remove(&k).unwrap_or_default();
        avisos::quitar(x.nota);
        if x.montada && !x.expulsada { aviso("La memoria se quitó sin expulsarla. Revisa lo último que copiaste."); }
    }
    for (k, x) in &m {
        let y = v.entry(k.clone()).or_default();
        let desde = *y.desde.get_or_insert_with(Instant::now);
        if y.expulsada { continue }
        if clave::cerrado() { espera |= !y.dicho; continue }
        let mut lugar = x.partes.iter().find(|p| !p.montada.is_empty()).map(|p| (p.montada.clone(), p.etiqueta.clone()));
        if !y.dicho {
            // Las particiones van llegando poco a poco.
            if desde.elapsed() < Duration::from_millis(1500) { espera = true; continue }
            y.dicho = true;
            for p in x.partes.iter().filter(|p| p.abre && p.montada.is_empty()) {
                match montar(&p.objeto) {
                    Ok(r) => { lugar.get_or_insert((r, p.etiqueta.clone())); }
                    Err(e) => eprintln!("libilos: memoria {}: {e}", p.tipo),
                }
            }
            let n = lugar.as_ref().map(|l| l.1.clone()).filter(|t| !t.is_empty()).unwrap_or_else(|| x.nombre.clone());
            y.nota = match &lugar {
                Some(_) => avisos::propio(0, "Memoria USB", &n, "Lista para usar. Expúlsala antes de quitarla.", &[("abrir", "Abrir"), ("expulsar", "Expulsar")]),
                None => avisos::propio(0, "Memoria USB", &format!("{n}: no se puede abrir"), motivo(x), &[]),
            };
        }
        // Expulsarla desde Archivos también cuenta: deja de estar montada.
        y.montada = lugar.is_some();
        if let Some(l) = lugar { y.lugar = l.0; }
    }
    Ok(espera)
}
pub fn vigilar() {
    loop {
        if let Err(e) = seguir() { eprintln!("libilos: memorias USB: {e}"); }
        sleep(Duration::from_secs(30));
    }
}
fn seguir() -> Result<(), String> {
    // Conexión propia: las señales de los discos no deben esperar a otras respuestas.
    let c = zbus::blocking::Connection::system().map_err(|e| e.to_string())?;
    let r = zbus::MatchRule::builder().msg_type(zbus::message::Type::Signal).sender(N).and_then(|b| b.path_namespace(RAIZ)).map_err(|e| e.to_string())?.build();
    let l = zbus::blocking::MessageIterator::for_match_rule(r, &c, Some(64)).map_err(|e| e.to_string())?;
    let (t, llega) = channel();
    crate::hilo("memorias-bus", move || for m in l.flatten() {
        // Al expulsar, desmontar y desaparecer van casi juntos: se anota aquí para no confundirlo con un tirón.
        if m.header().member().is_some_and(|x| x == "PropertiesChanged") {
            if let Ok((i, p, _)) = m.body().deserialize::<(String, HashMap<String, OwnedValue>, Vec<String>)>() {
                if i == "org.freedesktop.UDisks2.Filesystem" && p.contains_key("MountPoints") && montajes(p.get("MountPoints")).is_empty() && t.send(true).is_err() { return }
            }
        }
        if t.send(false).is_err() { return }
    });
    let mut espera = revisa()?;
    loop {
        let plazo = if espera { Duration::from_millis(700) } else { Duration::from_secs(3600) };
        match llega.recv_timeout(plazo) {
            Ok(suelta) => {
                let mut s = suelta;
                // Llegan muchas seguidas: se atienden juntas.
                while let Ok(x) = llega.recv_timeout(Duration::from_millis(120)) { s |= x; }
                if s { soltadas(); }
            }
            Err(RecvTimeoutError::Timeout) => {}
            Err(_) => return Err("el bus se cerró".into()),
        }
        espera = revisa()?;
    }
}
/// Marca las que ya no están montadas, según el propio sistema.
fn soltadas() {
    let m = std::fs::read_to_string("/proc/self/mounts").unwrap_or_default();
    let vivos: HashSet<String> = m.lines().filter_map(|l| l.split(' ').nth(1)).map(|p| p.replace("\\040", " ")).collect();
    for x in VISTAS.lock().unwrap_or_else(|e| e.into_inner()).values_mut() {
        if !x.lugar.is_empty() && !vivos.contains(&x.lugar) { x.montada = false; }
    }
}
fn expulsar(k: &str) -> Result<(), String> {
    let c = bus::sistema()?;
    let m = ordena(&bus::objetos(&c, N, RAIZ)?).remove(k).ok_or("La memoria ya no está.")?;
    for p in m.partes.iter().filter(|p| !p.montada.is_empty()) {
        bus::proxy(&c, N, &p.objeto, "org.freedesktop.UDisks2.Filesystem")?.call::<_, _, ()>("Unmount", &(opciones(&[]),)).map_err(|e| { eprintln!("libilos: expulsar: {e}"); "La memoria está en uso. Cierra sus archivos e inténtalo de nuevo.".to_string() })?;
    }
    if let Some(x) = VISTAS.lock().unwrap_or_else(|e| e.into_inner()).get_mut(k) { x.expulsada = true; }
    // No todas saben apagarse; desmontada ya se puede quitar.
    let _ = bus::proxy(&c, N, k, "org.freedesktop.UDisks2.Drive")?.call::<_, _, ()>("PowerOff", &(opciones(&[]),));
    aviso("Ya puedes retirar la memoria.");
    Ok(())
}
/// La persona tocó un botón del aviso.
pub fn usar(id: u32, accion: &str) {
    let Some((k, lugar)) = VISTAS.lock().unwrap_or_else(|e| e.into_inner()).iter_mut().find(|x| x.1.nota == id && id != 0).map(|x| { x.1.nota = 0; (x.0.clone(), x.1.lugar.clone()) }) else { return };
    let r = match accion {
        "abrir" => apps::abrir_en("org.libilos.Archivos.desktop", &format!("{lugar}/")),
        "expulsar" => {
            aviso("Terminando de guardar. No quites la memoria todavía.");
            crate::hilo("expulsar", move || if let Err(e) = expulsar(&k) {
                aviso(&e);
                // Sigue puesta: el aviso vuelve para poder intentarlo otra vez.
                if let Some(x) = VISTAS.lock().unwrap_or_else(|e| e.into_inner()).get_mut(&k).filter(|x| x.nota == 0) {
                    x.nota = avisos::propio(0, "Memoria USB", "La memoria sigue en uso", "Cierra sus archivos y expúlsala otra vez.", &[("abrir", "Abrir"), ("expulsar", "Expulsar")]);
                }
            });
            Ok(())
        }
        _ => Ok(()),
    };
    if let Err(e) = r { aviso(&e); }
}
#[cfg(test)]
mod pruebas {
    use super::*;
    fn v(x: Value<'_>) -> OwnedValue { x.try_into().unwrap() }
    fn ruta(p: &str) -> OwnedObjectPath { OwnedObjectPath::try_from(p).unwrap() }
    fn bloque(d: &str, tipo: &str, etiqueta: &str, ignora: bool) -> bus::Props {
        HashMap::from([("Drive".into(), v(Value::from(zbus::zvariant::ObjectPath::try_from(d.to_string()).unwrap()))), ("Size".into(), v(32_000_000_000u64.into())), ("IdType".into(), v(tipo.to_string().into())), ("IdLabel".into(), v(etiqueta.to_string().into())), ("HintIgnore".into(), v(ignora.into()))])
    }
    #[test]
    fn solo_las_del_usb() {
        let (d, e) = ("/d/usb", "/d/ufs");
        let u = |b: &str| HashMap::from([("org.freedesktop.UDisks2.Drive".to_string(), HashMap::from([("ConnectionBus".to_string(), v(b.to_string().into()))]))]);
        let mut o = bus::Objetos::new();
        o.insert(ruta(d), u("usb")); o.insert(ruta(e), u(""));
        let b = "org.freedesktop.UDisks2.Block".to_string();
        let f = |m: &str| HashMap::from([("MountPoints".to_string(), v(Value::from(if m.is_empty() { vec![] } else { vec![[m.as_bytes(), b"\0"].concat()] })))]);
        o.insert(ruta("/b/sdg"), HashMap::from([(b.clone(), bloque(d, "", "", false)), ("org.freedesktop.UDisks2.PartitionTable".into(), HashMap::new())]));
        o.insert(ruta("/b/sdg1"), HashMap::from([(b.clone(), bloque(d, "vfat", "EFI", true)), ("org.freedesktop.UDisks2.Filesystem".into(), f(""))]));
        o.insert(ruta("/b/sdg2"), HashMap::from([(b.clone(), bloque(d, "exfat", "Fotos", false)), ("org.freedesktop.UDisks2.Filesystem".into(), f("/media/libil/Fotos"))]));
        o.insert(ruta("/b/sda18"), HashMap::from([(b.clone(), bloque(e, "ext4", "libilos", false)), ("org.freedesktop.UDisks2.Filesystem".into(), f("/"))]));
        let m = ordena(&o);
        assert_eq!(m.len(), 1);
        let x = &m[d];
        assert_eq!((x.nombre.as_str(), x.partes.len(), x.partes[0].etiqueta.as_str(), x.partes[0].montada.as_str()), ("Memoria de 32 GB", 1, "Fotos", "/media/libil/Fotos"));
        o.insert(ruta("/b/sdg2"), HashMap::from([(b, bloque(d, "apfs", "", false)), ("org.freedesktop.UDisks2.Filesystem".into(), f(""))]));
        let m = ordena(&o);
        assert!(!m[d].partes[0].abre && motivo(&m[d]).contains("Mac"));
    }
}
