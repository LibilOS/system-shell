.pragma library
// Acomoda piezas de varios tamaños en una cuadrícula, en orden y sin huecos evitables.
function tamano(it, cols) {
    if (it.k !== "widget") return [1, 1]
    // Con letra enorme hay menos columnas: un widget nunca es más ancho que la pantalla.
    return [Math.min(it.c || 2, cols), it.f || 2]
}
function acomodar(items, cols, filas) {
    const hojas = []
    const cabe = (h, c, f, w, a) => { if (c + w > cols || f + a > filas) return false; for (let y = f; y < f + a; y++) for (let x = c; x < c + w; x++) if (h.uso[y * cols + x]) return false; return true }
    items.forEach((it, i) => {
        const t = tamano(it, cols), w = t[0], a = Math.min(t[1], filas)
        for (let n = 0; ; n++) {
            if (!hojas[n]) hojas.push({ uso: {}, v: [] })
            const h = hojas[n]
            for (let f = 0; f < filas; f++) for (let c = 0; c < cols; c++) if (cabe(h, c, f, w, a)) {
                for (let y = f; y < f + a; y++) for (let x = c; x < c + w; x++) h.uso[y * cols + x] = 1
                h.v.push({ it: it, i: i, c: c, f: f, w: w, a: a }); return
            }
        }
    })
    return hojas.length ? hojas.map(h => h.v) : [[]]
}
// Páginas configuradas -> páginas visibles; una que no cabe continúa en otra.
function paginas(pags, cols, filas) {
    const r = []
    pags.forEach((p, n) => acomodar(p, cols, filas).forEach(v => r.push({ n: n, v: v })))
    return r
}
