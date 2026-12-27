//! Lista de ventanas abiertas (protocolo wlr-foreign-toplevel).
use serde_json::json;
use std::collections::BTreeMap;
use std::sync::Mutex;
use wayland_client::protocol::{wl_registry, wl_seat::WlSeat};
use wayland_client::{event_created_child, Connection, Dispatch, Proxy, QueueHandle};
use wayland_protocols_wlr::foreign_toplevel::v1::client::{
    zwlr_foreign_toplevel_handle_v1::{self as asa, ZwlrForeignToplevelHandleV1 as Asa},
    zwlr_foreign_toplevel_manager_v1::{self as gestor, ZwlrForeignToplevelManagerV1 as Gestor},
};

struct Ventana {
    asa: Asa,
    app: String,
    titulo: String,
    activa: bool,
    lista: bool,
    /// Turno en que estuvo delante por última vez; el mayor es la más reciente.
    uso: u64,
}
struct Mando {
    con: Connection,
    asiento: Option<WlSeat>,
    v: BTreeMap<u32, Ventana>,
    turno: u64,
}
static MANDO: Mutex<Option<Mando>> = Mutex::new(None);

fn con<R>(f: impl FnOnce(&mut Mando) -> R) -> Option<R> {
    MANDO.lock().unwrap_or_else(|e| e.into_inner()).as_mut().map(f)
}
fn publicar() {
    // Primero la última usada: así salen en Recientes.
    let l = con(|m| {
        let mut l: Vec<_> = m.v.iter().filter(|(_, v)| v.lista && !v.app.is_empty()).collect();
        l.sort_by_key(|(_, v)| std::cmp::Reverse(v.uso));
        l.into_iter().map(|(k, v)| json!({"id": k, "app": v.app, "titulo": v.titulo, "activa": v.activa})).collect::<Vec<_>>()
    });
    crate::emitir(json!({"t": "ventanas", "v": l.unwrap_or_default()}));
}

struct E;
impl Dispatch<wl_registry::WlRegistry, ()> for E {
    fn event(_: &mut Self, r: &wl_registry::WlRegistry, e: wl_registry::Event, _: &(), _: &Connection, q: &QueueHandle<Self>) {
        if let wl_registry::Event::Global { name, interface, version } = e {
            if interface == Gestor::interface().name {
                r.bind::<Gestor, _, _>(name, version.min(3), q, ());
            } else if interface == WlSeat::interface().name {
                let s = r.bind::<WlSeat, _, _>(name, 1, q, ());
                con(|m| m.asiento.get_or_insert(s).id());
            }
        }
    }
}
impl Dispatch<WlSeat, ()> for E {
    fn event(_: &mut Self, _: &WlSeat, _: wayland_client::protocol::wl_seat::Event, _: &(), _: &Connection, _: &QueueHandle<Self>) {}
}
impl Dispatch<Gestor, ()> for E {
    fn event(_: &mut Self, _: &Gestor, e: gestor::Event, _: &(), _: &Connection, _: &QueueHandle<Self>) {
        if let gestor::Event::Toplevel { toplevel } = e {
            let id = toplevel.id().protocol_id();
            con(|m| {
                m.turno += 1;
                m.v.insert(id, Ventana { asa: toplevel, app: String::new(), titulo: String::new(), activa: false, lista: false, uso: m.turno })
            });
        }
    }
    event_created_child!(E, Gestor, [gestor::EVT_TOPLEVEL_OPCODE => (Asa, ())]);
}
impl Dispatch<Asa, ()> for E {
    fn event(_: &mut Self, a: &Asa, e: asa::Event, _: &(), _: &Connection, _: &QueueHandle<Self>) {
        let id = a.id().protocol_id();
        let avisar = con(|m| {
            let turno = m.turno + 1;
            let Some(v) = m.v.get_mut(&id) else { return false };
            match e {
                asa::Event::Title { title } => v.titulo = title,
                asa::Event::AppId { app_id } => v.app = app_id,
                asa::Event::State { state } => {
                    v.activa = state.chunks_exact(4).any(|b| u32::from_ne_bytes([b[0], b[1], b[2], b[3]]) == asa::State::Activated as u32);
                    if v.activa {
                        v.uso = turno;
                        m.turno = turno;
                    }
                }
                asa::Event::Done => {
                    v.lista = true;
                    return true;
                }
                asa::Event::Closed => {
                    m.v.remove(&id);
                    crate::equipo::limpiar(|x| x == id);
                    a.destroy();
                    return true;
                }
                _ => {}
            }
            false
        });
        if avisar == Some(true) {
            publicar();
        }
    }
}

pub fn vigilar() {
    if let Err(e) = seguir() {
        eprintln!("libilos: sin lista de ventanas: {e}");
    }
}
fn seguir() -> Result<(), Box<dyn std::error::Error>> {
    let c = Connection::connect_to_env()?;
    let mut cola = c.new_event_queue();
    *MANDO.lock().unwrap_or_else(|e| e.into_inner()) = Some(Mando { con: c.clone(), asiento: None, v: BTreeMap::new(), turno: 0 });
    c.display().get_registry(&cola.handle(), ());
    let mut e = E;
    loop {
        cola.blocking_dispatch(&mut e)?;
    }
}

pub fn orden(accion: &str, id: u32) -> Result<(), String> {
    con(|m| {
        match accion {
            "cerrar_todas" => m.v.values().for_each(|v| v.asa.close()),
            _ => {
                let v = m.v.get(&id).ok_or("Esa app ya se cerró.")?;
                match (accion, &m.asiento) {
                    ("activar", Some(s)) => {
                        v.asa.unset_minimized();
                        v.asa.activate(s)
                    }
                    ("cerrar", _) => v.asa.close(),
                    _ => return Err("No se pudo cambiar de app.".to_string()),
                }
            }
        }
        m.con.flush().map_err(|e| e.to_string())
    })
    .unwrap_or_else(|| Err("No se pudo cambiar de app.".into()))
}
