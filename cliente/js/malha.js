// Construtor de formas simples: tudo no jogo é modelado em código, sem arquivos de arte externos.
import { ponto, sub, vet, esc, norm } from './mat.js';

const memo = new Map();
export function rgb(c) {
  if (Array.isArray(c)) return c;
  if (!memo.has(c)) memo.set(c, [1, 3, 5].map(i => parseInt(c.slice(i, i + 2), 16) / 255));
  return memo.get(c);
}
export const clarear = (c, f) => rgb(c).map(v => Math.max(0, Math.min(1, v * f)));

export class Malha {
  constructor() { this.v = []; this.base = null; }
  // brilho: 0 = normal, 1 = acende à noite, 2 = sempre aceso
  tri(a, b, c, cor, na, nb, nc, brilho = 0) {
    if (this.base) {
      const o = ponto(this.base, [0, 0, 0]), g = n => sub(ponto(this.base, n), o);
      [a, b, c] = [a, b, c].map(p => ponto(this.base, p));
      if (na) [na, nb, nc] = [na, nb, nc].map(g);
    }
    if (!na) na = nb = nc = norm(vet(sub(b, a), sub(c, a)));
    cor = rgb(cor);
    this.v.push(...a, ...na, ...cor, brilho, ...b, ...nb, ...cor, brilho, ...c, ...nc, ...cor, brilho);
  }
  // face plana com a normal virada para longe de "centro"
  face(ps, centro, cor, brilho) {
    let n = norm(vet(sub(ps[1], ps[0]), sub(ps[2], ps[0])));
    if (esc(n, sub(ps[0], centro)) < 0) n = n.map(x => -x);
    for (let i = 1; i < ps.length - 1; i++) this.tri(ps[0], ps[i], ps[i + 1], cor, n, n, n, brilho);
  }
  // caixa apoiada em y, centrada em x e z, com quinas chanfradas
  caixa(x, y, z, w, h, d, cor, { q = 0.02, brilho = 0 } = {}) {
    const c = [x, y + h / 2, z], m = [w / 2, h / 2, d / 2];
    q = Math.min(q, ...m.map(v => v * 0.9));
    const p = (s, e) => s.map((v, i) => c[i] + v * (m[i] - (i === e ? 0 : q)));
    const S = [-1, 1];
    for (let e = 0; e < 3; e++) {
      const [i, j] = [0, 1, 2].filter(k => k !== e);
      for (const s of S) {
        const v = (a, b) => { const r = []; r[e] = s; r[i] = a; r[j] = b; return p(r, e); };
        this.face([v(-1, -1), v(1, -1), v(1, 1), v(-1, 1)], c, cor, brilho);
      }
      if (q > 0) for (const a of S) for (const b of S) {
        const v = (t, f) => { const r = []; r[e] = t; r[i] = a; r[j] = b; return p(r, f); };
        this.face([v(-1, i), v(1, i), v(1, j), v(-1, j)], c, cor, brilho);
      }
    }
    if (q > 0) for (const a of S) for (const b of S) for (const g of S)
      this.face([0, 1, 2].map(e => p([a, b, g], e)), c, cor, brilho);
    return this;
  }
  // cilindro ou cone apoiado em y
  cil(x, y, z, r1, r2, h, cor, { n = 12, brilho = 0 } = {}) {
    const inc = (r1 - r2) / h;
    for (let i = 0; i < n; i++) {
      const [a, b] = [i, i + 1].map(k => k / n * Math.PI * 2);
      const A = [Math.cos(a), Math.sin(a)], B = [Math.cos(b), Math.sin(b)];
      const q = (P, r, yy) => [x + P[0] * r, yy, z + P[1] * r];
      const na = norm([A[0], inc, A[1]]), nb = norm([B[0], inc, B[1]]);
      this.tri(q(A, r1, y), q(B, r1, y), q(B, r2, y + h), cor, na, nb, nb, brilho);
      this.tri(q(A, r1, y), q(B, r2, y + h), q(A, r2, y + h), cor, na, nb, na, brilho);
      const c = [0, 1, 0], d = [0, -1, 0];
      if (r2 > 0) this.tri([x, y + h, z], q(A, r2, y + h), q(B, r2, y + h), cor, c, c, c, brilho);
      if (r1 > 0) this.tri([x, y, z], q(A, r1, y), q(B, r1, y), cor, d, d, d, brilho);
    }
    return this;
  }
  // elipsoide centrado em (x, y, z); corte limita a parte desenhada (1 = tudo, 0 = metade de cima)
  esf(x, y, z, rx, ry, rz, cor, { n = 12, corte = 1, brilho = 0, facetado = false } = {}) {
    const L = Math.max(3, Math.round(n / 2)), fim = Math.PI / 2 * (1 + corte);
    const P = (i, j) => {
      const t = i / L * fim, f = j / n * Math.PI * 2;
      const u = [Math.sin(t) * Math.cos(f), Math.cos(t), Math.sin(t) * Math.sin(f)];
      return [[x + u[0] * rx, y + u[1] * ry, z + u[2] * rz], norm([u[0] / rx, u[1] / ry, u[2] / rz])];
    };
    for (let i = 0; i < L; i++) for (let j = 0; j < n; j++) {
      const [a, b, c, d] = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)];
      if (facetado) this.face([a[0], b[0], c[0], d[0]].filter((p, k, l) => k === 0 || Math.hypot(...sub(p, l[k - 1])) > 1e-6), [x, y, z], cor, brilho);
      else {
        this.tri(a[0], b[0], c[0], cor, a[1], b[1], c[1], brilho);
        this.tri(a[0], c[0], d[0], cor, a[1], c[1], d[1], brilho);
      }
    }
    return this;
  }
  plano(x, z, w, d, y, cor, brilho = 0) {
    const n = [0, 1, 0], a = [x, y, z], b = [x + w, y, z], c = [x + w, y, z + d], e = [x, y, z + d];
    this.tri(a, b, c, cor, n, n, n, brilho); this.tri(a, c, e, cor, n, n, n, brilho);
    return this;
  }
  // casca lisa que liga anéis de pontos (todos com o mesmo tamanho); tampa fecha as pontas
  casca(aneis, cor, { mat = 0, tampa = true, duro = false } = {}) {
    const n = aneis[0].length, N = aneis.map(() => Array.from({ length: n }, () => [0, 0, 0]));
    const meio = aneis.flat().reduce((a, p) => a.map((v, i) => v + p[i] / (n * aneis.length)), [0, 0, 0]), faces = [];
    for (let i = 0; i < aneis.length - 1; i++) for (let j = 0; j < n; j++) {
      const k = (j + 1) % n, q = [[i, j], [i + 1, j], [i + 1, k], [i, k]], P = q.map(([a, b]) => aneis[a][b]);
      let f = vet(sub(P[2], P[0]), sub(P[3], P[1]));
      if (esc(f, sub(P[0].map((v, a) => (v + P[2][a]) / 2), meio)) < 0) f = f.map(v => -v);
      faces.push([q, P, norm(f)]); for (const [a, b] of q) f.forEach((v, x) => { N[a][b][x] += v; });
    }
    for (const [q, P, f] of faces) { const [a, b, c, d] = duro ? [f, f, f, f] : q.map(([i, j]) => norm(N[i][j])); this.tri(P[0], P[1], P[2], cor, a, b, c, mat); this.tri(P[0], P[2], P[3], cor, a, c, d, mat); }
    if (tampa) for (const r of [aneis[0], aneis.at(-1)]) this.face(r, meio, cor, mat);
    return this;
  }
  com(m, f) { const v = this.base; this.base = m; f(this); this.base = v; return this; }
}
