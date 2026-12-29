// Finge ser o construtor de malhas da versão WebGL, mas só anota cada peça desenhada.
import { ident } from './mat.js';
const memo = {};
export function rgb(c) { if (Array.isArray(c)) return c; return memo[c] ||= [1, 3, 5].map(i => parseInt(c.slice(i, i + 2), 16) / 255); }
export const clarear = (c, f) => { const v = rgb(c).map(v => Math.min(4, v * f)); if (c.nome || c === '#ff00fe') v.nome = f; return v; };
const hex = c => { if (c === '#ff00fe') return '$1'; if (Array.isArray(c)) { if (c.nome !== undefined) return '$' + (+c.nome).toFixed(2); return '#' + c.map(v => Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16).padStart(2, '0')).join(''); } return c; };
const r = v => Math.round(v * 1e4) / 1e4;
export class Malha {
  constructor() { this.ops = []; this.base = null; this.pilha = ident(); }
  _p(o, cor, brilho = 0) { this.ops.push({ ...o, c: hex(cor), b: brilho, t: this.base ? [...this.base].map(r) : null }); return this; }
  tri() { return this; }
  face(ps, centro, cor, brilho) { return this._p({ f: 'face', p: ps.map(p => p.map(r)), ce: centro }, cor, brilho); }
  caixa(x, y, z, w, h, d, cor, { q = 0.02, brilho = 0 } = {}) { return this._p({ f: 'caixa', a: [x, y + h / 2, z, w, h, d, q].map(r) }, cor, brilho); }
  cil(x, y, z, r1, r2, h, cor, { brilho = 0 } = {}) { return this._p({ f: 'cil', a: [x, y, z, r1, r2, h].map(r) }, cor, brilho); }
  esf(x, y, z, rx, ry, rz, cor, { corte = 1, brilho = 0, facetado = false } = {}) { return this._p({ f: 'esf', a: [x, y, z, rx, ry, rz, corte].map(r), fac: facetado }, cor, brilho); }
  plano(x, z, w, d, y, cor, brilho = 0) { return this._p({ f: 'caixa', a: [x + w / 2, y, z + d / 2, w, 0.002, d, 0].map(r) }, cor, brilho); }
  com(m, f) { const v = this.base; this.base = m; f(this); this.base = v; return this; }
}
