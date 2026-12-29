// Malhas do terreno, das casas e dos telhados.
import { Malha, clarear } from './malha.js';

export const LOTE_L = 14, LOTE_P = 16, ALTO = 2.55, BAIXO = 0.32;
export let LARG = 160, PROF = 100;
const ruido = (x, z) => { const s = Math.sin(x * 127.1 + z * 311.7) * 43758.5453; return s - Math.floor(s); };
const LONGE = 210, GRAMA = '#6f9850', ASFALTO = '#6d6a68', CALCADA = '#d8ccb0', FAIXA = '#f1e7cd';

// a rua tem 4 m e cada calçada, 1 m; o mapa vem do catálogo
export function naRua(mapa, x, z) {
  const [a0, a1] = [mapa.avenidas[0], mapa.avenidas.at(-1)], [r0, r1] = [mapa.ruas[0], mapa.ruas.at(-1)];
  return mapa.ruas.some(r => Math.abs(z - r) <= 2) || (z > r0 && z < r1 && x > a0 - 2 && x < a1 + 2 && mapa.avenidas.some(a => Math.abs(x - a) <= 2));
}
export function terreno(mapa, lotes) {
  LARG = mapa.larg; PROF = mapa.prof;
  const m = new Malha(), R = mapa.ruas, V = mapa.avenidas, z0 = R[0], z1 = R.at(-1), naLote = (x, z) => lotes.some(l => x >= l.x && x < l.x + LOTE_L && z >= l.z && z < l.z + LOTE_P);
  for (let x = -LONGE; x < LARG + LONGE; x += 20) for (let z = -LONGE; z < PROF + LONGE; z += 20) m.plano(x, z, 20, 20, -0.01, GRAMA, -1);
  const X0 = -LONGE, XL = LARG + LONGE * 2;
  for (const r of R) m.plano(X0, r - 2, XL, 4, 0.004, ASFALTO, -5);
  for (const v of V) m.plano(v - 2, z0 + 2, 4, z1 - z0 - 4, 0.004, ASFALTO, -5);
  // calçadas com meio-fio, interrompidas nas esquinas
  const trecho = (deitado, fixo, a, b, fora) => { const n = b - a; for (let i = 0; i < n; i++) { const c = clarear(CALCADA, 0.94 + ruido(a + i, fixo) * 0.1); deitado ? m.caixa(a + i + 0.5, 0, fixo + 0.5, 0.975, 0.055, 0.975, c, { q: 0.012 }) : m.caixa(fixo + 0.5, 0, a + i + 0.5, 0.975, 0.055, 0.975, c, { q: 0.012 }); }
    const g = '#b5ab94', p = fixo + (fora > 0 ? 0.04 : 0.96); deitado ? m.caixa((a + b) / 2, 0, p, n, 0.075, 0.1, g, { q: 0.01 }) : m.caixa(p, 0, (a + b) / 2, 0.1, 0.075, n, g, { q: 0.01 }); };
  for (const r of R) for (const s of [-3, 2]) {
    const cortes = (r === z0 && s > 0) || (r === z1 && s < 0) ? V : []; let x = -40;
    for (const v of [...cortes, null]) { const fim = v === null ? LARG + 40 : v - 2; trecho(true, r + s, x, fim, s); x = v === null ? 0 : v + 2; }
    m.plano(X0, r + s, LONGE - 40, 1, 0.03, CALCADA); m.plano(LARG + 40, r + s, LONGE - 40, 1, 0.03, CALCADA);
  }
  for (const v of V) for (const s of [-3, 2]) trecho(false, v + s, z0 + 3, z1 - 3, s);
  // pintura das pistas
  for (const r of R) for (let x = -60; x < LARG + 60; x += 3) if (!V.some(v => Math.abs(x + 0.8 - v) < 4.6)) m.plano(x, r - 0.05, 1.6, 0.1, 0.012, FAIXA);
  for (const v of V) for (let z = z0 + 6; z < z1 - 6; z += 3) m.plano(v - 0.05, z, 0.1, 1.6, 0.012, FAIXA);
  for (const r of R) for (const v of V) {
    const d = r === z0 ? 1 : -1; for (let i = 0; i < 6; i++) m.plano(v - 1.85 + i * 0.64, r + d * 3.4 - 0.7, 0.36, 1.4, 0.013, FAIXA);
    for (const s of [-1, 1]) for (let i = 0; i < 6; i++) m.plano(v + s * 3.7 - 0.7, r - 1.85 + i * 0.64, 1.4, 0.36, 0.013, FAIXA);
  }
  // entradas de carro entre as casas e vagas dos lotes públicos
  for (const l of lotes) {
    const frente = l.norte ? l.z + LOTE_P : l.z, d = l.norte ? -1 : 1;
    for (const x of [14.35, 15.25]) for (let i = 0; i < 9; i++) m.plano(l.x + x, Math.min(frente + d * (i + 1), frente + d * i) + 0.02, 0.45, 0.94, 0.014, clarear('#bdb5a4', 0.93 + ruido(l.x + i, x) * 0.12));
    m.plano(l.x + 14.1, l.norte ? frente : frente - 1, 1.8, 1, 0.014, '#bdb5a4');
    if (l.baias) { const z = l.norte ? l.z + 12 : l.z; m.plano(l.x, z, 6, 4, 0.013, ASFALTO, -5); m.plano(l.x, l.norte ? frente : frente - 1, 6, 1, 0.013, ASFALTO, -5); for (let i = 0; i < 4; i++) m.plano(l.x - 0.04 + i * 2, z + 0.1, 0.08, 3.8, 0.02, FAIXA); }
  }
  // tufos e florzinhas
  for (let i = 0; i < 2600; i++) {
    const x = ruido(i, 1) * (LARG + 20) - 10, z = ruido(i, 2) * (PROF + 20) - 10;
    if (R.some(r => Math.abs(z - r) < 4.4) || (z > z0 && z < z1 && V.some(v => Math.abs(x - v) < 3.6)) || naLote(x, z) || lotes.some(l => x > l.x + 13.9 && x < l.x + 16.1 && z > l.z - 1 && z < l.z + 17)) continue;
    if (i % 4) for (const a of [0, 1.3]) m.face([[x - 0.06 + a * 0.05, 0, z], [x + 0.05 + a * 0.05, 0, z + 0.02 * a], [x + 0.03 - a * 0.05, 0.13 + ruido(i, 6) * 0.08, z + 0.02]], [x, 0, z - 1], clarear('#6f9f4a', 0.9 + ruido(i, 7) * 0.3), -3);
    else m.esf(x, 0.06, z, 0.045, 0.035, 0.045, ['#f3d36b', '#ffffff', '#e08aa0'][i % 3], { n: 5 });
  }
  // morros ao longe
  for (let i = 0; i < 34; i++) {
    const a = i / 34 * Math.PI * 2, r = 1 + ruido(i, 9) * 0.25, h = 16 + ruido(i, 4) * 20;
    if (Math.abs(Math.sin(a)) < 0.24) continue;             // deixa a rua seguir até o horizonte
    m.esf(LARG / 2 + Math.cos(a) * r * 200, -6, PROF / 2 + Math.sin(a) * r * 165, 34 + ruido(i, 3) * 22, h, 30, clarear('#6f9d58', 0.85 + ruido(i, 5) * 0.25), { n: 14, corte: 0, brilho: -1 });
  }
  return m;
}

