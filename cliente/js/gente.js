// Os moradores: bonecos arredondados inspirados em figuras de barro, com articulações animadas em código.
import { Malha, clarear } from './malha.js';
import { cadeia, mover, rotX, rotY, rotZ, mul, escala } from './mat.js';
import { malhaLivro, malhaViolao } from './modelos.js';

export const CABELOS = ['Curto', 'Black power', 'Bagunçado', 'Coque', 'Comprido', 'Careca', 'Tranças', 'Rabo de cavalo'];
export const ROUPAS = ['Camiseta', 'Avental', 'Camisa listrada', 'Jaqueta', 'Vestido', 'Moletom'];
export const CORPOS = ['Esguio', 'Médio', 'Robusto'];
export const ACESSORIOS = ['Nada', 'Óculos', 'Chapéu', 'Brincos'];
const LARGURA = [0.9, 1.02, 1.2];

function partes(ap) {
  const w = LARGURA[ap.corpo], pele = ap.pele, c = ap.corcabelo, r = ap.corroupa, b = ap.corbaixo;
  const p = {}, nova = f => { const m = new Malha(); f(m); return m; };
  p.cabeca = nova(m => {
    m.cil(0, -0.05, 0, 0.065, 0.06, 0.12, pele, { n: 10 });
    m.esf(0, 0.2, 0, 0.205, 0.215, 0.195, pele, { n: 26 });
    for (const s of [-1, 1]) {
      m.esf(s * 0.205, 0.19, 0, 0.03, 0.05, 0.04, pele, { n: 8 });
      m.esf(s * 0.076, 0.215, 0.172, 0.033, 0.039, 0.017, '#fdfaf3', { n: 14 });
      m.esf(s * 0.073, 0.214, 0.184, 0.02, 0.026, 0.009, '#33241c', { n: 12 });
      m.esf(s * 0.067, 0.224, 0.192, 0.0065, 0.008, 0.004, '#ffffff', { n: 6 });
      m.esf(s * 0.112, 0.148, 0.1535, 0.034, 0.021, 0.004, clarear(pele, 0.97).map((v, i) => Math.min(1, v + [0.045, -0.01, -0.01][i])), { n: 12 });
      m.com(cadeia(mover(s * 0.078, 0.272, 0.176), rotZ(-s * 0.12)), q => q.caixa(0, 0, 0, 0.06, 0.013, 0.016, clarear(c, 0.7), { q: 0.005 }));
    }
    m.esf(0, 0.18, 0.197, 0.024, 0.026, 0.026, clarear(pele, 0.93), { n: 8 });
    if (ap.cabelo !== 5) m.com(cadeia(mover(0, 0.215, -0.012), rotX(-0.28)), q => q.esf(0, 0, 0, 0.222, 0.224, 0.214, c, { n: 24, corte: 0.08 }));
    if (ap.cabelo === 0) m.esf(0, 0.36, 0.12, 0.13, 0.05, 0.07, c, { n: 10 });
    if (ap.cabelo === 1) for (let i = 0; i < 13; i++) { const a = i * 2.4, t = 0.25 + i * 0.105; m.esf(Math.cos(a) * 0.2 * Math.sin(t), 0.27 + 0.2 * Math.cos(t), -0.05 + Math.sin(a) * 0.17 * Math.sin(t), 0.12, 0.12, 0.12, c, { n: 8 }); }
    if (ap.cabelo === 2) for (let i = 0; i < 9; i++) { const a = i * 0.7; m.com(cadeia(mover(Math.cos(a) * 0.12, 0.38, -0.02 + Math.sin(a) * 0.11), rotY(-a), rotZ(-0.7)), q => q.cil(0, -0.02, 0, 0.06, 0, 0.14, c, { n: 6 })); }
    if (ap.cabelo === 3) { m.esf(0, 0.46, -0.08, 0.1, 0.09, 0.1, c, { n: 12 }); m.cil(0, 0.39, -0.08, 0.075, 0.075, 0.025, r, { n: 12 }); }
    if (ap.cabelo === 6) for (const s of [-1, 1]) for (let i = 0; i < 6; i++) m.esf(s * (0.17 + i * 0.012), 0.12 - i * 0.075, -0.06 + i * 0.012, 0.05 - i * 0.004, 0.05, 0.05 - i * 0.004, i === 5 ? r : c, { n: 8 });
    if (ap.cabelo === 7) { m.cil(0, 0.27, -0.24, 0.05, 0.05, 0.04, r, { n: 10 }); for (let i = 0; i < 6; i++) m.esf(0, 0.28 - i * 0.07, -0.25 - Math.sin(i * 0.6) * 0.06, 0.07 - i * 0.006, 0.07, 0.065 - i * 0.006, c, { n: 9 }); }
    if (ap.acess === 1) { for (const s of [-1, 1]) { m.com(cadeia(mover(s * 0.077, 0.215, 0.2), rotX(Math.PI / 2)), q => { for (let i = 0; i < 14; i++) { const a = i / 14 * Math.PI * 2; q.esf(Math.cos(a) * 0.05, 0, Math.sin(a) * 0.046, 0.0085, 0.0085, 0.0085, '#2d2a29', { n: 5 }); } }); m.caixa(s * 0.168, 0.214, 0.1, 0.012, 0.012, 0.2, '#2d2a29', { q: 0.002 }); } m.caixa(0, 0.214, 0.205, 0.05, 0.012, 0.01, '#2d2a29', { q: 0.002 }); }
    if (ap.acess === 2) m.com(cadeia(mover(0, 0.33, -0.02), rotX(-0.12)), q => { q.cil(0, 0, 0, 0.36, 0.34, 0.022, '#e2c27a', { n: 24 }); q.cil(0, 0.02, 0, 0.215, 0.17, 0.15, '#e2c27a', { n: 20 }); q.cil(0, 0.03, 0, 0.219, 0.21, 0.045, r, { n: 20 }); });
    if (ap.acess === 3) for (const s of [-1, 1]) m.esf(s * 0.218, 0.12, 0.005, 0.018, 0.034, 0.018, '#e0b040', { n: 8, brilho: -4 });
    if (ap.cabelo === 4) { m.esf(0, 0.1, -0.12, 0.2, 0.3, 0.11, c, { n: 12 }); for (const s of [-1, 1]) m.esf(s * 0.185, 0.1, -0.03, 0.05, 0.2, 0.09, c, { n: 8 }); }
  });
  p.tronco = nova(m => {
    m.cil(0, 0, 0, 0.165 * w, 0.185 * w, 0.3, r, { n: 14 }); m.esf(0, 0.3, 0, 0.185 * w, 0.17, 0.185 * w, r, { n: 14, corte: 0 });
    if (ap.roupa === 1) { m.caixa(0, -0.12, 0.165 * w, 0.24 * w, 0.42, 0.03, '#f4ead5', { q: 0.012 }); m.caixa(0, 0.02, 0.183 * w, 0.13, 0.1, 0.02, clarear(r, 1.1)); }
    if (ap.roupa === 2) for (const y of [0.05, 0.14, 0.23]) m.cil(0, y, 0, 0.176 * w, 0.18 * w + 0.002, 0.035, '#f4ead5', { n: 14 });
  });
  if (ap.roupa === 3) p.tronco.caixa(0, 0.0, 0.178 * w, 0.1, 0.32, 0.02, '#f4ead5', { q: 0.006 }).cil(0, -0.05, 0, 0.18 * w, 0.18 * w, 0.06, clarear(r, 0.8), { n: 14 }).cil(0, 0.38, 0, 0.12, 0.1, 0.06, clarear(r, 0.8), { n: 12 });
  if (ap.roupa === 4) p.tronco.cil(0, -0.42, 0, 0.27 * w, 0.17 * w, 0.44, r, { n: 18 }).cil(0, -0.42, 0, 0.274 * w, 0.272 * w, 0.03, clarear(r, 1.25), { n: 18 }).cil(0, 0, 0, 0.172 * w, 0.172 * w, 0.035, clarear(r, 0.7), { n: 14 });
  if (ap.roupa === 5) p.tronco.esf(0, 0.37, -0.09, 0.15, 0.1, 0.1, clarear(r, 0.88), { n: 12 }).cil(0, -0.05, 0, 0.19 * w, 0.18 * w, 0.06, clarear(r, 0.85), { n: 14 }).caixa(0, 0.05, 0.175 * w, 0.2, 0.09, 0.03, clarear(r, 0.88), { q: 0.012 });
  p.palpebra = nova(m => { for (const s of [-1, 1]) m.esf(s * 0.076, 0.216, 0.176, 0.037, 0.043, 0.0215, clarear(pele, 0.95), { n: 10 }); });
  p.sorriso = nova(m => { for (let i = -4; i <= 4; i += 0.5) m.esf(i * 0.0095, 0.111 + i * i * 0.0013, 0.186 - i * i * 0.0007, 0.0075, 0.0058, 0.006, '#8c3b33', { n: 6 }); });
  p.triste = nova(m => { for (let i = -4; i <= 4; i += 0.5) m.esf(i * 0.009, 0.122 - i * i * 0.0012, 0.187 - i * i * 0.0007, 0.0075, 0.0058, 0.006, '#8c3b33', { n: 6 }); });
  p.quadril = nova(m => { m.esf(0, 0, 0, 0.17 * w, 0.12, 0.165 * w, b, { n: 14 }); m.cil(0, 0.02, 0, 0.168 * w, 0.168 * w, 0.04, clarear(b, 0.7), { n: 14 }); });
  p.braco = nova(m => { m.esf(0, 0, 0, 0.068, 0.068, 0.068, r, { n: 10 }); m.cil(0, -0.17, 0, 0.056, 0.066, 0.17, r, { n: 10 }); m.cil(0, -0.24, 0, 0.044, 0.046, 0.1, pele, { n: 10 }); });
  p.ante = nova(m => { m.esf(0, 0, 0, 0.045, 0.045, 0.045, pele, { n: 8 }); m.cil(0, -0.2, 0, 0.036, 0.044, 0.2, pele, { n: 10 }); m.esf(0, -0.23, 0, 0.05, 0.056, 0.05, pele, { n: 10 }); });
  p.coxa = nova(m => { m.esf(0, 0, 0, 0.088, 0.088, 0.088, b, { n: 10 }); m.cil(0, -0.36, 0, 0.066, 0.086, 0.36, b, { n: 10 }); });
  p.canela = nova(m => { m.esf(0, 0, 0, 0.066, 0.066, 0.066, b, { n: 10 }); m.cil(0, -0.3, 0, 0.058, 0.066, 0.3, b, { n: 10 }); m.caixa(0, -0.42, 0.045, 0.114, 0.026, 0.238, '#efe6d2', { q: 0.01 }); m.caixa(0, -0.4, 0.045, 0.12, 0.1, 0.245, clarear(b, 0.55), { q: 0.045 }); });
  return p;
}

