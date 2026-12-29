// Modelos originais dos móveis e da natureza. Frente do objeto = +z, centro da base = origem.
import { Malha, clarear } from './malha.js';
import { cadeia, mover, rotX, rotY, rotZ } from './mat.js';

const NOVAS = ['#8c2f2b', '#2f4a6b', '#c9b79a', '#efe6d4', '#6b4a36', '#33363a']; // só na escolha de cor do jogo
export const TECIDOS = ['#d65f43', '#3f8f86', '#e2ae3f', '#6d6fae', '#7f9f4d', '#c9718f'];
const MAD = '#a86f42', MAD2 = '#7c4d2e', MAD3 = '#cf9a63', FER = '#4a4f55', CREME = '#f4ead5', LATAO = '#d9a441';
const CROMO2 = '#b9bfc4';
const AZUL = '#5fa3b5', FOLHA = '#5f9a4c', FOLHA2 = '#7db356', BARRO = '#b85f3e', TERRA = '#5f4130';

const pes = (m, w, d, h, cor, r = 0.03) => { for (const x of [-1, 1]) for (const z of [-1, 1]) m.cil(x * w, 0, z * d, r * 0.8, r, h, cor, { n: 8 }); };

function leito(m, w, cor) {
  pes(m, w / 2 - 0.08, 0.86, 0.2, MAD2, 0.045);
  m.caixa(0, 0.16, 0, w, 0.14, 1.88, MAD);
  m.caixa(0, 0.28, 0.02, w - 0.08, 0.18, 1.78, CREME, { q: 0.05 });
  m.caixa(0, 0.31, 0.3, w - 0.02, 0.18, 1.24, cor, { q: 0.05 });
  m.caixa(0, 0.33, -0.3, w - 0.03, 0.175, 0.16, clarear(cor, 1.25), { q: 0.04 });
  m.caixa(0, 0.12, -0.92, w, 0.72, 0.08, MAD, { q: 0.03 });
  for (let i = -1; i <= 1; i++) m.cil(i * w * 0.28, 0.84, -0.92, 0.07, 0.03, 0.08, MAD3, { n: 10 });
  const n = w > 1.2 ? [-0.45, 0.45] : [0];
  for (const x of n) m.caixa(x, 0.44, -0.66, 0.62, 0.13, 0.34, '#ffffff', { q: 0.05 });
}
function assento(m, w, cor) {
  pes(m, w / 2 - 0.1, 0.3, 0.16, MAD2, 0.035);
  m.caixa(0, 0.14, 0, w - 0.06, 0.16, 0.8, clarear(cor, 0.85), { q: 0.04 });
  m.caixa(0, 0.24, -0.32, w - 0.06, 0.62, 0.2, cor, { q: 0.07 });
  for (const s of [-1, 1]) m.caixa(s * (w / 2 - 0.1), 0.2, 0.02, 0.16, 0.42, 0.78, cor, { q: 0.06 });
  const k = w > 1.2 ? 2 : 1, l = (w - 0.4) / k;
  for (let i = 0; i < k; i++) m.caixa((i - (k - 1) / 2) * l, 0.28, 0.08, l - 0.02, 0.17, 0.6, clarear(cor, 1.12), { q: 0.05 });
}
function violao(m) {
  m.cil(0, 0, 0, 0.17, 0.17, 0.08, '#c8813f', { n: 16 });
  m.cil(0, 0, -0.22, 0.13, 0.13, 0.08, '#c8813f', { n: 16 });
  m.cil(0, 0.075, -0.06, 0.05, 0.05, 0.012, '#3b2418', { n: 12 });
  m.caixa(0, 0.06, -0.55, 0.05, 0.035, 0.62, MAD2, { q: 0.008 });
  m.caixa(0, 0.05, -0.9, 0.09, 0.035, 0.13, MAD2, { q: 0.01 });
}
export const malhaViolao = () => { const m = new Malha(); violao(m); return m; };
export const malhaLivro = () => { const m = new Malha();
  for (const s of [-1, 1]) m.com(cadeia(rotZ(s * 0.25)), q => { q.caixa(s * 0.09, 0, 0, 0.18, 0.02, 0.24, '#fff8e8', { q: 0.004 }); q.caixa(s * 0.095, -0.012, 0, 0.19, 0.012, 0.26, '#b5483a', { q: 0 }); });
  return m; };

// copa de árvore: gomos de folhas com cor variada e algumas flores ou frutos por fora
function copa(m, b, cores, fruta, n, r0 = 0.06) {
  const az = k => { const v = Math.sin(k * 91.7 + 3.1) * 4375.5; return v - Math.floor(v); };
  b.forEach(([x, y, z, r, h], i) => {
    const cor = cores[i % cores.length]; m.esf(x, y, z, r * 0.93, h * 0.93, r * 0.93, clarear(cor, 0.8), { n: 10, brilho: -3 });
    const q = Math.round(30 + r * 95);                       // tufos de folhas por cima do gomo
    for (let k = 0; k < q; k++) { const u = 1 - (k + 0.5) / q * 1.75, f = k * 2.39996 + i, s = Math.sqrt(1 - u * u), n = [Math.cos(f) * s, u, Math.sin(f) * s], g = [-Math.sin(f), 0, Math.cos(f)], c = [n[1] * g[2], n[2] * g[0] - n[0] * g[2], -n[1] * g[0]];
      const t = (0.1 + az(k + i * 50) * 0.075) * (0.55 + r * 0.6), a = az(k * 3 + i) * 6.28, e = [0, 1, 2].map(w => g[w] * Math.cos(a) + c[w] * Math.sin(a)), d = [0, 1, 2].map(w => c[w] * Math.cos(a) - g[w] * Math.sin(a)), o = [x + n[0] * r * 0.97, y + n[1] * h * 0.97, z + n[2] * r * 0.97];
      const P = (A, B, C) => o.map((v, w) => v + e[w] * A * t + d[w] * B * t + n[w] * C * t), tom = clarear(cor, 0.86 + az(k * 7 + i) * 0.3 + u * 0.08);
      m.tri(P(-1, 0, -0.1), P(0, -0.75, 0.35), P(1.1, 0, 0.25), tom, n, n, n, -3); m.tri(P(-1, 0, -0.1), P(1.1, 0, 0.25), P(0, 0.75, 0.35), tom, n, n, n, -3); }
  });
  for (let i = 0; i < n; i++) { const a = i * 2.4, [x, y, z, r, h] = b[i % b.length], t = 0.5 + (i * 7 % 5) * 0.22; m.esf(x + Math.cos(a) * r * Math.sin(t + 0.6), y + h * Math.cos(t + 0.6), z + Math.sin(a) * r * Math.sin(t + 0.6), r0, r0 * 0.95, r0, fruta, { n: 6, brilho: -3 }); }
}
// peças descritas em dados, usadas pelos mods
export function pecas(m, lista, cor) {
  const cores = { $cor: cor, $cor_clara: clarear(cor, 1.2), $cor_escura: clarear(cor, 0.75) }, g = Math.PI / 180;
  for (const p of lista) m.com(cadeia(mover(...p.em), rotY(p.gira[1] * g), rotX(p.gira[0] * g), rotZ(p.gira[2] * g)), q => {
    const c = cores[p.cor] || p.cor, o = { n: p.lados, brilho: p.brilho };
    if (p.forma === 'caixa') q.caixa(0, 0, 0, ...p.tam, c, { q: p.quina, brilho: p.brilho }); else if (p.forma === 'cilindro') q.cil(0, 0, 0, p.raio[0], p.raio[1], p.alt, c, o); else q.esf(0, 0, 0, ...p.raio, c, o);
  });
}