// Quadrados cobertos: os que não alcançam a borda do lote sem cruzar parede.
export function cobertos(l) {
  const muro = new Set(l.paredes.filter(p => p[3] < 5).map(p => p.slice(0, 3).join())), fora = new Set(), fila = [];
  const visita = (x, z) => { const k = x + ',' + z; if (x < l.x - 1 || z < l.z - 1 || x > l.x + LOTE_L || z > l.z + LOTE_P || fora.has(k)) return; fora.add(k); fila.push([x, z]); };
  visita(l.x - 1, l.z - 1);
  while (fila.length) {
    const [x, z] = fila.pop();
    if (!muro.has(`v,${x + 1},${z}`)) visita(x + 1, z);
    if (!muro.has(`v,${x},${z}`)) visita(x - 1, z);
    if (!muro.has(`h,${x},${z + 1}`)) visita(x, z + 1);
    if (!muro.has(`h,${x},${z}`)) visita(x, z - 1);
  }
  const r = new Set();
  for (let x = l.x; x < l.x + LOTE_L; x++) for (let z = l.z; z < l.z + LOTE_P; z++) if (!fora.has(x + ',' + z)) r.add(x + ',' + z);
  return r;
}

export function malhaPisos(l, cat) {
  const m = new Malha();
  for (const [x, z, t] of l.pisos) {
    if (!cat.pisos[t]) continue; const c = cat.pisos[t].cor, f = 0.95 + ruido(x, z) * 0.1;
    if (t === 'madeira') for (let i = 0; i < 4; i++) m.plano(x, z + i * 0.25, 1, 0.24, 0.02, clarear(c, 0.9 + ruido(x + i * 7, z + i) * 0.18));
    else if (t === 'pedra') { m.plano(x, z, 1, 1, 0.014, clarear(c, 0.8)); m.plano(x + 0.03, z + 0.03, 0.56, 0.94, 0.02, clarear(c, f)); m.plano(x + 0.62, z + 0.03, 0.35, 0.94, 0.02, clarear(c, f * 1.06)); }
    else { m.plano(x, z, 1, 1, 0.014, clarear(c, 0.82)); for (let i = 0; i < 2; i++) for (let j = 0; j < 2; j++) m.plano(x + i * 0.5 + 0.015, z + j * 0.5 + 0.015, 0.47, 0.47, 0.02, clarear(c, t === 'azulejo' && (i + j) % 2 ? 1.25 : f)); }
    if (t === 'madeira') m.plano(x, z, 1, 1, 0.015, clarear(c, 0.7));
  }
  return m;
}