const ZERO = { cx: 0, cy: 0, tx: 0, tz: 0, be: 0.08, bd: 0.08, ae: 0, ad: 0, fe: 0.15, fd: 0.15, pe: 0, pd: 0, je: 0, jd: 0, y: 0, deita: 0, gira: 0 };
// be/bd: braço para o lado; ae/ad: braço para frente; fe/fd: cotovelo; pe/pd: coxa; je/jd: joelho
function pose(nome, t) {
  const s = Math.sin, r = { ...ZERO, y: s(t * 1.8) * 0.004, cy: s(t * 0.5) * 0.18 };
  switch (nome) {
    case 'andar': { const k = s(t * 9); return { ...r, cy: 0, gira: k * 0.07, tz: -k * 0.035, pe: k * 0.6, pd: -k * 0.6, je: Math.max(0, -s(t * 9 + 0.8)) * 0.8, jd: Math.max(0, s(t * 9 + 0.8)) * 0.8, ae: -k * 0.5, ad: k * 0.5, fe: 0.4, fd: 0.4, y: Math.abs(s(t * 9)) * 0.03, tx: 0.05 }; }
    case 'sentar': return { ...r, pe: 1.5, pd: 1.5, je: 1.5, jd: 1.5, ae: 0.55, ad: 0.55, fe: 0.7, fd: 0.7, tx: -0.08 };
    case 'deitar': return { ...r, cy: 0, deita: 1, be: 0.15, bd: 0.15, y: s(t * 1.2) * 0.008 };
    case 'usar': return { ...r, cx: 0.25, cy: 0, tx: 0.08, ae: 0.85 + s(t * 5) * 0.15, ad: 0.85 - s(t * 6) * 0.2, fe: 0.8, fd: 0.7 };
    case 'agachar': return { ...r, cx: 0.3, cy: 0, tx: 0.5, pe: 1.7, pd: 0.9, je: 2.1, jd: 2.1, y: -0.38, ae: 0.7 + s(t * 4) * 0.25, ad: 0.8 - s(t * 4) * 0.25, fe: 0.3, fd: 0.3 };
    case 'dancar': { const k = s(t * 6); return { ...r, tz: k * 0.12, gira: s(t * 1.5) * 0.7, ae: 1.2 + k * 0.7, ad: 1.2 - k * 0.7, be: 0.5, bd: 0.5, fe: 1, fd: 1, pe: Math.max(0, k) * 0.6, pd: Math.max(0, -k) * 0.6, je: Math.max(0, k) * 0.9, jd: Math.max(0, -k) * 0.9, y: Math.abs(k) * 0.03 }; }
    case 'tocar': return { ...r, cx: 0.2, tz: s(t * 2) * 0.04, ae: 0.75, be: 0.45, fe: 1.1, ad: 0.45 + s(t * 9) * 0.1, bd: 0.3, fd: 1.35 };
    case 'ler': return { ...r, cx: 0.35, cy: s(t * 1.2) * 0.1, ae: 0.75, ad: 0.75, be: -0.12, bd: -0.12, fe: 0.95, fd: 0.95 };
    case 'conversar': return { ...r, cx: s(t * 3) * 0.06, ae: 0.35 + s(t * 2.6) * 0.3, ad: 0.3 + s(t * 2.1 + 1) * 0.35, fe: 0.9 + s(t * 4) * 0.3, fd: 0.9 };
    case 'dirigir': return { ...r, cx: 0, cy: s(t * 0.7) * 0.12, pe: 1.42, pd: 1.42, je: 0.45, jd: 0.45, ae: 0.95 + s(t * 1.3) * 0.05, ad: 0.95 - s(t * 1.3) * 0.05, be: -0.05, bd: -0.05, fe: 0.45, fd: 0.45, tx: -0.12 };
    case 'carona': return { ...r, cy: s(t * 0.4) * 0.5, pe: 1.42, pd: 1.42, je: 0.45, jd: 0.45, ae: 0.45, ad: 0.45, fe: 0.7, fd: 0.7, tx: -0.14 };
    case 'digitar': return { ...r, cx: 0.22, cy: s(t * 0.8) * 0.1, tx: 0.1, ae: 0.82 + s(t * 13) * 0.05, ad: 0.82 + s(t * 11 + 1) * 0.05, fe: 0.72, fd: 0.72, be: -0.03, bd: -0.03 };
    case 'martelar': { const k = Math.max(0, s(t * 5)); return { ...r, cx: 0.3, cy: 0, tx: 0.12, ae: 0.7, fe: 0.8, ad: 0.6 + k * 1.1, fd: 1.1 - k * 0.5, bd: 0.12 }; }
    case 'treinar': { const a = Math.max(0, s(t * 7)), b = Math.max(0, -s(t * 7)); return { ...r, cx: 0.1, tx: 0.08, gira: s(t * 7) * 0.2, pe: 0.2, pd: -0.15, je: 0.2, jd: 0.25, ae: 0.9 + a * 0.55, fe: 1.9 - a * 1.6, ad: 0.9 + b * 0.55, fd: 1.9 - b * 1.6, y: Math.abs(s(t * 7)) * 0.02 - 0.03 }; }
    case 'pescar': return { ...r, cx: 0.1, ae: 0.75 + s(t * 0.9) * 0.06, ad: 0.7, fe: 0.5, fd: 0.75, be: -0.12, bd: -0.1 };
    case 'banho': return { ...r, cx: -0.2, ae: 2.4 + s(t * 5) * 0.2, ad: 2.3 - s(t * 5) * 0.2, fe: 1.4, fd: 1.4 };
  }
  return r;
}
const QUADRIL = 0.84;

