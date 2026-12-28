# LibilOS: Shell

Interfaz Mosaico en Qt 6/QML con lógica en Rust. Paquete `libilos-shell`.

- `src/`: núcleo en Rust. Habla con la interfaz por mensajes JSON.
- `src/bin/libilos-clave.rs`: servicio del bloqueo; guarda y comprueba el PIN o la contraseña.
- `nativo/main.cpp`: une ambos. `qml/`: pantallas. Colores y medidas salen de `Tema.qml`.
- `sesion/`: arranque de la interfaz sobre el compositor propio; `compositor` vuelve a `phoc` si falla.
- `pruebas/`: ensayos automatizados en pantalla virtual.

Construir: `bash build/image/paquete.sh system/shell`. Licencia: GPL-3.0-or-later. Fuente Gabarito: SIL OFL 1.1.