export function malhaParedes(l, cat, alta) {
  const m = new Malha(), E = 0.14, H = alta ? ALTO : BAIXO, M = '#8a5a3a', topo = '#fff6e2';
  for (const [o, x, z, tipo, cor] of l.paredes) {
    const c = cat.tintas[cor] || cat.tintas[0];
    // "u" corre ao longo da parede a partir do meio do trecho
    const cx = o === 'h' ? x + 0.5 : x, cz = o === 'h' ? z : z + 0.5;
    const bl = (u, y, lu, h, e, k, op) => o === 'h' ? m.caixa(cx + u, y, cz, lu, h, e, k, op) : m.caixa(cx, y, cz + u, e, h, lu, k, op);
    const L = 1 + E, R = { q: 0 };
    if (tipo === 1 || !alta && tipo === 3) { bl(0, 0, L, H, E, c, R); bl(0, 0, L + 0.02, 0.12, E + 0.03, M, R); }
    if (tipo >= 5) { // cerca, portão e mureta
      if (tipo === 7) { bl(0, 0, L, 0.7, E, c, R); bl(0, 0.7, L, 0.06, E + 0.08, topo, R); }
      else { for (const s of [-1, 1]) bl(s * 0.5, 0, 0.09, 0.95, 0.09, c, R); for (let i = -2; i <= 2; i++) bl(i * 0.18, 0.08, 0.08, tipo === 6 ? 0.6 : 0.78, 0.03, c, R); }
      continue;
    }
    if (tipo === 2) {
      for (const s of [-1, 1]) bl(s * 0.5, 0, 0.14, alta ? 2.12 : H, E + 0.05, M, { q: 0.01 });
      if (alta) { bl(0, 2.1, L, H - 2.1, E, c, R); bl(0, 2.06, 1.14, 0.1, E + 0.05, M, { q: 0.01 }); }
      m.com(null, () => { // folha da porta, entreaberta
        const s = 0.43, h = alta ? 2.02 : H;
        if (o === 'h') m.caixa(cx - s, 0.02, cz + 0.42, 0.05, h, 0.8, '#3f8f86', { q: 0.012 }); else m.caixa(cx + 0.42, 0.02, cz - s, 0.8, h, 0.05, '#3f8f86', { q: 0.012 });
      });
    }
    if (tipo === 3 && alta) {
      bl(0, 0, L, 0.9, E, c, R); bl(0, 0, L + 0.02, 0.12, E + 0.03, M, R); bl(0, 1.95, L, H - 1.95, E, c, R);
      for (const s of [-1, 1]) { bl(s * 0.5, 0.9, 0.16, 1.05, E, c, R); bl(s * 0.4, 0.9, 0.06, 1.05, E + 0.04, topo, { q: 0.01 }); }
      bl(0, 0.86, 0.94, 0.07, E + 0.12, topo, { q: 0.01 }); bl(0, 1.9, 0.88, 0.07, E + 0.04, topo, { q: 0.01 }); bl(0, 0.92, 0.04, 1, 0.05, topo, R);
      bl(0, 0.92, 0.78, 1, 0.02, '#b9dbe0', { q: 0, brilho: 1 });
    }
    if (!alta) bl(0, H, L, 0.03, E + 0.02, topo, R);
  }
  return m;
}