export class Boneco {
  constructor(tela, ap) {
    this.tela = tela; this.g = {}; this.j = { ...ZERO }; this.t = Math.random() * 20; this.senta = 0; this.pisca = 2; this.andado = 0;
    for (const [k, m] of Object.entries(partes(ap))) this.g[k] = tela.malha(m);
    this.w = LARGURA[ap.corpo];
  }
  apagar() { for (const g of Object.values(this.g)) this.tela.apagar(g); }
  // humor: 0 a 100 muda a boca; banco: altura do assento dentro de um carro
  itens(x, y, z, rot, nome, dt, { humor = 75, banco = null } = {}) {
    this.t += dt; this.pisca -= dt; if (this.pisca < 0) this.pisca = 1.8 + Math.random() * 4;
    const a = pose(nome, this.t), j = this.j, f = Math.min(1, dt * 10), g = this.g, w = this.w;
    for (const k in j) j[k] += (a[k] - j[k]) * f;
    this.senta += ((nome === 'sentar' ? 1 : 0) - this.senta) * f;
    if (banco !== null) { y = banco - QUADRIL + 0.1; this.senta = 0; }
    let raiz = mul(mover(x, y * (1 - this.senta) + this.senta * (y - QUADRIL + 0.1) + j.y, z), rotY(rot + j.gira));
    if (j.deita > 0.01) raiz = cadeia(raiz, mover(0, 0.1 * j.deita, 0.86 * j.deita), rotX(-Math.PI / 2 * j.deita));
    const q = mul(raiz, mover(0, QUADRIL, 0)), tr = cadeia(q, mover(0, 0.05, 0), rotX(j.tx), rotZ(j.tz)), out = [];
    const por = (malha, m) => { out.push({ malha, m }); return m; };
    por(g.quadril, q); por(g.tronco, tr);
    const cab = por(g.cabeca, cadeia(tr, mover(0, 0.47, 0), rotY(j.cy), rotX(j.cx)));
    por(humor < 38 && nome !== 'dancar' ? g.triste : g.sorriso, cab); if (this.pisca < 0.13 || nome === 'deitar') por(g.palpebra, cab);
    for (const [s, ab, fr, co, cx, jo] of [[1, j.be, j.ae, j.fe, j.pe, j.je], [-1, j.bd, j.ad, j.fd, j.pd, j.jd]]) {
      const b = por(g.braco, cadeia(tr, mover(s * (0.17 * w + 0.045), 0.36, 0), rotX(-fr), rotZ(s * ab)));
      por(g.ante, cadeia(b, mover(0, -0.24, 0), rotX(-co)));
      const c = por(g.coxa, cadeia(q, mover(s * 0.088 * w, -0.03, 0), rotX(-cx)));
      por(g.canela, cadeia(c, mover(0, -0.36, 0), rotX(jo)));
    }
    if (nome === 'tocar') por(acessorio(this.tela, 'violao', malhaViolao), cadeia(tr, mover(-0.08, 0.1, 0.2 * w), rotZ(-1.15), rotX(Math.PI / 2)));
    if (nome === 'pescar') por(acessorio(this.tela, 'vara', () => new Malha().com(rotX(0.95), q => { q.cil(0, -0.1, 0, 0.018, 0.006, 1.9, '#7c4d2e', { n: 6 }); }).cil(0, 0.2, 1.46, 0.003, 0.003, 0.86, '#f4ead5', { n: 4 }).esf(0, 0.18, 1.46, 0.035, 0.035, 0.035, '#d8432f', { n: 8 })), cadeia(raiz, mover(0, 1.0, 0.36)));
    if (nome === 'ler') por(acessorio(this.tela, 'livro', malhaLivro), cadeia(tr, mover(0, 0.2, 0.42), rotX(0.7)));
    if (nome === 'banho') { const go = acessorio(this.tela, 'gota', () => new Malha().esf(0, 0, 0, 0.014, 0.05, 0.014, '#9fdbe8', { n: 5 }));
      for (let i = 0; i < 14; i++) { const h = 1.8 - ((this.t * 1.8 + i * 0.37) % 1.75); out.push({ malha: go, m: cadeia(raiz, mover(Math.cos(i * 2.4) * 0.22, h, Math.sin(i * 2.4) * 0.2 - 0.05)), semSombra: true }); } }
    return out;
  }
}
const guardados = {};
const acessorio = (tela, k, f) => guardados[k] ||= tela.malha(f());

// aro no chão que indica o personagem do jogador: ramo de folhas com frutinhas
export function malhaAro() {
  const m = new Malha();
  for (let i = 0; i < 14; i++) m.com(cadeia(rotY(i / 14 * Math.PI * 2), mover(0.46, 0.05, 0), rotY(0.35)), q => q.esf(0, 0, 0, 0.035, 0.012, 0.085, i % 2 ? '#7db356' : '#a4cf6b', { n: 7, brilho: 1 }));
  for (let i = 0; i < 3; i++) m.com(rotY(i / 3 * Math.PI * 2 + 0.2), q => q.esf(0.52, 0.06, 0, 0.045, 0.04, 0.045, '#d8432f', { n: 8, brilho: 1 }));
  return m;
}
export { escala };
