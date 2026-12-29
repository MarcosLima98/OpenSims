// Carros: carroceria desenhada a partir de poucas medidas, no mesmo formato que os mods usam.
import { Malha, clarear } from './malha.js';
import { cadeia, mover, rotX, rotY, rotZ } from './mat.js';
import { pecas } from './modelos.js';

const METAL = -4, PRETO = '#26282b', CROMO = '#c9ced1', CHAO = 0.24;
// retângulo arredondado como lista de pontos [a, b]
function anel(a0, a1, b0, b1, r, n = 4) {
  const p = []; r = Math.min(r, (a1 - a0) / 2 - 0.001, (b1 - b0) / 2 - 0.001);
  for (const [ca, cb, g] of [[a1 - r, b1 - r, 0], [a0 + r, b1 - r, 1], [a0 + r, b0 + r, 2], [a1 - r, b0 + r, 3]])
    for (let i = 0; i <= n; i++) { const t = (g + i / n) * Math.PI / 2; p.push([ca + Math.cos(t) * r, cb + Math.sin(t) * r]); }
  return p;
}
const recuoCapo = f => f.estilo === 'cacamba' ? 0.02 : Math.min(0.14, f.corpo * 0.22);
export const raioRoda = f => Math.min(f.roda || 0.33, (CHAO + f.corpo - recuoCapo(f) - 0.05) / 2);   // a roda nunca passa do capô
export const alturaBanco = f => CHAO + f.corpo + (f.estilo === 'aberto' ? -0.3 : Math.min(-0.2, f.teto - 0.92));

