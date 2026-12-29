// Direção do carro no computador de quem dirige. O servidor confere cada posição e corrige se for preciso.
const ANG = Math.PI * 2;
export function contorno(f, x, z, rot, folga = 0.12) {
  const s = Math.sin(rot), c = Math.cos(rot), m = f.larg / 2 - folga, n = f.comp / 2 - folga, r = [];
  for (const a of [-1, 0, 1]) for (const b of [-1, -0.5, 0, 0.5, 1]) r.push([x + a * m * c + b * n * s, z - a * m * s + b * n * c]);
  return r;
}
export class Volante {
  // passa(x, z): o quadrado aceita carro; naRua(x, z): tem calçamento
  constructor(passa, naRua) { this.passa = passa; this.naRua = naRua; this.v = 0; this.dir = 0; this.envio = 0; this.bateu = 0; }
  comecar(c) { this.v = c.vel || 0; this.dir = 0; }
  passo(c, def, teclas, dt, outros, gente, tanque) {
    const t = (...k) => k.some(x => teclas.has(x)), f = def.forma;
    const frente = t('w', 'arrowup'), tras = t('s', 'arrowdown'), lado = (t('a', 'arrowleft') ? 1 : 0) - (t('d', 'arrowright') ? 1 : 0), freio = t(' ');
    let teto = def.vmax * (this.naRua(c.x, c.z) ? 1 : def.grama || 0.5); if (tanque <= 0) teto *= 0.35;
    if (freio) this.v -= Math.sign(this.v) * Math.min(Math.abs(this.v), 14 * dt);
    else if (frente) this.v += (this.v < 0 ? 12 : def.acel * (1 - Math.max(0, this.v) / teto)) * dt;
    else if (tras) this.v -= (this.v > 0 ? 11 : 4) * dt;
    else this.v -= Math.sign(this.v) * Math.min(Math.abs(this.v), 2.2 * dt);
    if (this.v > teto) this.v = Math.max(teto, this.v - 9 * dt); this.v = Math.max(-3.5, this.v);
    // gente na frente: freia sozinho e espera a pessoa sair
    const s = Math.sin(c.rot), k = Math.cos(c.rot), sg = this.v >= 0 ? 1 : -1; let perto = false;
    for (const p of gente) { const dx = p.x - c.x, dz = p.z - c.z, a = (dx * s + dz * k) * sg, b = Math.abs(dx * k - dz * s); if (a > 0 && a < f.comp / 2 + 0.7 + Math.abs(this.v) * 0.45 && b < f.larg / 2 + 0.25) perto = true; }
    this.espera = perto ? (this.espera || 0) + dt : 0;
    if (perto && this.espera < 2.5) this.v -= Math.sign(this.v) * Math.min(Math.abs(this.v), 22 * dt); else if (perto) this.v = Math.max(-1.2, Math.min(1.2, this.v));
    const max = 0.62 / (1 + Math.abs(this.v) * 0.13); this.dir += (lado * max - this.dir) * Math.min(1, dt * 7);
    const rot = c.rot + this.v / (f.comp * 0.62) * Math.tan(this.dir) * dt, x = c.x + Math.sin(rot) * this.v * dt, z = c.z + Math.cos(rot) * this.v * dt;
    const livre = (x, z, r) => contorno(f, x, z, r).every(([a, b]) => this.passa(Math.floor(a), Math.floor(b)));
    const batida = (x, z) => outros.some(o => { const d = Math.hypot(o.x - x, o.z - z); return d < 2.5 && d < Math.hypot(o.x - c.x, o.z - c.z) - 1e-4 && !this.lado(o, c); });
    c.dir = this.dir; this.bateu = Math.max(0, this.bateu - dt);
    if (livre(x, z, rot) && !batida(x, z)) { c.x = x; c.z = z; c.rot = (rot + ANG) % ANG; }
    else {                                            // raspa: tenta deslizar em um dos eixos
      const forte = Math.abs(this.v) > 2.5 && !this.bateu;
      if (livre(x, c.z, c.rot) && !batida(x, c.z)) { c.x = x; this.v *= 1 - 3 * dt; } else if (livre(c.x, z, c.rot) && !batida(c.x, z)) { c.z = z; this.v *= 1 - 3 * dt; } else this.v *= -0.25;
      if (forte) this.bateu = 0.8; c.vel = this.v; return forte ? 'batida' : '';
    }
    c.vel = this.v; return '';
  }
  // carros lado a lado em vagas vizinhas não contam como batida
  lado(o, c) { const s = Math.sin(c.rot), k = Math.cos(c.rot), dx = o.x - c.x, dz = o.z - c.z; return Math.abs(dx * k - dz * s) > 1.65; }
}
