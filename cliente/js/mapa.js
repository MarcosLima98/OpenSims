// Mapa da cidade desenhado a partir dos mesmos dados do mundo 3D.
import { LOTE_L, LOTE_P } from './cidade3d.js';
const CORES = { praca: '#e9c25b', cooperativa: '#7fb7a6', garagem: '#d98a5b', teatro: '#c98aa8', radio: '#8fa9d0', clinica: '#9fd0d0', biblioteca: '#c9a56a', mercado: '#e8a87c', parque: '#8fbf74' };
const ICONES = { praca: '⛲', cooperativa: '☕', garagem: '🔧', teatro: '🎭', radio: '📻', clinica: '🩺', biblioteca: '📚', mercado: '🍉', parque: '🎣' };
export const iconeLugar = l => ICONES[l.lugar] || '';
export function desenharMapa(c, j, perto) {
  const g = c.getContext('2d'), M = j.cat.mapa, k = c.width / M.larg, q = (x, z, w, d, cor) => { g.fillStyle = cor; g.beginPath(); g.roundRect(x * k, z * k, w * k, d * k, 6); g.fill(); };
  g.fillStyle = '#a9c98a'; g.fillRect(0, 0, c.width, c.height);
  g.fillStyle = '#d8ccb0'; for (const r of M.ruas) g.fillRect(0, (r - 3) * k, c.width, 6 * k);
  const z0 = M.ruas[0], z1 = M.ruas.at(-1); for (const v of M.avenidas) g.fillRect((v - 3) * k, z0 * k, 6 * k, (z1 - z0) * k);
  g.fillStyle = '#77736f'; for (const r of M.ruas) g.fillRect(0, (r - 2) * k, c.width, 4 * k); for (const v of M.avenidas) g.fillRect((v - 2) * k, z0 * k, 4 * k, (z1 - z0) * k);
  g.textAlign = 'center'; g.textBaseline = 'middle';
  g.fillStyle = '#fff'; g.font = '600 15px Nunito, Ubuntu, sans-serif'; for (const r of M.ruas) g.fillText(M.nomes[r] || '', c.width * 0.33, r * k + 1);
  for (const l of j.lotes.values()) {
    const meu = l.id === j.eu.casa, luz = perto === l.id;
    q(l.x + 0.3, l.z + 0.3, LOTE_L - 0.6, LOTE_P - 0.6, meu ? '#d8432f' : l.lugar ? CORES[l.lugar] || '#e9c25b' : l.vago ? '#c6d8ae' : '#f0e4c9');
    if (luz) { g.strokeStyle = '#20403a'; g.lineWidth = 4; g.stroke(); }
    const cx = (l.x + LOTE_L / 2) * k, cz = (l.z + LOTE_P / 2) * k; g.fillStyle = meu ? '#fff' : '#20403a';
    if (l.lugar) { g.font = '26px sans-serif'; g.fillText(iconeLugar(l), cx, cz - 16); }
    g.font = `${meu || l.lugar ? 700 : 500} 14px Nunito, Ubuntu, sans-serif`;
    const ps = l.nome.split(' '), ls = ['']; for (const p of ps) { if ((ls.at(-1) + ' ' + p).length > 13 && ls.at(-1)) ls.push(p); else ls[ls.length - 1] = (ls.at(-1) + ' ' + p).trim(); }
    ls.slice(0, 3).forEach((t, i) => g.fillText(t, cx, cz + (l.lugar ? 12 : -8 * (Math.min(3, ls.length) - 1)) + i * 17));
  }
  for (const v of j.carros.values()) { g.save(); g.translate(v.x * k, v.z * k); g.rotate(-v.rot); g.fillStyle = j.cat.pinturas[v.cor] || '#d8432f'; g.strokeStyle = '#26282b'; g.lineWidth = 1.5; g.beginPath(); g.roundRect(-6, -12, 12, 24, 4); g.fill(); g.stroke(); g.restore(); }
  for (const m of j.moradores.values()) { const eu = m.id === j.voce; g.beginPath(); g.arc(m.x * k, m.z * k, eu ? 9 : 6, 0, 7); g.fillStyle = eu ? '#c93a28' : m.npc ? '#fbf4e4' : '#5a6fa8'; g.fill(); g.lineWidth = eu ? 4 : 2; g.strokeStyle = eu ? '#fff' : '#20403a'; g.stroke(); }
}
export function loteNoMapa(c, j, e) {
  const r = c.getBoundingClientRect(), x = (e.clientX - r.left) / r.width * j.cat.mapa.larg, z = (e.clientY - r.top) / r.width * j.cat.mapa.larg;
  return [...j.lotes.values()].find(l => x >= l.x && x < l.x + LOTE_L && z >= l.z && z < l.z + LOTE_P);
}