const TELHAS = ['#b0583c', '#9c5140', '#a8683f', '#8d5a4a'];
export function malhaTelhado(l, cob, cat) {
  const m = new Malha(), resta = new Set(cob);
  while (resta.size) {
    const grupo = [], fila = [resta.values().next().value]; resta.delete(fila[0]);
    while (fila.length) { const k = fila.pop(), [x, z] = k.split(',').map(Number); grupo.push([x, z]);
      for (const v of [`${x + 1},${z}`, `${x - 1},${z}`, `${x},${z + 1}`, `${x},${z - 1}`]) if (resta.delete(v)) fila.push(v); }
    const xs = grupo.map(g => g[0]), zs = grupo.map(g => g[1]);
    const x0 = Math.min(...xs), x1 = Math.max(...xs) + 1, z0 = Math.min(...zs), z1 = Math.max(...zs) + 1;
    if (grupo.length !== (x1 - x0) * (z1 - z0)) { for (const [x, z] of grupo) m.caixa(x + 0.5, ALTO, z + 0.5, 1.02, 0.14, 1.02, '#c9bfa8', { q: 0 }); continue; }
    const deitado = x1 - x0 >= z1 - z0, A = deitado ? [x0, x1] : [z0, z1], B = deitado ? [z0, z1] : [x0, x1];
    const P = (a, y, b) => deitado ? [a, y, b] : [b, y, a];
    const meio = (B[0] + B[1]) / 2, vao = (B[1] - B[0]) / 2, alt = vao * 0.55, incl = alt / vao, bei = 0.5, cor = cat.tintas[(l.paredes[0] || [0, 0, 0, 1, 0])[4]] || cat.tintas[0];
    const centro = P((A[0] + A[1]) / 2, ALTO, meio);
    for (const a of A) m.face([P(a, ALTO, B[0]), P(a, ALTO, B[1]), P(a, ALTO + alt, meio)], centro, cor);
    const baixo = ALTO - bei * incl, fil = Math.ceil((vao + bei) / 0.42);
    for (const s of [-1, 1]) {                              // fileiras de telha de barro
      for (let i = 0; i < fil; i++) {
        const p = i / fil, q = (i + 1) / fil, ba = meio + s * (vao + bei) * (1 - p), bb = meio + s * (vao + bei) * (1 - q);
        const ya = baixo + (alt + bei * incl) * p, yb = baixo + (alt + bei * incl) * q, a0 = A[0] - 0.4, a1 = A[1] + 0.4, n = Math.round((a1 - a0) / 0.45);
        for (let k = 0; k < n; k++) { const u = a0 + (a1 - a0) * k / n, v = a0 + (a1 - a0) * (k + 1) / n, c = clarear(TELHAS[l.id % TELHAS.length], 0.86 + ruido(k + x0, i + z0 + s) * 0.24);
          m.face([P(u, ya + 0.09, ba), P(v, ya + 0.09, ba), P(v, yb + 0.03, bb), P(u, yb + 0.03, bb)], [centro[0], -50, centro[2]], c); }
        m.face([P(a0, ya + 0.09, ba), P(a1, ya + 0.09, ba), P(a1, ya, ba), P(a0, ya, ba)], centro, '#9a4a30');
      }
    }
    const c = P((A[0] + A[1]) / 2, ALTO + alt - 0.02, meio), comp = A[1] - A[0] + 0.86;
    m.caixa(c[0], c[1], c[2], deitado ? comp : 0.24, 0.14, deitado ? 0.24 : comp, '#a94f33', { q: 0.05 });
  }
  return m;
}