function malhas(c, corPintura) {
  const f = c.forma, L = f.comp / 2, W = f.larg / 2, H = f.corpo, topo = CHAO + H, R = raioRoda(f), red = f.redondo ?? 0.1;
  const corpo = new Malha(), vidro = new Malha(), cor = corPintura, [c0, c1] = f.cabine.map(v => v * L);
  // casco: anéis ao longo do comprimento, com capô mais baixo que a linha da porta
  const capo = recuoCapo(f), N = 22, A = [];
  for (let i = 0; i <= N; i++) {
    const t = -1 + 2 * i / N, z = Math.sign(t) * L * (1 - (1 - Math.abs(t)) ** 1.35), e = Math.max(0, (Math.abs(t) - 0.78) / 0.22), k = e * e;
    const frente = z > c1 ? Math.min(1, (z - c1) / 0.5) : z < c0 ? Math.min(0.6, (c0 - z) / 0.5) : 0;
    const w = W * (1 - red * 0.9 * k), alto = topo - capo * frente - k * (0.1 + red * 0.55) * H, baixo = CHAO + k * 0.07;
    A.push(anel(-w, w, baixo, Math.max(baixo + 0.12, alto), 0.1 + red * 0.35).map(([x, y]) => [x, y, z]));
  }
  corpo.casca(A, cor, { mat: METAL });
  corpo.caixa(0, CHAO - 0.03, 0, f.larg - 0.12, 0.08, f.comp - 0.35, PRETO, { q: 0.02 });
  for (const s of [-1, 1]) {
    corpo.caixa(0, CHAO + 0.03, s * (L - 0.05), f.larg * 0.86, 0.13, 0.14, clarear(CROMO, 0.95), { q: 0.05, brilho: METAL });
    corpo.caixa(0, CHAO + 0.08, s * (L + 0.022), 0.34, 0.1, 0.02, '#f2efe4', { q: 0.004 });
    corpo.caixa(s * (W + 0.002), CHAO + H * 0.3, 0, 0.018, 0.035, f.comp * 0.5, clarear(cor, 0.72), { q: 0.006, brilho: METAL });
    // faróis e lanternas
    const x = s * W * 0.68, y = CHAO + H * 0.56;
    corpo.com(cadeia(mover(x, y, L - 0.085 - red * 0.12), rotX(Math.PI / 2)), q => { q.cil(0, 0, 0, 0.125, 0.12, 0.085, CROMO, { n: 16, brilho: METAL }); q.cil(0, 0.07, 0, 0.098, 0.09, 0.03, '#fff3cf', { n: 16, brilho: 1 }); });
    corpo.caixa(x, y - 0.06, -L + 0.045 + red * 0.1, 0.16, 0.13, 0.08, '#c22a22', { q: 0.03, brilho: 1 });
    // porta, maçaneta e retrovisor
    const pm = (Math.max(c0, -0.5 * L) + c1) / 2, zs = [c1 - 0.06, pm - 0.32].concat(c.lugares > 2 && f.estilo !== 'cacamba' ? [c0 + 0.16] : []);
    for (const z of zs) corpo.caixa(s * (W - 0.004), CHAO + H * 0.16, z, 0.016, H * 0.7, 0.014, clarear(cor, 0.55), { q: 0 });
    corpo.caixa(s * (W + 0.012), CHAO + H * 0.7, pm - 0.2, 0.02, 0.03, 0.13, CROMO, { q: 0.008, brilho: METAL });
    corpo.caixa(s * (W + 0.06), topo + 0.04, c1 - 0.18, 0.11, 0.1, 0.05, cor, { q: 0.025, brilho: METAL });
    for (const e of [-1, 1]) corpo.com(cadeia(mover(s * (W - 0.13), R, e * L * 0.62), rotZ(-s * Math.PI / 2)), q => q.cil(0, 0, 0, Math.min(R * 1.17, topo - capo - 0.03 - R), Math.min(R * 1.17, topo - capo - 0.03 - R), 0.134, '#1d1e20', { n: 22 }));
  }
  // grade: riscos horizontais curtos sob um filete, desenho comum a toda a frota
  for (let i = 0; i < 3; i++) corpo.caixa(0, CHAO + H * 0.36 + i * 0.062, L - 0.035 - red * 0.05 - i * 0.012, W * (0.66 - i * 0.08), 0.026, 0.06, PRETO, { q: 0.008 });
  // cabine
  const t0 = c0 + (f.estilo === 'cacamba' ? 0.05 : 0.2 + red * 0.6), t1 = c1 - 0.34, wb = W * 0.93, wt = W * 0.78, yt = topo + f.teto;
  const base = anel(-wb, wb, c0, c1, 0.14), cima = anel(-wt, wt, t0, t1, 0.16);
  const nivel = (k, y, e = 0) => base.map((p, i) => [(p[0] + (cima[i][0] - p[0]) * k) * (1 + e), y, p[1] + (cima[i][1] - p[1]) * k]);
  if (f.estilo !== 'aberto') {
    vidro.casca([nivel(0, topo - 0.03), nivel(0.55, topo + f.teto * 0.55), nivel(0.92, yt - 0.07)], '#7fa3ad', { mat: METAL, tampa: false });
    corpo.casca([nivel(0.9, yt - 0.085, 0.012), nivel(0.94, yt - 0.04, 0.02), nivel(1, yt - 0.005), nivel(1, yt + 0.012, -0.12)], cor, { mat: METAL });
    const col = (k0, sx, z0, z1, g) => corpo.casca([0, 0.5, 0.95].map(k => { const x = sx * (wb + (wt - wb) * k), z = z0 + (z1 - z0) * k, y = topo - 0.04 + (f.teto - 0.04) * k; return anel(x - 0.026, x + 0.026, z - g, z + g, 0.012, 1).map(([a, b]) => [a, y, b]); }), cor, { mat: METAL });
    for (const s of [-1, 1]) { col(0, s, c1 - 0.08, t1 - 0.1, 0.035); col(0, s, c0 + 0.09, t0 + 0.09, 0.06); if (c.lugares > 2) col(0, s, (c0 + c1) / 2 - 0.12, (t0 + t1) / 2 - 0.04, 0.035); if (c.lugares > 4) col(0, s, c0 * 0.55, t0 * 0.55, 0.035); }
  } else {
    corpo.casca([nivel(0.02, topo + 0.012, 0.01), nivel(0.03, topo + 0.05, 0.005)], clarear(cor, 0.8), { mat: METAL, tampa: false });
    corpo.face(nivel(0.05, topo + 0.016), [0, -9, 0], '#2f2622', 0);
    const h = f.teto * 0.78, z = z => z - 0.02;            // para-brisa
    const pb = [[-wb * 0.9, topo, z(c1)], [wb * 0.9, topo, z(c1)], [wt * 0.95, topo + h, z(c1 - 0.26)], [-wt * 0.95, topo + h, z(c1 - 0.26)]];
    vidro.face(pb, [0, 0, -9], '#a9ccd4', METAL); vidro.face(pb, [0, 0, 9], '#a9ccd4', METAL);
    for (const s of [-1, 1]) corpo.com(cadeia(mover(s * wb * 0.9, topo - 0.02, z(c1)), rotX(-0.42), rotZ(s * 0.13)), q => q.cil(0, 0, 0, 0.022, 0.018, h * 1.13, CROMO, { n: 8, brilho: METAL }));
    corpo.com(mover(0, topo + h - 0.01, z(c1 - 0.26)), q => q.caixa(0, 0, 0, wt * 1.94, 0.035, 0.035, CROMO, { q: 0.01, brilho: METAL }));
  }
  // bancos e volante
  const yb = alturaBanco(f), banco = clarear('#8a5a3a', f.estilo === 'aberto' ? 1.15 : 0.9);
  for (let i = 0; i < c.lugares; i++) { const [x, zb] = lugar(f, i); corpo.caixa(x, Math.max(topo - 0.02, yb + 0.02), zb - 0.3, 0.5, 0.36, 0.13, banco, { q: 0.05 }); }
  corpo.com(cadeia(mover(0.36, topo + 0.1, lugar(f, 0)[1] + 0.42), rotX(1.05)), q => { q.cil(0, 0, 0, 0.17, 0.17, 0.025, PRETO, { n: 16 }); });
  if (f.estilo === 'cacamba') {
    const z0 = -L + 0.12, z1 = c0 - 0.08, m = (z0 + z1) / 2, d = z1 - z0;
    corpo.caixa(0, topo + 0.012, m, f.larg - 0.24, 0.012, d - 0.06, '#5a4a3e', { q: 0 });
    for (const s of [-1, 1]) corpo.caixa(s * (W - 0.09), topo - 0.03, m, 0.09, 0.24, d, cor, { q: 0.03, brilho: METAL });
    corpo.caixa(0, topo - 0.03, z0 + 0.03, f.larg - 0.12, 0.24, 0.07, cor, { q: 0.03, brilho: METAL });
  }
  if (c.enfeites) pecas(corpo, c.enfeites, corPintura);
  const roda = new Malha().com(rotZ(-Math.PI / 2), q => {
    q.cil(0, -0.1, 0, R * 0.94, R, 0.04, PRETO, { n: 22 }); q.cil(0, -0.06, 0, R, R, 0.13, PRETO, { n: 22 }); q.cil(0, 0.07, 0, R, R * 0.94, 0.03, PRETO, { n: 22 });
    q.cil(0, 0.085, 0, R * 0.64, R * 0.58, 0.03, CROMO, { n: 18, brilho: METAL }); q.cil(0, 0.11, 0, R * 0.2, R * 0.14, 0.03, corPintura, { n: 10, brilho: METAL });
    for (let i = 0; i < 5; i++) q.com(cadeia(rotY(i * Math.PI * 0.4), mover(R * 0.38, 0.1, 0)), k => k.cil(0, 0, 0, R * 0.09, R * 0.09, 0.02, PRETO, { n: 8 }));
  });
  return { corpo, vidro, roda };
}
// posição de cada assento; a mesma conta está em servidor/mundo.py
export const lugar = (f, i) => [i % 2 ? -0.36 : 0.36, f.cabine[1] * f.comp / 2 - 0.78 - Math.floor(i / 2) * 0.8];