const M = {
  cama: (m, c) => leito(m, 0.94, c),
  cama_casal: (m, c) => leito(m, 1.88, c),
  sofa: (m, c) => assento(m, 1.94, c),
  poltrona: (m, c) => assento(m, 0.94, c),
  cadeira(m, c) {
    pes(m, 0.18, 0.18, 0.44, MAD, 0.026);
    m.caixa(0, 0.42, 0, 0.46, 0.06, 0.46, c, { q: 0.02 });
    for (const s of [-1, 1]) m.cil(s * 0.18, 0.46, -0.2, 0.024, 0.02, 0.48, MAD, { n: 8 });
    for (const y of [0.6, 0.78]) m.caixa(0, y, -0.2, 0.36, 0.09, 0.03, MAD3, { q: 0.012 });
  },
  geladeira(m, c) {
    m.caixa(0, 0.06, -0.02, 0.78, 1.7, 0.74, CREME, { q: 0.09 });
    m.caixa(0, 0.14, 0.34, 0.72, 1.06, 0.07, c, { q: 0.03 }); m.caixa(0, 1.24, 0.34, 0.72, 0.46, 0.07, c, { q: 0.03 });
    m.caixa(-0.27, 0.8, 0.4, 0.04, 0.3, 0.04, LATAO); m.caixa(-0.27, 1.32, 0.4, 0.04, 0.2, 0.04, LATAO);
    pes(m, 0.3, 0.28, 0.08, FER, 0.04);
  },
  fogao(m) {
    m.caixa(0, 0, 0, 0.92, 0.82, 0.86, '#c98a68', { q: 0.03 });
    m.caixa(0, 0.8, 0, 0.96, 0.07, 0.9, FER, { q: 0.015 });
    m.caixa(0, 0.2, 0.42, 0.44, 0.34, 0.04, '#2e2622'); m.caixa(0, 0.23, 0.435, 0.34, 0.16, 0.03, '#ff8a3a', { brilho: 2 });
    m.cil(-0.22, 0.86, 0.12, 0.16, 0.18, 0.14, '#8f3f2f', { n: 14 }); m.cil(0.24, 0.86, 0.14, 0.13, 0.13, 0.05, '#2c2c2e', { n: 14 });
    m.cil(0.26, 0.86, -0.28, 0.08, 0.08, 1.5, FER, { n: 10 });
  },
  bancada_cozinha(m, c) {
    m.caixa(0, 0.05, 0, 0.98, 0.8, 0.8, c, { q: 0.015 }); m.caixa(0, 0.85, 0.02, 1, 0.07, 0.88, '#e8e0d0', { q: 0.015 });
    for (const s of [-1, 1]) { m.caixa(s * 0.24, 0.14, 0.41, 0.42, 0.62, 0.03, clarear(c, 1.15)); m.esf(s * 0.07, 0.5, 0.44, 0.025, 0.025, 0.025, LATAO, { n: 8 }); }
    m.cil(0.28, 0.92, -0.18, 0.07, 0.09, 0.2, CREME, { n: 12 }); m.caixa(-0.2, 0.92, 0, 0.36, 0.03, 0.24, MAD3);
  },
  mesa(m) {
    pes(m, 0.82, 0.32, 0.72, MAD, 0.045); m.caixa(0, 0.7, 0, 1.86, 0.07, 0.86, MAD3, { q: 0.025 });
    m.caixa(0, 0.771, 0, 0.5, 0.008, 0.8, '#e6d2a8', { q: 0 });
    m.cil(0, 0.78, 0, 0.09, 0.19, 0.09, BARRO, { n: 14 });
    for (const [x, z] of [[-0.06, 0.03], [0.07, 0.02], [0, -0.07]]) m.esf(x, 0.89, z, 0.065, 0.06, 0.065, '#d8432f', { n: 10 });
  },
  chuveiro(m) {
    m.caixa(0, 0, 0, 0.96, 0.08, 0.96, '#eef2ee', { q: 0.03 }); m.caixa(0, 0.08, -0.45, 0.94, 1.95, 0.05, AZUL);
    for (let i = 0; i < 4; i++) for (let j = 0; j < 7; j++) if ((i + j) % 2) m.caixa(-0.35 + i * 0.235, 0.12 + j * 0.27, -0.42, 0.21, 0.24, 0.012, '#8cc4cf', { q: 0 });
    m.cil(0.3, 0.6, -0.38, 0.02, 0.02, 1.4, LATAO, { n: 8 }); m.caixa(0.15, 1.96, -0.3, 0.34, 0.03, 0.03, LATAO); m.cil(0, 1.88, -0.22, 0.13, 0.04, 0.09, LATAO, { n: 14 });
    m.caixa(-0.46, 0.08, 0, 0.03, 1.5, 0.92, '#cfe6e8');
  },
  pia(m, c) {
    m.cil(0, 0, -0.1, 0.17, 0.1, 0.72, CREME, { n: 14 }); m.cil(0, 0.7, -0.06, 0.16, 0.33, 0.17, CREME, { n: 18 });
    m.cil(0, 0.872, -0.06, 0.25, 0.25, 0.004, '#9fd0da', { n: 18 }); m.cil(0, 0.85, -0.36, 0.025, 0.025, 0.2, LATAO, { n: 8 }); m.caixa(0, 1.03, -0.28, 0.035, 0.03, 0.18, LATAO);
    m.caixa(0, 1.2, -0.46, 0.56, 0.7, 0.04, c); m.caixa(0, 1.25, -0.435, 0.46, 0.6, 0.02, '#cfe3e6');
  },
  televisor(m, c) {
    m.caixa(0, 0.04, 0, 0.92, 0.42, 0.6, MAD, { q: 0.03 }); m.caixa(0, 0.12, 0.3, 0.8, 0.26, 0.02, MAD3);
    m.caixa(0, 0.47, -0.02, 0.8, 0.6, 0.54, c, { q: 0.08 }); m.caixa(-0.09, 0.55, 0.245, 0.52, 0.43, 0.03, '#bfe0d6', { q: 0.03, brilho: 2 });
    m.cil(0, 0, 0, 0, 0, 0.001, FER, { n: 3 });
    for (const y of [0.66, 0.84]) m.esf(0.29, y, 0.26, 0.045, 0.045, 0.03, LATAO, { n: 10 });
    for (const s of [-1, 1]) m.com(cadeia(mover(0, 1.05, 0), rotZ(s * 0.5)), q => q.cil(0, 0, 0, 0.012, 0.008, 0.38, FER, { n: 6 }));
  },
  vitrola(m, c) {
    pes(m, 0.3, 0.2, 0.42, MAD2); m.caixa(0, 0.4, 0, 0.8, 0.3, 0.6, MAD, { q: 0.03 }); m.caixa(0, 0.45, 0.3, 0.7, 0.2, 0.02, c);
    m.cil(-0.08, 0.7, 0, 0.24, 0.24, 0.025, '#26262a', { n: 20 }); m.cil(-0.08, 0.725, 0, 0.08, 0.08, 0.006, '#d8432f', { n: 14 });
    m.com(cadeia(mover(0.27, 0.74, 0.12), rotY(0.6)), q => q.caixa(-0.1, 0, 0, 0.26, 0.02, 0.025, LATAO));
    m.com(cadeia(mover(0, 0.7, -0.29), rotX(-0.35)), q => q.caixa(0, 0, 0, 0.8, 0.5, 0.04, MAD));
  },
  estante(m) {
    m.caixa(0, 0, -0.24, 1.9, 1.9, 0.04, MAD2); for (const s of [-1, 1]) m.caixa(s * 0.94, 0, -0.06, 0.06, 1.92, 0.4, MAD);
    const cs = ['#c4553d', '#3f8f86', '#e0b040', '#6d6fae', '#f0e3c5', '#7f9f4d', '#8a4f6d'];
    for (let p = 0; p < 5; p++) {
      m.caixa(0, 0.04 + p * 0.45, -0.06, 1.86, 0.05, 0.38, MAD);
      if (p < 4) { let x = -0.86, i = p * 3; while (x < 0.8) { const w = 0.05 + (i * 37 % 5) * 0.012, h = 0.26 + (i * 53 % 7) * 0.014;
        if (i % 9 !== 7) m.caixa(x + w / 2, 0.09 + p * 0.45, -0.06, w, h, 0.24, cs[i % 7], { q: 0.006 }); x += w + 0.006; i++; } }
    }
  },
  violao(m) {
    m.cil(0, 0, 0, 0.22, 0.05, 0.06, FER, { n: 12 }); m.cil(0, 0.04, -0.08, 0.018, 0.018, 0.75, FER, { n: 8 });
    m.com(cadeia(mover(0, 0.3, 0.05), rotX(Math.PI / 2 - 0.15)), q => violao(q));
  },
  cavalete(m, c) {
    for (const s of [-1, 1]) m.com(cadeia(mover(s * 0.3, 0, 0.12), rotZ(s * 0.14), rotX(-0.14)), q => q.cil(0, 0, 0, 0.022, 0.018, 1.62, MAD, { n: 8 }));
    m.com(cadeia(mover(0, 0, -0.35), rotX(0.2)), q => q.cil(0, 0, 0, 0.02, 0.016, 1.5, MAD, { n: 8 }));
    m.com(cadeia(mover(0, 0.68, 0.06), rotX(-0.14)), q => { q.caixa(0, 0, 0, 0.72, 0.04, 0.1, MAD2); q.caixa(0, 0.04, 0, 0.66, 0.72, 0.03, '#fffaf0');
      q.caixa(0, 0.08, 0.017, 0.58, 0.22, 0.006, FOLHA, { q: 0 }); q.caixa(0, 0.3, 0.017, 0.58, 0.4, 0.006, '#f0c98a', { q: 0 }); q.esf(0.12, 0.5, 0.02, 0.08, 0.08, 0.01, c); });
  },
  damas(m) {
    m.cil(0, 0, 0, 0.26, 0.08, 0.08, '#b8b2a5', { n: 14 }); m.cil(0, 0.06, 0, 0.08, 0.08, 0.6, '#b8b2a5', { n: 12 }); m.cil(0, 0.66, 0, 0.44, 0.44, 0.07, '#d2ccbd', { n: 20 });
    for (let i = 0; i < 6; i++) for (let j = 0; j < 6; j++) { const e = (i + j) % 2; m.caixa(-0.25 + i * 0.1, 0.73, -0.25 + j * 0.1, 0.1, 0.012, 0.1, e ? '#7c4d2e' : '#f0dfba', { q: 0 });
      if (e && j !== 2 && j !== 3) m.cil(-0.25 + i * 0.1, 0.742, -0.25 + j * 0.1, 0.036, 0.036, 0.02, j < 2 ? '#2d2a29' : '#d8432f', { n: 10 }); }
  },
  canteiro(m, c, e) {
    for (const s of [-1, 1]) { m.caixa(s * 0.45, 0, 0, 0.08, 0.2, 0.96, MAD); m.caixa(0, 0, s * 0.45, 0.96, 0.2, 0.08, MAD); }
    m.caixa(0, 0, 0, 0.86, 0.15, 0.86, e === 'regado' ? '#463025' : TERRA);
    if (e && e !== 'vazio') for (const x of [-0.24, 0.02, 0.26]) for (const z of [-0.22, 0.2]) {
      const h = e === 'maduro' ? 0.5 : 0.18; m.cil(x, 0.15, z, 0.014, 0.01, h, e === 'maduro' ? '#a5523c' : FOLHA2, { n: 6 });
      for (let k = 0; k < 5; k++) m.com(cadeia(mover(x, 0.15 + h, z), rotY(k * 1.256 + x), rotZ(0.35)), q => q.esf(h * 0.24, 0, 0, h * 0.26, 0.012, h * 0.08, k % 2 ? FOLHA : FOLHA2, { n: 6 }));
    }
  },
  arvore(m) {
    m.cil(0, 0, 0, 0.17, 0.1, 1.35, '#8a6146', { n: 9 }); for (let i = 0; i < 4; i++) m.com(cadeia(rotY(i * 1.6), mover(0.1, 0, 0), rotZ(0.9)), q => q.cil(0, -0.05, 0, 0.07, 0.03, 0.22, '#8a6146', { n: 6 }));
    m.com(cadeia(mover(0, 1.0, 0), rotZ(0.6)), q => q.cil(0, 0, 0, 0.06, 0.03, 0.8, '#8a6146', { n: 7 }));
    m.com(cadeia(mover(0, 1.1, 0), rotZ(-0.55), rotX(0.3)), q => q.cil(0, 0, 0, 0.06, 0.03, 0.8, '#8a6146', { n: 7 }));
    copa(m, [[0, 2.42, 0, 0.9, 0.74], [-0.6, 1.9, 0.2, 0.62, 0.5], [0.6, 2.0, -0.12, 0.66, 0.54], [0.12, 1.86, 0.6, 0.6, 0.46], [0, 2.0, -0.6, 0.62, 0.5], [-0.42, 2.35, -0.3, 0.5, 0.42], [0.42, 2.45, 0.32, 0.5, 0.42]], [FOLHA, FOLHA2, '#6aa84f'], '#d8432f', 18);
  },
  ipe(m) {
    m.cil(0, 0, 0, 0.16, 0.09, 1.8, '#75604f', { n: 9 });
    for (const [a, g] of [[0, 0.6], [2.1, 0.7], [4.2, 0.55]]) m.com(cadeia(mover(0, 1.4, 0), rotY(a), rotZ(-g)), q => q.cil(0, 0, 0, 0.06, 0.025, 1.0, '#75604f', { n: 7 }));
    copa(m, [[0, 3.1, 0, 0.8, 0.62], [0.7, 2.65, 0.1, 0.62, 0.46], [-0.6, 2.7, 0.35, 0.6, 0.46], [-0.3, 2.75, -0.62, 0.62, 0.46], [0.35, 2.8, 0.6, 0.52, 0.4], [0.4, 3.2, -0.45, 0.48, 0.38]], ['#f0bf2f', '#f7d14f', '#e6ab22'], '#fff0a0', 10);
    for (let i = 0; i < 12; i++) m.esf(Math.cos(i * 2.4) * (0.3 + i * 0.05), 0.02, Math.sin(i * 2.4) * (0.3 + i * 0.05), 0.045, 0.015, 0.045, '#f2c637', { n: 5 });
  },
  palmeira(m) {
    for (let i = 0; i < 9; i++) m.cil(Math.sin(i * 0.22) * 0.12, i * 0.42, 0, 0.13 - i * 0.004, 0.105 - i * 0.004, 0.44, i % 2 ? '#a08a6e' : '#93795e', { n: 9 });
    const x = Math.sin(1.98) * 0.12, y = 3.85; m.esf(x, y, 0, 0.17, 0.2, 0.17, '#7d9a4c', { n: 8 });
    for (let k = 0; k < 11; k++) { const a = k * 0.571, sobe = 0.55 - (k % 3) * 0.28; let p = [x, y + 0.1, 0], g = sobe;
      for (let i = 0; i < 5; i++) { const l = 0.36, q = [p[0] + Math.cos(a) * Math.cos(g) * l, p[1] + Math.sin(g) * l, p[2] + Math.sin(a) * Math.cos(g) * l], w = [0.1, 0.17, 0.17, 0.13, 0.07, 0.01], n = [-Math.sin(a), 0, Math.cos(a)];
        for (const s of [-1, 1]) for (const lado of [9, -9]) m.face([p, q, q.map((v, c) => v + n[c] * s * w[i + 1] - (c === 1 ? w[i + 1] * 0.5 : 0)), p.map((v, c) => v + n[c] * s * w[i] - (c === 1 ? w[i] * 0.5 : 0))], [p[0], p[1] + lado, p[2]], k % 2 ? '#5f9a4c' : '#74ab55', -3);
        p = q; g -= 0.36; } }
    for (let i = 0; i < 4; i++) m.esf(x + Math.cos(i * 1.57) * 0.16, y - 0.12, Math.sin(i * 1.57) * 0.16, 0.085, 0.1, 0.085, '#9a6a35', { n: 8 });
  },
  arbusto(m) {
    copa(m, [[0, 0.3, 0, 0.38, 0.34], [-0.2, 0.22, 0.14, 0.26, 0.24], [0.22, 0.24, -0.1, 0.27, 0.26]], [FOLHA, FOLHA2], '#ffffff', 9, 0.042);
  },
  cerca(m) { m.caixa(0, 0, 0, 0.98, 0.16, 0.5, '#6b4a30', { q: 0.02 }); copa(m, [[-0.27, 0.5, 0, 0.3, 0.4], [0, 0.52, 0.03, 0.3, 0.41], [0.27, 0.5, -0.02, 0.3, 0.4]], [FOLHA, '#558c44'], '#f3d36b', 5, 0.035); },
  planta_grande(m, c) {
    m.cil(0, 0, 0, 0.2, 0.28, 0.42, c, { n: 16 }); m.cil(0, 0.4, 0, 0.25, 0.25, 0.012, TERRA, { n: 14 });
    for (let i = 0; i < 8; i++) m.com(cadeia(mover(0, 0.4, 0), rotY(i * 2.4), rotZ(-0.25 - (i % 3) * 0.22)), q => { const h = 0.5 + (i % 4) * 0.13; q.cil(0, 0, 0, 0.012, 0.01, h, '#4f8a44', { n: 5 }); q.com(cadeia(mover(0.06, h, 0), rotZ(-0.9)), k => { k.esf(0, 0.12, 0, 0.17, 0.2, 0.012, i % 2 ? '#3f7f42' : FOLHA, { n: 10, brilho: -3 }); }); });
  },
  rede(m, c) {
    for (const s of [-1, 1]) { m.cil(s * 0.9, 0, 0, 0.05, 0.04, 1.25, MAD2, { n: 8 }); m.caixa(s * 0.9, 0, 0, 0.12, 0.05, 0.6, MAD2); }
    const A = []; for (let i = 0; i <= 14; i++) { const t = -1 + i / 7, y = 0.4 + t * t * 0.68, w = 0.36 * (1 - t ** 4) + 0.03; A.push([[t * 0.88, y + 0.1 * (1 - t * t), -w], [t * 0.88, y, 0], [t * 0.88, y + 0.1 * (1 - t * t), w], [t * 0.88, y - 0.03, 0]]); }
    for (let i = 0; i < 14; i++) for (const [a, b] of [[0, 1], [1, 2]]) for (const l of [9, -9]) m.face([A[i][a], A[i + 1][a], A[i + 1][b], A[i][b]], [0, l, 0], i % 4 < 2 ? c : CREME, 0);
  },
  comoda(m, c) { pes(m, 0.36, 0.28, 0.12, MAD2); m.caixa(0, 0.1, 0, 0.94, 0.78, 0.74, MAD, { q: 0.02 }); for (let i = 0; i < 3; i++) { m.caixa(0, 0.15 + i * 0.24, 0.37, 0.84, 0.2, 0.03, clarear(c, 1.05)); m.esf(0, 0.25 + i * 0.24, 0.4, 0.03, 0.03, 0.03, LATAO, { n: 8 }); } m.cil(0.25, 0.88, 0, 0.06, 0.08, 0.14, BARRO, { n: 10 }); m.caixa(-0.2, 0.88, -0.05, 0.26, 0.03, 0.2, CREME); },
  guarda_roupa(m, c) { m.caixa(0, 0.06, -0.08, 1.9, 1.86, 0.74, MAD, { q: 0.03 }); m.caixa(0, 1.9, -0.08, 1.98, 0.08, 0.82, MAD2, { q: 0.02 }); for (const x of [-0.62, 0, 0.62]) { m.caixa(x, 0.14, 0.29, 0.58, 1.7, 0.03, x ? clarear(c, 1.08) : '#cfe3e6', { q: 0.012, brilho: x ? 0 : -4 }); m.esf(x + (x > 0 ? -0.22 : 0.22), 0.95, 0.32, 0.025, 0.05, 0.02, LATAO, { n: 8 }); } },
  mesinha(m, c) { pes(m, 0.34, 0.34, 0.36, MAD2); m.cil(0, 0.35, 0, 0.47, 0.47, 0.05, MAD3, { n: 24 }); m.caixa(-0.12, 0.4, 0.05, 0.24, 0.03, 0.18, c); m.cil(0.18, 0.4, -0.08, 0.05, 0.06, 0.08, CREME, { n: 10 }); },
  piano(m) {
    m.caixa(0, 0, -0.2, 1.86, 1.28, 0.42, '#4a2c20', { q: 0.03, brilho: -4 }); m.caixa(0, 0.62, 0.12, 1.86, 0.14, 0.34, '#4a2c20', { q: 0.03, brilho: -4 }); for (const s of [-1, 1]) m.caixa(s * 0.86, 0, 0.18, 0.1, 0.64, 0.14, '#4a2c20');
    m.caixa(0, 0.76, 0.17, 1.66, 0.025, 0.2, '#fbf7ec', { q: 0.004 }); for (let i = 0; i < 24; i++) if (![2, 6].includes(i % 7)) m.caixa(-0.77 + i * 0.067, 0.785, 0.13, 0.034, 0.022, 0.12, '#1c1a1a', { q: 0.004 });
    m.caixa(0, 0.95, 0.03, 0.6, 0.3, 0.03, '#fffaf0', { q: 0.004 }); m.caixa(0, 1.28, -0.2, 0.3, 0.02, 0.2, '#c4553d');
  },
  escrivaninha(m, c) {
    pes(m, 0.84, 0.34, 0.72, MAD2, 0.04); m.caixa(0, 0.7, 0, 1.88, 0.07, 0.86, MAD3, { q: 0.02 }); m.caixa(0.6, 0.35, 0, 0.5, 0.36, 0.74, MAD);
    m.caixa(-0.1, 0.77, 0.02, 0.42, 0.12, 0.34, c, { q: 0.04 }); m.caixa(-0.1, 0.87, -0.1, 0.5, 0.06, 0.08, FER); m.caixa(-0.1, 0.9, -0.1, 0.3, 0.26, 0.01, '#fffaf0', { q: 0 }); for (let i = 0; i < 3; i++) for (let k = 0; k < 7; k++) m.cil(-0.25 + k * 0.05, 0.89, 0.06 + i * 0.045, 0.016, 0.016, 0.012, CREME, { n: 6 });
    m.caixa(0.45, 0.77, -0.15, 0.24, 0.16, 0.3, '#fffaf0'); m.cil(-0.72, 0.77, -0.2, 0.1, 0.1, 0.03, LATAO, { n: 12 }); m.cil(-0.72, 0.8, -0.2, 0.015, 0.015, 0.3, LATAO, { n: 6 }); m.cil(-0.72, 1.06, -0.2, 0.15, 0.08, 0.14, '#3f8f86', { n: 14, brilho: 1 });
  },
  espelho(m, c) { m.com(cadeia(mover(0, 0.04, -0.1), rotX(-0.09)), q => { q.caixa(0, 0, 0, 0.66, 1.7, 0.06, c, { q: 0.03 }); q.caixa(0, 0.07, 0.03, 0.54, 1.56, 0.02, '#cfe3e6', { q: 0.004, brilho: -4 }); }); for (const s of [-1, 1]) m.com(cadeia(mover(s * 0.24, 0, -0.38), rotX(0.24)), q => q.cil(0, 0, 0, 0.022, 0.02, 1.1, MAD, { n: 7 })); },
  bancada_casa(m, c) { pes(m, 0.84, 0.32, 0.8, MAD2, 0.05); m.caixa(0, 0.78, 0, 1.9, 0.09, 0.84, MAD, { q: 0.02 }); m.caixa(0, 0.86, -0.4, 1.8, 0.62, 0.03, clarear(c, 0.8)); for (let i = 0; i < 5; i++) { m.caixa(-0.7 + i * 0.32, 1.02, -0.37, 0.04, 0.3, 0.03, i % 2 ? MAD3 : '#d8432f'); m.caixa(-0.7 + i * 0.32, 1.3, -0.37, 0.12, 0.06, 0.04, FER, { brilho: -4 }); } m.caixa(0.5, 0.87, 0.1, 0.3, 0.16, 0.2, FER, { brilho: -4 }); m.cil(-0.4, 0.87, 0.08, 0.16, 0.16, 0.05, MAD3, { n: 12 }); },
  saco(m, c) { m.caixa(0, 0, -0.3, 0.8, 0.06, 0.3, FER); m.cil(0, 0, -0.38, 0.045, 0.045, 2.05, FER, { n: 8 }); m.caixa(0, 2.02, -0.16, 0.06, 0.06, 0.5, FER); m.cil(0, 1.68, 0.05, 0.012, 0.012, 0.36, CROMO2, { n: 5 }); m.cil(0, 0.68, 0.05, 0.19, 0.2, 1.0, c, { n: 18 }); for (const y of [0.78, 1.5]) m.cil(0, y, 0.05, 0.204, 0.204, 0.07, CREME, { n: 18 }); },
  pebolim(m, c) { pes(m, 0.72, 0.28, 0.7, MAD2, 0.05); m.caixa(0, 0.62, 0, 1.6, 0.24, 0.8, c, { q: 0.03 }); m.caixa(0, 0.855, 0, 1.44, 0.01, 0.64, '#4f9a55', { q: 0 }); m.caixa(0, 0.862, 0, 0.015, 0.004, 0.64, '#ffffff', { q: 0 }); for (let i = 0; i < 6; i++) { const x = -0.6 + i * 0.24; m.com(cadeia(mover(x, 0.94, 0), rotX(Math.PI / 2)), q => q.cil(0, -0.55, 0, 0.012, 0.012, 1.1, CROMO2, { n: 6 })); for (const z of [-0.2, 0, 0.2]) m.caixa(x, 0.87, z, 0.04, 0.12, 0.05, i % 2 ? '#d8432f' : '#2f6f9a', { q: 0.012 }); } },
  aquario(m, c) { m.caixa(0, 0, 0, 0.86, 0.62, 0.56, MAD, { q: 0.02 }); m.caixa(0, 0.62, 0, 0.9, 0.04, 0.6, MAD2); m.caixa(0, 0.66, 0, 0.8, 0.06, 0.5, '#e0c48a'); m.caixa(0, 0.72, 0, 0.8, 0.44, 0.5, '#7fc3d0', { q: 0.01, brilho: 1 }); for (const [x, y, k] of [[-0.2, 0.9, '#f08a3a'], [0.12, 1.02, '#f3d36b'], [0.2, 0.82, c]]) { m.esf(x, y, 0.255, 0.05, 0.03, 0.01, k, { n: 8 }); m.esf(x - 0.055, y, 0.255, 0.02, 0.03, 0.008, k, { n: 5 }); } for (const x of [-0.32, 0.32]) m.esf(x, 0.86, 0.252, 0.025, 0.13, 0.008, FOLHA, { n: 6 }); m.caixa(0, 1.16, 0, 0.84, 0.06, 0.54, MAD2); },
  radio(m, c) { pes(m, 0.24, 0.16, 0.56, MAD2); m.caixa(0, 0.54, 0, 0.66, 0.04, 0.5, MAD); m.caixa(0, 0.58, 0, 0.54, 0.34, 0.24, c, { q: 0.07 }); m.cil(0, 0, 0, 0, 0, 0.001, FER, { n: 3 }); m.com(cadeia(mover(-0.11, 0.75, 0.12), rotX(Math.PI / 2)), q => { q.cil(0, 0, 0, 0.11, 0.11, 0.015, CREME, { n: 16 }); q.cil(0, 0.015, 0, 0.08, 0.08, 0.006, '#4a4034', { n: 14 }); }); m.caixa(0.13, 0.78, 0.12, 0.16, 0.06, 0.012, '#ffe3a0', { brilho: 1 }); for (const x of [0.08, 0.18]) m.esf(x, 0.69, 0.125, 0.025, 0.025, 0.015, LATAO, { n: 8 }); },
  forno(m) { m.caixa(0, 0, 0, 0.94, 0.6, 0.9, '#b7a58c', { q: 0.03 }); m.esf(0, 0.6, -0.02, 0.46, 0.56, 0.44, '#c98a68', { n: 18, corte: 0 }); m.esf(0, 0.68, 0.36, 0.19, 0.2, 0.1, '#241a16', { n: 14 }); m.esf(0, 0.64, 0.41, 0.13, 0.09, 0.07, '#ff8a3a', { n: 10, brilho: 2 }); m.cil(0.1, 1.05, -0.12, 0.08, 0.07, 0.4, '#a8714f', { n: 10 }); m.caixa(0, 0.1, 0.44, 0.5, 0.34, 0.03, '#2e2622'); for (let i = 0; i < 3; i++) m.com(cadeia(mover(-0.14 + i * 0.14, 0.17, 0.4), rotX(Math.PI / 2)), q => q.cil(0, 0, 0, 0.055, 0.055, 0.08, MAD, { n: 8 })); },
  mesa_som(m) {
    pes(m, 0.86, 0.32, 0.72, FER); m.caixa(0, 0.7, 0, 1.9, 0.06, 0.86, MAD3); m.com(cadeia(mover(0, 0.76, 0.05), rotX(0.16)), q => { q.caixa(0, 0, 0, 1.2, 0.1, 0.56, '#39424f', { q: 0.02 }); for (let i = 0; i < 9; i++) { q.caixa(-0.5 + i * 0.125, 0.1, 0.12, 0.012, 0.006, 0.24, '#15181c', { q: 0 }); q.caixa(-0.5 + i * 0.125, 0.1, 0.04 + (i * 37 % 5) * 0.035, 0.04, 0.025, 0.03, ['#d8432f', '#f4ead5', '#e0b040'][i % 3], { q: 0.004 }); q.cil(-0.5 + i * 0.125, 0.1, -0.15, 0.02, 0.018, 0.025, LATAO, { n: 8 }); } });
    m.cil(-0.75, 0.76, 0.1, 0.08, 0.08, 0.02, FER, { n: 10 }); m.com(cadeia(mover(-0.75, 0.78, 0.1), rotZ(-0.35)), q => { q.cil(0, 0, 0, 0.012, 0.012, 0.42, FER, { n: 6 }); q.esf(0, 0.46, 0, 0.05, 0.07, 0.05, '#26262a', { n: 10 }); }); m.caixa(0.72, 0.76, -0.22, 0.26, 0.4, 0.24, '#26262a'); m.com(cadeia(mover(0.72, 0.96, -0.1), rotX(Math.PI / 2)), q => q.cil(0, 0, 0, 0.09, 0.09, 0.012, '#8a8f96', { n: 14 }));
    m.caixa(0, 1.08, -0.38, 0.56, 0.2, 0.04, '#c22a22', { q: 0.02, brilho: 2 });
  },
  maca(m) { pes(m, 0.36, 0.8, 0.5, CROMO2, 0.03); m.caixa(0, 0.48, 0, 0.88, 0.1, 1.86, '#eef2ee', { q: 0.03 }); m.caixa(0, 0.57, 0.12, 0.84, 0.12, 1.6, '#8cc4cf', { q: 0.05 }); m.com(cadeia(mover(0, 0.62, -0.62), rotX(-0.3)), q => q.caixa(0, 0, 0, 0.6, 0.12, 0.42, '#ffffff', { q: 0.05 })); m.cil(0.42, 0, -0.9, 0.02, 0.02, 1.7, CROMO2, { n: 6 }); m.caixa(0.42, 1.42, -0.9, 0.18, 0.26, 0.08, '#cfe6e8', { brilho: -4 }); },
  mesa_consulta(m) { m.caixa(0, 0, -0.05, 1.8, 0.74, 0.64, '#dfe8e4', { q: 0.03 }); m.caixa(0, 0.74, 0, 1.94, 0.06, 0.86, '#ffffff', { q: 0.02 }); m.caixa(0.45, 0.8, -0.05, 0.3, 0.02, 0.4, '#fff8e8'); m.cil(-0.6, 0.8, 0, 0.08, 0.08, 0.02, FER, { n: 10 }); m.cil(-0.6, 0.82, -0.05, 0.02, 0.02, 0.24, FER, { n: 6 }); m.com(cadeia(mover(-0.6, 1.02, -0.06), rotX(0.6)), q => q.cil(0, -0.08, 0, 0.035, 0.028, 0.2, '#e8e0d0', { n: 10 })); m.caixa(0, 0.32, 0.29, 0.34, 0.1, 0.02, '#3f8f86'); m.caixa(0, 0.2, 0.29, 0.1, 0.34, 0.02, '#3f8f86'); },
  palco(m) {
    m.caixa(0, 0, 0, 3.96, 0.26, 1.96, MAD2, { q: 0.02 }); for (let i = 0; i < 10; i++) m.caixa(-1.76 + i * 0.391, 0.26, 0, 0.38, 0.02, 1.92, i % 2 ? MAD : MAD3, { q: 0 });
    for (const s of [-1, 1]) { for (let i = 0; i < 4; i++) m.cil(s * (1.86 - i * 0.15), 0.28, -0.86 + (i % 2) * 0.05, 0.1, 0.08, 2.4, i % 2 ? '#a92f2a' : '#c43d34', { n: 8 }); m.caixa(s * 1.72, 0.28, 0.7, 0.3, 0.5, 0.3, '#26262a'); }
    m.caixa(0, 0.28, -0.94, 3.9, 2.5, 0.05, '#3c4a72'); for (let i = 0; i < 9; i++) m.esf(-1.6 + i * 0.4, 2.62 - Math.abs(i - 4) * 0.02, -0.8, 0.2, 0.24, 0.08, i % 2 ? '#c43d34' : '#e0b040', { n: 10 }); m.esf(0.7, 1.9, -0.9, 0.3, 0.3, 0.02, '#ffe9a8', { n: 18, brilho: 1 });
    m.cil(0, 0.28, 0.3, 0.14, 0.12, 0.03, FER, { n: 12 }); m.cil(0, 0.3, 0.3, 0.014, 0.014, 1.05, FER, { n: 6 }); m.esf(0, 1.4, 0.32, 0.05, 0.07, 0.05, '#26262a', { n: 10 }); for (let i = 0; i < 6; i++) m.esf(-1.5 + i * 0.6, 0.3, 0.9, 0.07, 0.07, 0.07, '#ffe3a0', { n: 8, brilho: 1 });
  },
  prancheta(m) { pes(m, 0.32, 0.26, 0.8, MAD2, 0.03); m.com(cadeia(mover(0, 0.86, 0), rotX(0.42)), q => { q.caixa(0, 0, 0, 0.92, 0.05, 0.72, MAD3); q.caixa(0, 0.05, 0, 0.7, 0.008, 0.52, '#fffaf0', { q: 0 }); q.caixa(-0.12, 0.058, 0.05, 0.3, 0.006, 0.2, '#e0866a', { q: 0 }); q.cil(0.16, 0.056, -0.1, 0.09, 0.09, 0.008, '#e0b040', { n: 14 }); q.caixa(0.05, 0.058, 0.17, 0.5, 0.006, 0.05, '#3f8f86', { q: 0 }); }); m.cil(0.36, 0.95, -0.3, 0.05, 0.05, 0.14, BARRO, { n: 10 }); },
  banca(m, c) {
    m.caixa(0, 0, 0, 1.86, 0.72, 0.7, MAD, { q: 0.02 }); m.com(cadeia(mover(0, 0.76, 0.05), rotX(0.22)), q => { q.caixa(0, 0, 0, 1.92, 0.05, 0.84, MAD3); const k = ['#d8432f', '#f08a3a', '#e9c25b', '#7fb050', '#8a4f8d', '#f3d36b']; for (let a = 0; a < 6; a++) for (let b = 0; b < 3; b++) for (let e = 0; e < 2; e++) q.esf(-0.8 + a * 0.32 + e * 0.13 - 0.03, 0.1, -0.26 + b * 0.25, 0.075, 0.07, 0.075, k[(a + (b > 1 ? 2 : 0)) % 6], { n: 8 }); });
    for (const s of [-1, 1]) for (const z of [-0.4, 0.4]) m.cil(s * 0.92, 0, z, 0.03, 0.03, z > 0 ? 1.9 : 2.2, MAD2, { n: 7 }); for (let i = 0; i < 6; i++) m.com(cadeia(mover(-0.84 + i * 0.336, 2.06, 0.05), rotX(0.3)), q => { q.caixa(0, 0, 0, 0.336, 0.03, 1.2, i % 2 ? CREME : c, { q: 0 }); q.com(mover(0, -0.07, 0.6), w => w.cil(0, 0, 0, 0.165, 0.165, 0.09, i % 2 ? CREME : c, { n: 12 })); });
  },
  bomba(m) { m.caixa(0, 0, 0, 0.8, 0.14, 0.7, '#b8b2a5'); m.caixa(0, 0.14, 0, 0.58, 1.3, 0.42, '#3f8f86', { q: 0.07, brilho: -4 }); m.caixa(0, 0.98, 0.21, 0.42, 0.28, 0.02, '#fff3cf', { brilho: 1 }); m.caixa(0, 0.4, 0.21, 0.4, 0.44, 0.02, CREME); m.cil(0, 1.44, 0, 0.09, 0.09, 0.08, CROMO2, { n: 12 }); m.esf(0, 1.68, 0, 0.19, 0.19, 0.08, '#e0b040', { n: 18, brilho: 1 }); m.cil(0.36, 0.5, 0.05, 0.03, 0.03, 0.62, '#26282b', { n: 8 }); m.caixa(0.36, 1.08, 0.08, 0.08, 0.1, 0.2, '#c43d34', { q: 0.02 }); },
  elevador(m) { for (const s of [-1, 1]) { m.caixa(s * 0.88, 0, -0.6, 0.18, 2.3, 0.3, '#e0b040', { q: 0.02 }); m.caixa(s * 0.5, 0.95, 0, 0.18, 0.1, 3.0, FER, { q: 0.02 }); m.caixa(s * 0.74, 0.9, -0.6, 0.3, 0.14, 0.2, FER); } m.caixa(0, 0, 0, 1.6, 0.02, 3.7, '#5b5f63', { q: 0 }); for (const s of [-1, 1]) m.caixa(s * 0.74, 0.02, 0.3, 0.08, 0.01, 3, '#e0b040', { q: 0 }); m.caixa(0, 2.26, -0.6, 1.94, 0.1, 0.2, '#e0b040'); m.caixa(0.5, 0, 1.5, 0.4, 0.5, 0.36, '#c43d34', { q: 0.03 }); for (let i = 0; i < 3; i++) m.caixa(0.5, 0.08 + i * 0.14, 1.69, 0.34, 0.1, 0.01, '#8f2a22'); },
  vitrine(m) { m.cil(0, 0, 0, 0.98, 0.94, 0.08, '#d8d2c2', { n: 36 }); m.com(null, () => { m.caixa(0, 0, 0, 1.94, 0.06, 3.9, '#cfc7b4', { q: 0.03 }); m.caixa(0, 0.06, 0, 1.8, 0.012, 3.7, '#e8e0d0', { q: 0 }); }); },
  lago(m) {
    const N = 44, b = (k, y) => Array.from({ length: N }, (_, i) => { const a = i / N * Math.PI * 2, r = k * (1 + 0.07 * Math.sin(a * 3 + 1) + 0.05 * Math.sin(a * 5)); return [Math.cos(a) * 3.75 * r, y, Math.sin(a) * 2.7 * r]; });
    const A = b(1.03, 0.012), B = b(0.93, 0.1), C = b(0.88, 0.05);
    for (let i = 0; i < N; i++) { const j = (i + 1) % N; m.face([A[i], A[j], B[j], B[i]], [0, -9, 0], '#d9c494', 0); m.face([B[i], B[j], C[j], C[i]], [0, -9, 0], '#c4ac79', 0); m.tri([0, 0.05, 0], C[j], C[i], '#3f8fa3', [0, 1, 0], [0, 1, 0], [0, 1, 0], -2); }
    for (const [x, z, r] of [[-2.2, 1, 0.3], [-1.7, 1.35, 0.22], [2.1, -1.1, 0.28], [2.5, -0.6, 0.2]]) { m.cil(x, 0.055, z, r, r, 0.012, '#5f9a4c', { n: 12 }); if (r > 0.25) for (let i = 0; i < 6; i++) m.esf(x + Math.cos(i) * 0.06, 0.12, z + Math.sin(i) * 0.06, 0.045, 0.07, 0.045, '#f2b8c6', { n: 6 }); }
    for (let i = 0; i < 16; i++) { const a = 3.5 + i * 0.09, x = Math.cos(a) * 3.55, z = Math.sin(a) * 2.5; m.com(cadeia(mover(x, 0.05, z), rotZ(Math.sin(i * 7) * 0.12)), q => { q.cil(0, 0, 0, 0.014, 0.006, 0.7 + (i % 4) * 0.12, '#6f9f4a', { n: 4, brilho: -3 }); if (i % 3 === 0) q.cil(0, 0.6, 0, 0.03, 0.03, 0.16, '#7c4d2e', { n: 6 }); }); }
    for (let i = 0; i < 9; i++) { const a = i * 0.7 + 0.3; m.esf(Math.cos(a) * 3.72, 0.06, Math.sin(a) * 2.72, 0.16 + (i % 3) * 0.05, 0.11, 0.14, '#a7a49b', { n: 7, facetado: true }); }
  },
  banco(m) {
    for (const s of [-1, 1]) { m.caixa(s * 0.74, 0, 0, 0.09, 0.42, 0.5, FER); m.caixa(s * 0.74, 0.4, -0.24, 0.07, 0.48, 0.06, FER); }
    for (let i = 0; i < 4; i++) m.caixa(0, 0.41, -0.18 + i * 0.13, 1.8, 0.05, 0.11, MAD3); for (const y of [0.58, 0.74]) m.caixa(0, y, -0.21, 1.8, 0.11, 0.04, MAD3);
  },
  luminaria(m, c) { m.cil(0, 0, 0, 0.18, 0.15, 0.05, MAD2, { n: 14 }); m.cil(0, 0.05, 0, 0.022, 0.022, 1.3, LATAO, { n: 8 }); m.cil(0, 1.28, 0, 0.24, 0.13, 0.32, clarear(c, 1.2), { n: 14, brilho: 1 }); },
  poste(m) {
    m.cil(0, 0, 0, 0.13, 0.08, 0.3, '#2f5049', { n: 10 }); m.cil(0, 0.25, 0, 0.05, 0.04, 2.6, '#2f5049', { n: 10 });
    m.cil(0, 2.82, 0, 0.1, 0.19, 0.4, '#ffe3a0', { n: 8, brilho: 1 }); m.cil(0, 3.2, 0, 0.26, 0.03, 0.18, '#2f5049', { n: 8 });
  },
  vaso(m, c) {
    m.cil(0, 0, 0, 0.17, 0.25, 0.38, c, { n: 14 }); m.cil(0, 0.36, 0, 0.27, 0.27, 0.05, clarear(c, 1.15), { n: 14 }); m.cil(0, 0.4, 0, 0.22, 0.22, 0.012, TERRA, { n: 14 });
    for (let i = 0; i < 9; i++) m.com(cadeia(mover(0, 0.4, 0), rotY(i * 2.4), rotZ(-0.25 - (i % 3) * 0.28)), q => q.esf(0, 0.36, 0, 0.09, 0.36, 0.02, i % 2 ? FOLHA : FOLHA2, { n: 8 }));
  },
  tapete(m, c) {
    m.cil(0, 0.022, 0, 0.94, 0.94, 0.012, c, { n: 32 }); m.cil(0, 0.03, 0, 0.72, 0.72, 0.008, CREME, { n: 32 }); m.cil(0, 0.034, 0, 0.6, 0.6, 0.008, clarear(c, 0.8), { n: 32 }); m.cil(0, 0.038, 0, 0.25, 0.25, 0.008, '#e9c25b', { n: 24 });
  },
  fonte(m) {
    const P = '#cfc7b4';
    m.cil(0, 0, 0, 1.45, 1.4, 0.4, P, { n: 24 }); m.cil(0, 0.4, 0, 1.25, 1.25, 0.012, '#4a9fb2', { n: 24, brilho: -2 }); m.cil(0, 0.38, 0, 0.3, 0.16, 0.6, P, { n: 14 });
    m.cil(0, 0.95, 0, 0.2, 0.66, 0.16, P, { n: 20 }); m.cil(0, 1.11, 0, 0.55, 0.55, 0.01, '#6fc0cf', { n: 20, brilho: -2 }); m.cil(0, 1.1, 0, 0.09, 0.06, 0.26, P, { n: 10 });
    m.esf(0, 1.48, 0, 0.17, 0.15, 0.17, '#d8432f', { n: 14 });
    for (let i = 0; i < 8; i++) m.com(cadeia(rotY(i * Math.PI / 4), mover(0.62, 0.42, 0)), q => q.cil(0, 0, 0, 0.022, 0.03, 0.66, '#a8e2ea', { n: 6 }));
  },
  churrasqueira(m) {
    m.cil(0, 0, 0, 0.36, 0.32, 0.6, '#a7866d', { n: 12 }); m.cil(0, 0.6, 0, 0.36, 0.44, 0.16, FER, { n: 16 }); m.cil(0, 0.755, 0, 0.37, 0.37, 0.012, '#ff7a30', { n: 16, brilho: 2 });
    for (let i = -3; i <= 3; i++) m.caixa(i * 0.1, 0.8, 0, 0.018, 0.018, 0.78, '#2b2b2d', { q: 0 });
    for (const x of [-0.14, 0.12]) m.com(cadeia(mover(x, 0.86, 0), rotX(Math.PI / 2), rotZ(x)), q => q.cil(0, -0.16, 0, 0.045, 0.03, 0.32, '#f2c84b', { n: 8 }));
  },
  balcao_cafe(m) {
    m.caixa(0, 0, 0, 1.98, 0.98, 0.7, '#3f8f86', { q: 0.02 }); m.caixa(0, 0.96, 0.02, 2, 0.08, 0.86, MAD3, { q: 0.02 });
    for (let i = 0; i < 5; i++) m.caixa(-0.76 + i * 0.38, 0.12, 0.35, 0.32, 0.7, 0.025, '#5aa99f');
    m.caixa(-0.55, 1.04, -0.08, 0.42, 0.42, 0.4, '#b5483a', { q: 0.05 }); m.cil(-0.55, 1.46, -0.08, 0.16, 0.1, 0.12, LATAO, { n: 12 });
    m.cil(0.3, 1.04, 0, 0.2, 0.2, 0.03, CREME, { n: 16 }); for (let i = 0; i < 5; i++) m.esf(0.3 + Math.cos(i * 1.256) * 0.1, 1.11, Math.sin(i * 1.256) * 0.1, 0.06, 0.05, 0.06, '#e5b25d', { n: 8 });
    m.cil(0.72, 1.04, 0.15, 0.04, 0.05, 0.08, '#fff', { n: 10 });
  },
  bancada_oficina(m) {
    pes(m, 0.88, 0.32, 0.84, MAD2, 0.06); m.caixa(0, 0.82, 0, 1.96, 0.1, 0.84, MAD, { q: 0.02 }); m.caixa(0, 0.2, 0, 1.8, 0.05, 0.7, MAD);
    m.caixa(0, 0.92, -0.4, 1.9, 0.8, 0.04, '#6d8c7d'); const f = ['#d8432f', '#e0b040', '#5f6b73', '#3f6d9a'];
    f.forEach((c, i) => { m.caixa(-0.65 + i * 0.4, 1.12, -0.36, 0.05, 0.36, 0.04, c); m.caixa(-0.65 + i * 0.4, 1.44, -0.36, 0.17, 0.07, 0.05, FER); });
    m.caixa(0.55, 0.92, 0.05, 0.36, 0.24, 0.24, '#d8432f', { q: 0.03 }); m.cil(-0.4, 0.92, 0.1, 0.13, 0.13, 0.12, FER, { n: 10 }); m.caixa(0.2, 0.25, 0, 0.4, 0.3, 0.4, MAD3);
  },
  horta(m) {
    m.caixa(0, 0, 0, 2.96, 0.24, 0.94, MAD); m.caixa(0, 0.2, 0, 2.8, 0.06, 0.8, TERRA);
    for (let i = 0; i < 8; i++) for (const z of [-0.2, 0.2]) { const x = -1.2 + i * 0.34;
      if (i % 3 === 2) { m.cil(x, 0.26, z, 0.01, 0.01, 0.34, FOLHA, { n: 5 }); m.esf(x, 0.46, z, 0.08, 0.15, 0.08, FOLHA, { n: 7 }); m.esf(x + 0.07, 0.44, z + 0.03, 0.045, 0.045, 0.045, '#d8432f', { n: 7 }); }
      else { m.esf(x, 0.3, z, 0.15, 0.09, 0.15, i % 3 ? '#8cc063' : '#9a5a86', { n: 7, facetado: true }); m.esf(x, 0.36, z, 0.07, 0.07, 0.07, '#cfe59a', { n: 6 }); } }
  },
  sujeira(m, c) { const t = ['#7b6248', '#7fa6ad', '#39342f'][Math.max(0, TECIDOS.indexOf(c))] || '#7b6248'; for (let i = 0; i < 6; i++) m.cil(Math.cos(i * 2.4) * 0.05 * i, 0.004, Math.sin(i * 2.4) * 0.05 * i, 0.17 - i * 0.015, 0.15 - i * 0.015, 0.008, t, { n: 10 }); },
  fogo(m) { for (let i = 0; i < 6; i++) { const x = Math.cos(i * 1.9) * 0.2, z = Math.sin(i * 1.9) * 0.2; m.cil(x, 0, z, 0.15, 0.01, 0.5 + (i % 3) * 0.2, i % 2 ? '#ff9a35' : '#ffd05a', { n: 7, brilho: 2 }); } },
  alarme(m, c) { m.cil(0, 0, 0, 0.17, 0.17, 0.03, FER, { n: 14 }); m.cil(0, 0.03, 0, 0.03, 0.03, 0.9, FER, { n: 8 }); m.caixa(0, 0.88, 0, 0.3, 0.38, 0.1, CREME, { q: 0.03 }); m.caixa(0, 1.08, 0.05, 0.2, 0.12, 0.02, c); m.esf(0, 1.28, 0, 0.05, 0.05, 0.05, '#d8401a', { n: 8, brilho: 2 }); },
  escada(m) { for (let i = 0; i < 14; i++) m.caixa(0, i * 0.2, 1.86 - i * 0.286, 0.9, 0.2, 0.29, MAD2); },
  coreto(m) {
    m.cil(0, 0, 0, 0.2, 0.17, 0.04, FER, { n: 12 }); m.cil(0, 0.03, 0, 0.015, 0.015, 1.25, FER, { n: 8 }); m.esf(0, 1.32, 0.02, 0.055, 0.075, 0.055, '#2b2b2d', { n: 10 });
    m.caixa(-0.33, 0, -0.25, 0.26, 0.44, 0.24, '#c4553d'); m.cil(-0.33, 0.2, -0.13, 0.08, 0.08, 0.001, '#26262a', { n: 12 });
    m.caixa(0.32, 0, 0.22, 0.32, 0.1, 0.24, MAD2); m.caixa(0.32, 0.1, 0.22, 0.27, 0.01, 0.19, '#c9718f');
  },
};
export function modelo(tipo, cor = 0, est = '', dados = null) {
  const m = new Malha(), c = TECIDOS[cor % 100] || NOVAS[cor % 100 - TECIDOS.length] || TECIDOS[0];
  if (dados?.modelo) pecas(m, dados.modelo, c); else if (Object.hasOwn(M, tipo)) M[tipo](m, c, est); else m.caixa(0, 0, 0, 0.8, 0.8, 0.8, c);
  return m;
}