const prontos = new Map();
export function malhaCarro(tela, cat, modelo, cor) {
  const k = modelo + '|' + cor;
  if (!prontos.has(k)) { const m = malhas(cat.carros[modelo], cat.pinturas[cor] || cat.pinturas[0]); prontos.set(k, { corpo: tela.malha(m.corpo), vidro: tela.malha(m.vidro), roda: tela.malha(m.roda) }); }
  return prontos.get(k);
}
export function itensCarro(tela, cat, c, dt) {
  const g = malhaCarro(tela, cat, c.modelo, c.cor), f = cat.carros[c.modelo].forma, R = raioRoda(f), L = f.comp / 2;
  c.giro = ((c.giro || 0) + (c.vel || 0) * dt / R) % (Math.PI * 2);
  c.inclina = (c.inclina || 0) + ((Math.max(-1, Math.min(1, -(c.vel - (c.velAntes ?? c.vel)) / Math.max(dt, 0.001) * 0.006))) * 0.6 - (c.inclina || 0)) * Math.min(1, dt * 6); c.velAntes = (c.velAntes ?? 0) + (c.vel - (c.velAntes ?? 0)) * Math.min(1, dt * 8);
  const treme = Math.abs(c.vel) > 0.5 ? Math.sin(performance.now() / 60 + c.id) * 0.004 : 0;
  const m = cadeia(mover(c.x, 0.02 + treme, c.z), rotY(c.rot)), corpo = cadeia(m, mover(0, 0, 0), rotX(c.inclina), rotZ((c.dir || 0) * Math.min(1, Math.abs(c.vel) / 8) * 0.05));
  const r = [{ malha: g.corpo, m: corpo }, { malha: g.vidro, m: corpo, alfa: 0.38 }];
  for (const e of [1, -1]) for (const s of [1, -1]) r.push({ malha: g.roda, m: cadeia(m, mover(s * (f.larg / 2 - 0.095), R, e * L * 0.62), e > 0 ? rotY(c.dir || 0) : rotY(0), s < 0 ? rotY(Math.PI) : rotY(0), rotX((s < 0 ? -1 : 1) * c.giro)) });
  return r;
}
