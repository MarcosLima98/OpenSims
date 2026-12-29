import { Tela, luzDoDia } from './gl.js';
import { Malha } from './malha.js';
import { cadeia, escala, mover, mul, norm, ponto, rotY, sub, vet } from './mat.js';
import { modelo, TECIDOS } from './modelos.js';
import { ACESSORIOS, Boneco, CABELOS, CORPOS, ROUPAS, malhaAro } from './gente.js';
import { cobertos, LARG, LOTE_L, LOTE_P, malhaParedes, malhaPisos, malhaTelhado, naRua, PROF, terreno } from './cidade3d.js';
import { $, abrirMenu, aviso, caderneta, criacao, el, fala, fecharMenu, relogio } from './interface.js';
import { alternarMusica, batida, buzina, motor, toque } from './som.js';
import { alturaBanco, itensCarro, lugar } from './carros.js';
import { Volante } from './volante.js';
import { desenharMapa, loteNoMapa } from './mapa.js';

const cat = await (await fetch('catalogo.json')).json();
// ?perfil=2 permite jogar com outro personagem no mesmo navegador
const PERFIL = new URLSearchParams(location.search).get('perfil') || '', FICHA = 'opensim.ficha' + PERFIL + (cat.cidade ? '@' + cat.cidade : '');
{ const velha = 'pitangueira.ficha' + PERFIL, v = localStorage.getItem(velha); if (v && !cat.cidade && !localStorage.getItem(FICHA)) localStorage.setItem(FICHA, v); }   // personagem criado com o nome antigo do jogo
const canvas = $('#tela'); let tela;
try { tela = new Tela(canvas); } catch (e) { $('#caiu').hidden = false; $('#caiu p').textContent = e.message + ' Tente o Firefox ou o Chrome atualizados, com aceleração gráfica ligada.'; throw e; }
const j = { cat, voce: null, eu: null, minuto: 600, lotes: new Map(), objetos: new Map(), moradores: new Map(), carros: new Map(), enviar };
const cam = { x: 51, z: 28, yaw: 0.6, pitch: 0.75, dist: 20, seguir: true };
const MODOS = ['Paredes: auto', 'Paredes: altas', 'Paredes: baixas'];
let modo = 0, obra = null, chao = null, aro = tela.malha(malhaAro()), previa = null;
const cubo = tela.malha(new Malha().caixa(0, 0, 0, 1, 1, 1, '#ffffff', { q: 0 }));

// ---------- modelos ----------
const modelos = new Map();
const chaveObj = o => `${o.tipo}|${o.cor}|${o.est}`;
function malhaDe(tipo, cor, est = '') { const k = `${tipo}|${cor}|${est}`; if (!modelos.has(k)) modelos.set(k, tela.malha(modelo(tipo, cor, est, cat.objetos[tipo]))); return modelos.get(k); }
const tam = (tipo, rot) => { const c = cat.objetos[tipo]; return rot % 2 ? [c.d, c.w] : [c.w, c.d]; };
const matObj = (tipo, x, z, rot) => { const [w, d] = tam(tipo, rot); return mul(mover(x + w / 2, 0, z + d / 2), rotY(rot * Math.PI / 2)); };
let gruposSujos = true, grupos = [], bloqueio = new Set();
function agrupar() {
  gruposSujos = false; bloqueio = new Set();
  for (const o of j.objetos.values()) if (!cat.objetos[o.tipo].passa) { const [w, d] = tam(o.tipo, o.rot); for (let a = 0; a < w; a++) for (let b = 0; b < d; b++) bloqueio.add((o.x + a) + ',' + (o.z + b)); }
  const g = new Map();
  for (const o of j.objetos.values()) { if (obra?.mover === o.id) continue; const k = chaveObj(o); if (!g.has(k)) g.set(k, { malha: malhaDe(o.tipo, o.cor, o.est), ms: [] }); g.get(k).ms.push(matObj(o.tipo, o.x, o.z, o.rot)); }
  grupos = [...g.values()].map(({ malha, ms }) => { tela.instancias(malha, ms); return { malha, inst: true }; });
}
const miniaturas = {};
function foto(itens, alvo, dist, alt) {
  const w = canvas.width, h = canvas.height; tela.ajustar(128, 128);
  const luz = { ...luzDoDia(720), fundo: 0 }; luz.nevoa = [0, 0, 0];
  tela.desenhar({ de: [alvo[0] + dist * 0.45, alvo[1] + alt, alvo[2] + dist], para: alvo, fov: 0.55 }, luz, itens, [], 5, 1e4);
  const u = canvas.toDataURL(); tela.ajustar(w, h); return u;
}
const fotos = {}; let chaoFoto = null;
j.fotoCarro = (modelo, cor) => {
  const k = modelo + cor; if (fotos[k]) return fotos[k];
  const w = canvas.width, h = canvas.height; tela.ajustar(360, 210); const luz = luzDoDia(660); chaoFoto ||= tela.malha(new Malha().plano(-60, -60, 120, 120, 0, '#8f8b85', -5));
  tela.desenhar({ de: [3.1, 1.75, 4.0], para: [0, 0.58, 0], fov: 0.5 }, luz, [{ malha: chaoFoto }, ...itensCarro(tela, cat, { id: 0, modelo, cor, x: 0, z: 0, rot: 0.1, vel: 0 }, 0.016)], [], 5, 40);
  fotos[k] = canvas.toDataURL(); tela.ajustar(w, h); return fotos[k];
};
function fotografar() {
  for (const [k, o] of Object.entries(cat.objetos)) if (!o.publico) { const t = Math.max(o.w, o.d, o.h); miniaturas[k] = foto([{ malha: malhaDe(k, 0, k === 'canteiro' ? 'maduro' : '') }], [0, o.h * 0.45, 0], t * 2.4 + 0.4, t * 1.1); }
}

// ---------- lotes ----------
function montarLote(d) { d.paredes = d.paredes.filter(p => p[2] >= 0 && p[2] < 1000 && (p[0] === 'h' || p[0] === 'v')); d.pisos = d.pisos.filter(p => p[1] >= 0 && p[1] < 1000);
  const v = j.lotes.get(d.id); if (v) for (const k of ['gPiso', 'gAlta', 'gBaixa', 'gTeto']) tela.apagar(v[k]);
  d.cob = cobertos(d); d.gPiso = tela.malha(malhaPisos(d, cat)); d.gAlta = tela.malha(malhaParedes(d, cat, true));
  d.gBaixa = tela.malha(malhaParedes(d, cat, false)); d.gTeto = tela.malha(malhaTelhado(d, d.cob, cat)); j.lotes.set(d.id, d);
}
const passaCarro = (x, z) => { if (x < 0 || z < 0 || x >= LARG || z >= PROF || bloqueio.has(x + ',' + z)) return false; const l = loteEm(x, z); if (!l) return true; if (!l.baias) return false; const zl = l.norte ? z - l.z : LOTE_P - 1 - (z - l.z); return x - l.x < 6 && zl >= 12; };
const direcao = new Volante(passaCarro, (x, z) => naRua(cat.mapa, x, z) || !!loteEm(x, z) || [...j.lotes.values()].some(l => x > l.x + 13.8 && x < l.x + 16.2 && z >= l.z && z < l.z + LOTE_P));
const meuCarro = () => j.eu?.carro ? j.carros.get(j.eu.carro[0]) : null, dirigindo = () => j.eu?.carro?.[1] === 0;
const dentro = (l, x, z) => x >= l.x && x < l.x + LOTE_L && z >= l.z && z < l.z + LOTE_P;
const loteEm = (x, z) => [...j.lotes.values()].find(l => dentro(l, x, z));
const abertoVista = l => modo === 2 || (modo === 0 && dentro(l, cam.x, cam.z)) || (obra && l.id === j.eu.casa);

// ---------- rede ----------
let ws, tentar = 1, encerrado = false, ficha = null;
function enviar(d) { if (ws?.readyState === 1) ws.send(JSON.stringify(d)); }
function conectar() {
  ws = new WebSocket(`${location.protocol === 'https:' ? 'wss' : 'ws'}://${location.host}/ws`);
  ws.onopen = () => { const token = localStorage.getItem(FICHA); if (token) enviar({ t: 'entrar', token }); else mostrarCriacao(); };
  ws.onmessage = e => { const [t, ...a] = JSON.parse(e.data); receber[t]?.(...a); };
  ws.onclose = () => { if (encerrado) return; $('#caiu').hidden = false; $('#caiu p').textContent = 'A conexão com a cidade caiu. Tentando de novo…'; setTimeout(conectar, Math.min(10000, 1000 * tentar++)); };
}
setInterval(() => enviar({ t: 'ping' }), 25000);
function morador(d) {
  const v = j.moradores.get(d.id);
  if (v) { v.casa = d.casa; return v; }
  const m = { ...d, x: 0, y: 0, z: 0, rot: 0, ax: null, carro: 0, assento: 0, pose: 'parado', icone: '', boneco: new Boneco(tela, d.ap) };
  m.n = el('span', { className: 'n', textContent: d.nome }); m.i = el('span', { className: 'i' }); m.f = el('span', { className: 'f', hidden: true });
  m.et = el('div', { className: 'et' + (d.id === j.voce ? ' eu' : '') }, el('div', {}, m.f, m.i, m.n)); $('#etiquetas').append(m.et);
  j.moradores.set(d.id, m); return m;
}
function tirar(id) { const m = j.moradores.get(id); if (!m) return; m.boneco.apagar(); m.et.remove(); j.moradores.delete(id); }
// guarda de onde e para onde vai: entre dois avisos do servidor o movimento é contínuo
const rumo = (m, a) => { const t = performance.now(), dt = Math.min(420, Math.max(160, t - (m.t0 || 0))); Object.assign(m, { de: { x: m.x, y: m.y, z: m.z, rot: m.rot }, para: a, t0: t, dur: dt < 400 ? dt * 0.9 + 24 : 205 }); };
const seguirRumo = m => { if (!m.para) return; const k = Math.min(1, (performance.now() - m.t0) / m.dur); m.x = m.de.x + (m.para.x - m.de.x) * k; m.z = m.de.z + (m.para.z - m.de.z) * k; if (m.para.y !== undefined) m.y = m.de.y + (m.para.y - m.de.y) * k; };
function posicao([id, x, y, z, rot, pose, icone, carro, assento]) {
  const m = j.moradores.get(id); if (!m) return;
  const longe = Math.hypot(m.x - x, m.z - z) > 6, mudou = m.carro !== carro;
  Object.assign(m, { ax: x, arot: rot, pose, icone, carro, assento }); rumo(m, { x, y, z, rot });
  if (m.novo !== false || (longe && !carro) || mudou) Object.assign(m, { x, y, z, rot, novo: false, para: { x, y, z, rot }, de: { x, y, z, rot } });
}
function carro(d) { const v = j.carros.get(d.id); if (v) { Object.assign(v, { cor: d.cor, lote: d.lote }); if (!(dirigindo() && v === meuCarro())) rumo(v, { x: d.x, z: d.z, rot: d.rot }); } else j.carros.set(d.id, { ...d, dir: 0 }); }
function posCarro([id, x, z, rot, vel]) {
  const c = j.carros.get(id); if (!c || (c === meuCarro() && dirigindo() && direcao.ativo)) return;
  if (Math.hypot(c.x - x, c.z - z) > 9) Object.assign(c, { x, z, rot }); rumo(c, { x, z, rot }); c.vel = vel; c.arot = rot;
}
const objeto = ([id, tipo, x, z, rot, lote, cor, est, andar]) => { if (andar) return; /* este cliente só mostra o térreo */ j.objetos.set(id, { id, tipo, x, z, rot, lote, cor, est }); gruposSujos = true; };
const receber = {
  mundo(d) {
    tentar = 1; $('#caiu').hidden = true;
    if (d.token) localStorage.setItem(FICHA, d.token);
    [...j.moradores.keys()].forEach(tirar); j.objetos.clear(); j.carros.clear(); fecharObra(); direcao.ativo = false;
    Object.assign(j, { voce: d.voce, minuto: d.minuto, eu: d.eu });
    tela.apagar(chao); chao = tela.malha(terreno(cat.mapa, d.lotes)); d.carros.forEach(carro);
    d.lotes.forEach(montarLote); d.objetos.forEach(objeto); d.moradores.forEach(morador); d.pos.forEach(posicao);
    const eu = j.moradores.get(j.voce); previa?.apagar(); previa = null;
    $('#entrada').hidden = true; $('#jogo').hidden = false; $('#nome').textContent = eu.nome;
    $('#retrato').src = foto(new Boneco(tela, eu.ap).itens(0, 0, 0, 0.25, 'parado', 1), [0, 1.5, 0], 1.05, 0.1);
    if (!Object.keys(miniaturas).length) fotografar();
    Object.assign(cam, { x: eu.x, z: eu.z, yaw: loteEm(eu.x, 0) && j.lotes.get(d.eu.casa)?.norte === false ? Math.PI - 0.5 : 0.5, pitch: 0.62, dist: 19, seguir: true });
    if (d.token) $('#ajuda').showModal();
    fala(null, d.eu.casa == null ? 'As casas estão ocupadas. Faça amizade e alguém pode convidar você para morar junto.' : 'Boas-vindas à cidade!');
    $('#mods-aqui').textContent = cat.mods?.length ? 'Mods desta cidade: ' + cat.mods.map(m => m.nome).join(', ') + '.' : '';
    caderneta(j); textos();
  },
  sem_ficha() { localStorage.removeItem(FICHA); mostrarCriacao(); },
  erro(t) { if (j.voce === null) { $('#f-erro').textContent = t; return; } encerrado = true; $('#caiu').hidden = false; $('#caiu p').textContent = t; },
  aviso(t) { aviso(t); toque(62); },
  t(min, pos, carros) { j.minuto = min; carros.forEach(posCarro); pos.forEach(posicao); },
  eu(d) { const antes = j.eu?.carro; j.eu = d; if (!!antes !== !!d.carro) aoTrocarDeCarro(d.carro); caderneta(j); textos(); },
  carro, fora_carro(ids) { ids.forEach(i => j.carros.delete(i)); },
  carro_volta(id, x, z, rot) { const c = j.carros.get(id); if (c) { Object.assign(c, { x, z, rot, vel: 0, para: null }); direcao.v = 0; } },
  buzina(id) { const c = j.carros.get(id), eu = j.moradores.get(j.voce); if (c && eu && Math.hypot(c.x - eu.x, c.z - eu.z) < 45) buzina(); },
  mor(d) { const novo = !j.moradores.has(d.id); morador(d); if (novo && d.id !== j.voce) fala(null, `${d.nome} chegou.`); },
  saiu(id) { const m = j.moradores.get(id); if (m) fala(null, `${m.nome} foi embora.`); tirar(id); },
  lote: montarLote,
  objs(l) { l.forEach(objeto); },
  fora(ids) { ids.forEach(i => j.objetos.delete(i)); gruposSujos = true; },
  chat(id, nome, texto) { fala(nome, texto); const m = j.moradores.get(id); if (m) { m.f.textContent = texto; m.f.hidden = false; clearTimeout(m.tf); m.tf = setTimeout(() => { m.f.hidden = true; }, 6500); } },
  balao(id, ic) { const m = j.moradores.get(id); if (m) { const r = el('span', { className: 'r', textContent: ic }); m.et.firstChild.prepend(r); setTimeout(() => r.remove(), 1800); if (id === j.voce) toque(74, 78, 81); } },
  convite(c) { $('#convite').hidden = !c; if (c) { $('#convite p').textContent = `${c.icone} ${c.de} quer: ${c.nome.toLowerCase()}.`; toque(69, 76); } },
};
document.querySelectorAll('#convite button').forEach(b => { b.onclick = () => { $('#convite').hidden = true; enviar({ t: 'resposta', sim: b.dataset.s === '1' }); }; });
function mostrarCriacao() {
  $('#caiu').hidden = true; j.voce = null; $('#jogo').hidden = true; $('#entrada').hidden = false; $('#f-nome').focus();
  if (!$('#f-opcoes').children.length) criacao(cat, { CABELOS, ROUPAS, CORPOS, ACESSORIOS }, ap => { previa?.apagar(); previa = new Boneco(tela, ap); ficha = ap; }, d => enviar({ t: 'criar', ...d }));
  else if (!previa) previa = new Boneco(tela, ficha);
}

// ---------- câmera e escolha ----------
const olho = () => [cam.x + Math.sin(cam.yaw) * Math.cos(cam.pitch) * cam.dist, 0.9 + Math.sin(cam.pitch) * cam.dist, cam.z + Math.cos(cam.yaw) * Math.cos(cam.pitch) * cam.dist];
const FOV = 0.7;
function raio(px, py) {
  const de = olho(), f = norm(sub([cam.x, 0.9, cam.z], de)), d = norm(vet(f, [0, 1, 0])), c = vet(d, f), t = Math.tan(FOV / 2);
  const u = (px / innerWidth * 2 - 1) * t * innerWidth / innerHeight, v = (1 - py / innerHeight * 2) * t;
  return { de, dir: norm(f.map((k, i) => k + d[i] * u + c[i] * v)) };
}
function noChao(px, py) { const { de, dir } = raio(px, py); if (dir[1] > -0.01) return null; const t = -de[1] / dir[1]; return [de[0] + dir[0] * t, de[2] + dir[2] * t]; }
function caixa({ de, dir }, a, b) {
  let t0 = 0, t1 = 1e9;
  for (let i = 0; i < 3; i++) { const x = (a[i] - de[i]) / dir[i], y = (b[i] - de[i]) / dir[i]; t0 = Math.max(t0, Math.min(x, y)); t1 = Math.min(t1, Math.max(x, y)); }
  return t0 <= t1 ? t0 : null;
}
function escolher(px, py, { gente = true, filtro = () => true } = {}) {
  const r = raio(px, py); let melhor = null;
  const testa = (t, d) => { if (t !== null && (!melhor || t < melhor.t)) melhor = { t, ...d }; };
  if (gente) for (const m of j.moradores.values()) { const h = m.pose === 'deitar' ? 0.5 : 1.7, w = m.pose === 'deitar' ? 0.6 : 0.3, y = m.pose === 'sentar' ? 0 : m.y; testa(caixa(r, [m.x - w, y, m.z - w], [m.x + w, y + h, m.z + w]), { mor: m }); }
  for (const o of j.objetos.values()) {
    const c = cat.objetos[o.tipo]; if (!filtro(o, c)) continue;
    const l = j.lotes.get(o.lote); if (l && l.cob.has(o.x + ',' + o.z) && !abertoVista(l)) continue;
    const [w, d] = tam(o.tipo, o.rot); testa(caixa(r, [o.x + 0.05, 0, o.z + 0.05], [o.x + w - 0.05, c.h, o.z + d - 0.05]), { obj: o });
  }
  if (gente) for (const c of j.carros.values()) { if (c === meuCarro()) continue; const f = cat.carros[c.modelo].forma, s = Math.abs(Math.sin(c.rot)), k = Math.abs(Math.cos(c.rot)), w = (f.larg * k + f.comp * s) / 2, d = (f.larg * s + f.comp * k) / 2; testa(caixa(r, [c.x - w, 0.1, c.z - d], [c.x + w, 1.4, c.z + d]), { carro: c }); }
  return melhor;
}
function clicar(px, py) {
  const a = escolher(px, py, { filtro: (o, c) => c.acoes.length });
  if (meuCarro() && !dirigindo()) return abrirMenu(px, py, 'Você está de carona', null, [{ icone: '🚪', nome: 'Descer quando parar', faz: () => enviar({ t: 'sair_carro' }) }]);
  if (a?.mor) return menuPessoa(px, py, a.mor);
  if (a?.carro) return menuCarro(px, py, a.carro);
  if (a?.obj) return menuObjeto(px, py, a.obj);
  const g = noChao(px, py); if (!g) return;
  const x = Math.floor(g[0]), z = Math.floor(g[1]); if (x < 0 || z < 0 || x >= LARG || z >= PROF) return;
  const l = loteEm(x, z), rua = cat.mapa.ruas.reduce((a, b) => Math.abs(b - z) < Math.abs(a - z) ? b : a);
  abrirMenu(px, py, l?.nome || (naRua(cat.mapa, x, z) && cat.mapa.nomes[rua]) || 'Gramado', l?.lugar ? empregoDe(l) : null, [{ icone: meuCarro() ? '🚗' : '👣', nome: 'Ir até aqui', faz: () => enviar({ t: 'andar', x, z }) }]);
}
const empregoDe = l => Object.values(cat.carreiras).filter(c => c.lugar === l.lugar).map(c => `Carreira aqui: ${c.nome}`).join('. ') || null;
const donos = c => j.lotes.get(c.lote)?.nome || '';
function menuCarro(px, py, c) {
  const d = cat.carros[c.modelo], meu = c.lote === j.eu.casa, motorista = [...j.moradores.values()].some(m => m.carro === c.id && m.assento === 0);
  abrirMenu(px, py, d.nome, meu ? 'Da sua casa' : donos(c), [
    meu && !motorista ? { icone: '🚗', nome: 'Dirigir', faz: () => enviar({ t: 'entrar_carro', id: c.id }) } : motorista ? { icone: '🙋', nome: 'Pegar carona', faz: () => enviar({ t: 'entrar_carro', id: c.id }) } : null,
    meu ? { icone: '🎨', nome: 'Pintar', nota: 'custa 60', nao: j.eu.dinheiro < 60 ? 'faltam pitangas' : '', faz: () => j.pintarCarro(c) } : null,
    meu ? { icone: '⛽', nome: 'Encher o tanque', nota: `${j.eu.tanques[c.id] ?? 100}%`, faz: () => enviar({ t: 'carro', op: 'abastecer', id: c.id }) } : null].filter(Boolean));
}
const janela = (titulo, texto, itens) => { $('#l-titulo').textContent = titulo; $('#l-texto').textContent = texto; $('#l-itens').replaceChildren(...itens); if (!$('#loja').open) $('#loja').showModal(); };
j.mostrar = (x, z) => { Object.assign(cam, { x, z, seguir: false, dist: Math.min(cam.dist, 24) }); };
const amostras = (atual, faz) => el('div', { className: 'fichas' }, ...cat.pinturas.map((c, i) => el('button', { className: 'cor', style: `background:${c}`, 'aria-label': `Cor ${i + 1}`, 'aria-pressed': i === atual, onclick: () => faz(i) })));
j.pintarCarro = c => { const img = el('img', { src: j.fotoCarro(c.modelo, c.cor), alt: '' }); let cor = c.cor; const pinta = i => { cor = i; img.src = j.fotoCarro(c.modelo, i); const f = amostras(i, pinta); card.children[1].replaceWith(f); };
  const card = el('div', { className: 'modelo' }, img, amostras(cor, pinta), el('button', { textContent: 'Pintar por 60', onclick: () => { enviar({ t: 'carro', op: 'pintar', id: c.id, cor }); $('#loja').close(); } })); janela(`Pintar ${cat.carros[c.modelo].nome}`, 'Escolha a cor.', [card]); };
j.abrirLoja = () => {
  const lista = Object.entries(cat.carros).sort((a, b) => a[1].preco - b[1].preco), med = (n, v) => [el('span', { textContent: n }), el('div', { className: 'barra' }, el('i', { style: `width:${v}%` }))];
  janela('Garagem Pé na Tábua', `Você tem ${j.eu.dinheiro.toLocaleString('pt-BR')} pitangas. Entregamos na vaga ao lado da sua casa.`, lista.map(([k, c], n) => {
    let cor = n % cat.pinturas.length; const img = el('img', { src: j.fotoCarro(k, cor), alt: '' }), falta = c.preco - j.eu.dinheiro, pinta = i => { cor = i; img.src = j.fotoCarro(k, i); card.children[3].replaceWith(amostras(i, pinta)); };
    const card = el('div', { className: 'modelo' }, img, el('h3', {}, c.nome, el('span', { textContent: c.preco.toLocaleString('pt-BR') })), el('p', { textContent: `${c.desc} ${c.lugares} lugares.` }), amostras(cor, pinta),
      el('div', { className: 'med' }, ...med('Velocidade', c.vmax / 15 * 100), ...med('Arranque', c.acel / 7.5 * 100), ...med('Economia', (1.7 - (c.gasto || 1)) * 90), ...med('Na grama', (c.grama || 0.5) * 100)),
      el('button', { textContent: falta > 0 ? `Faltam ${falta.toLocaleString('pt-BR')}` : 'Comprar', disabled: falta > 0, onclick: () => { enviar({ t: 'carro', op: 'comprar', modelo: k, cor }); $('#loja').close(); } })); return card; }));
};
// ---------- mapa ----------
let noMapa = null;
function abrirMapa() { fecharMenu(); $('#mapa').showModal(); noMapa = null; }
$('#m-tela').onmousemove = e => { noMapa = loteNoMapa(e.currentTarget, j, e)?.id ?? null; };
$('#m-tela').onclick = e => { const l = loteNoMapa(e.currentTarget, j, e); if (!l) return; $('#mapa').close(); enviar({ t: 'andar', x: l.x + (l.lugar && l.baias ? 8 : 7), z: l.norte ? l.z + 17 : l.z - 2 }); cam.seguir = true; };
document.querySelectorAll('[data-fecha]').forEach(b => { b.onclick = () => b.closest('dialog').close(); });
// ---------- volante ----------
let camLivre = 0, mandado = 0;
function aoTrocarDeCarro(c) {
  $('#volante').hidden = !c; $('#fila').style.bottom = c ? '100px' : ''; direcao.ativo = false; motor(null);
  if (c) { fecharObra(); cam.seguir = true; const v = j.carros.get(c[0]); $('#v-nome').textContent = cat.carros[v?.modelo]?.nome || ''; Object.assign(cam, { dist: Math.min(cam.dist, 12), pitch: 0.36 }); camLivre = 0; if (v) direcao.comecar(v); }
  else Object.assign(cam, { dist: Math.max(cam.dist, 16), pitch: Math.max(cam.pitch, 0.6) });
}
function dirigir(dt) {
  const c = meuCarro(); if (!c) return;
  const def = cat.carros[c.modelo], volante = ['w', 'a', 's', 'd', 'arrowup', 'arrowdown', 'arrowleft', 'arrowright'].some(k => teclas.has(k)), auto = j.eu.fila.length > 0, tq = j.eu.tanques[c.id] ?? 100;
  if (dirigindo()) {
    if (!direcao.ativo && volante) { direcao.ativo = true; direcao.comecar(c); c.para = null; mandado = 0; }
    if (direcao.ativo) {
      const outros = [...j.carros.values()].filter(o => o !== c), gente = [...j.moradores.values()].filter(m => !m.carro && m.ax !== null);
      const r = direcao.passo(c, def, teclas, dt, outros, gente, tq); if (r === 'batida') batida();
      const t = performance.now(); if (t - mandado > 110 && (Math.abs(direcao.v) > 0.02 || c.enviou)) { mandado = t; c.enviou = Math.abs(direcao.v) > 0.02; enviar({ t: 'volante', x: +c.x.toFixed(3), z: +c.z.toFixed(3), rot: +c.rot.toFixed(3), v: +direcao.v.toFixed(2) }); }
    }
  }
  const v = Math.abs(c.vel || 0); motor(v / def.vmax, teclas.has('w') || teclas.has('arrowup'));
  $('#v-num').textContent = Math.round(v * 3.6); const b = $('#v-tanque'); b.style.width = tq + '%'; b.className = tq < 15 ? 'b' : tq < 40 ? 'm' : '';
  $('#v-dica').textContent = !dirigindo() ? 'Você está de carona' : direcao.ativo ? (tq <= 0 ? 'Tanque vazio: vai devagar' : direcao.espera > 0.4 ? 'Tem gente na frente' : '') : auto ? 'Indo sozinho. W assume o volante' : 'W A S D para dirigir';
  $('#v-abastecer').hidden = !dirigindo() || tq > 90; $('#v-buzina').hidden = !dirigindo(); $('#v-sair').disabled = v > 0.8;
  camLivre = Math.max(0, camLivre - dt); if (v > 1 && !camLivre) cam.yaw = angulo(cam.yaw, c.rot + Math.PI, Math.min(1, dt * 2.2));
}
$('#v-sair').onclick = () => enviar({ t: 'sair_carro' }); $('#v-buzina').onclick = () => enviar({ t: 'buzina' });
$('#v-abastecer').onclick = () => { const c = meuCarro(); if (c) enviar({ t: 'carro', op: 'abastecer', id: c.id }); };
const faltaDinheiro = c => c.custo && j.eu.dinheiro < c.custo ? 'faltam pitangas' : '';
function menuObjeto(px, py, o) {
  const ACABOU = { vazio: 'Terra vazia', plantado: 'Crescendo', regado: 'Regado, crescendo rápido', maduro: 'Pronto para colher', quebrado: 'Com defeito' };
  abrirMenu(px, py, cat.objetos[o.tipo].nome, ACABOU[o.est] || '', cat.objetos[o.tipo].acoes.filter(a => cat.acoes[a].estado ? cat.acoes[a].estado[0] === o.est : o.est !== 'quebrado')
    .map(a => { const c = cat.acoes[a]; return { icone: c.icone, nome: c.nome, nota: c.paga ? 'rende pitangas' : c.custo ? `custa ${c.custo}` : '', nao: faltaDinheiro(c), faz: () => enviar({ t: 'acao', tipo: 'obj', acao: a, alvo: o.id }) }; }));
}
function menuPessoa(px, py, m) {
  if (m.carro) { const c = j.carros.get(m.carro); if (c) return menuCarro(px, py, c); }
  if (m.id === j.voce) return abrirMenu(px, py, m.nome, 'Você', [{ icone: '🎥', nome: 'Seguir com a câmera', faz: () => { cam.seguir = true; } }]);
  const r = j.eu.rel[m.id] || 0;
  abrirMenu(px, py, m.nome, m.npc ? 'Vizinhança' : 'Jogador(a)', Object.entries(cat.sociais).filter(([, c]) => !c.so_fase && !c.romance && !(c.so_jogador && (m.npc || m.casa === j.eu.casa || j.eu.casa == null)))
    .filter(([, c]) => r <= (c.max ?? 100))
    .map(([a, c]) => ({ icone: c.icone, nome: c.nome, nao: r < c.min ? `amizade ${c.min}` : faltaDinheiro(c), faz: () => enviar({ t: 'acao', tipo: 'social', acao: a, alvo: m.id }) })));
}

// ---------- reforma ----------
const ABAS_OBRA = { ...cat.categorias, estrutura: 'Paredes', pisos: 'Pisos' };
let abaObra = 'descanso', corAtual = 0;
const meuLote = () => j.lotes.get(j.eu?.casa);
function abrirObra() {
  if (!meuLote()) return aviso('Você ainda não tem casa para reformar.'); if (meuCarro()) return aviso('Saia do carro para reformar.');
  obra = { rot: 0 }; $('#obra').hidden = false; $('#fila').hidden = true; $('#b-obra span').textContent = 'Concluir'; fecharMenu();
  const l = meuLote(); if (!dentro(l, cam.x, cam.z)) Object.assign(cam, { x: l.x + 7, z: l.z + 8 }); cam.seguir = false; pintarObra();
}
function fecharObra() { if (!obra) return; obra = null; gruposSujos = true; $('#obra').hidden = true; $('#fila').hidden = false; $('#b-obra span').textContent = 'Reformar'; }
function ferramenta(f) { const tinha = obra.mover; obra = { rot: obra.rot, ...f }; if (tinha || f.mover) gruposSujos = true; pintarObra(); }
function pintarObra() {
  $('#o-abas').replaceChildren(...Object.entries(ABAS_OBRA).map(([k, n]) => el('button', { textContent: n, 'aria-pressed': abaObra === k, onclick: () => { abaObra = k; ferramenta({}); } })));
  const b = (ativo, img, nome, preco, f) => el('button', { 'aria-pressed': !!ativo, onclick: () => ferramenta(ativo ? {} : f) }, img, nome, preco != null ? el('span', {}, el('i', { className: 'pit', style: 'width:13px;height:13px;vertical-align:-2px' }), ' ' + preco) : null);
  const am = c => el('span', { className: 'am', style: `background:${c}` }), P = cat.precos;
  let itens = [], dica = 'Clique em um móvel da sua casa para mover, girar ou vender.';
  if (abaObra === 'estrutura') {
    itens = [b(obra.f === 'parede', am(cat.tintas[corAtual]), 'Parede', P.parede, { f: 'parede' }), b(obra.f === 'porta', am('#3f8f86'), 'Porta', P.porta, { f: 'porta' }), b(obra.f === 'janela', am('#b9dbe0'), 'Janela', P.janela, { f: 'janela' }),
      b(obra.f === 'derrubar', am('repeating-linear-gradient(45deg,#c93a28 0 6px,#fbf4e4 6px 12px)'), 'Derrubar', null, { f: 'derrubar' }),
      ...cat.tintas.map((c, i) => b(obra.f === 'pintar' && corAtual === i, am(c), 'Pintar', P.pintura, { f: 'pintar', cor: i }))];
    if (obra.f === 'pintar') corAtual = obra.cor;
    dica = { parede: 'Arraste em linha reta para erguer paredes.', porta: 'Clique em uma parede para abrir uma porta.', janela: 'Clique em uma parede para abrir uma janela.', derrubar: 'Clique ou arraste sobre as paredes para derrubar.', pintar: 'Clique ou arraste sobre as paredes para pintar.' }[obra.f] || 'O telhado aparece sozinho sobre cômodos fechados.';
  } else if (abaObra === 'pisos') {
    itens = [...Object.entries(cat.pisos).map(([k, p]) => b(obra.piso === k, am(p.cor), p.nome, p.preco ?? P.piso, { f: 'piso', piso: k })), b(obra.f === 'piso' && !obra.piso, am('#86b35c'), 'Tirar piso', null, { f: 'piso', piso: null })];
    dica = 'Arraste para cobrir uma área.';
  } else {
    itens = Object.entries(cat.objetos).filter(([, o]) => o.cat === abaObra && !o.publico).map(([k, o]) => b(obra.tipo === k, el('img', { src: miniaturas[k], alt: '' }), o.nome, o.preco, { f: 'por', tipo: k, cor: obra.cor || 0 }));
    if (obra.f === 'por') dica = 'Clique para colocar. R gira, C troca a cor, Esc larga.';
  }
  const rolagem = $('#o-itens').scrollLeft; $('#o-itens').replaceChildren(...itens); $('#o-itens').scrollLeft = rolagem; $('#o-dica').textContent = dica;
}
function cantoObj(tipo, g) { const [w, d] = tam(tipo, obra.rot); return [Math.round(g[0] - w / 2), Math.round(g[1] - d / 2)]; }
function arestaPerto([x, z]) { const fx = x - Math.floor(x), fz = z - Math.floor(z), dx = Math.min(fx, 1 - fx), dz = Math.min(fz, 1 - fz); return dx < dz ? ['v', Math.round(x), Math.floor(z)] : ['h', Math.floor(x), Math.round(z)]; }
function trecho(a, b) {
  const [x0, z0] = a.map(Math.round), [x1, z1] = b.map(Math.round), r = [];
  if (Math.abs(x1 - x0) >= Math.abs(z1 - z0)) for (let x = Math.min(x0, x1); x < Math.max(x0, x1); x++) r.push(['h', x, z0]);
  else for (let z = Math.min(z0, z1); z < Math.max(z0, z1); z++) r.push(['v', x0, z]);
  return r;
}
const noLote = (l, o, x, z) => x >= l.x && z >= l.z && x <= l.x + LOTE_L - (o === 'h' ? 1 : 0) && z <= l.z + LOTE_P - (o === 'v' ? 1 : 0);
const temParede = (l, a) => l.paredes.find(p => p[0] === a[0] && p[1] === a[1] && p[2] === a[2]);
function arestasObra() {
  const l = meuLote(), g = obra.g; if (!g) return [];
  let r;
  if (obra.f === 'parede') r = obra.ini ? trecho(obra.ini, g) : [];
  else if (obra.ini && (obra.f === 'derrubar' || obra.f === 'pintar')) { r = obra.pega ||= []; const a = arestaPerto(g); if (temParede(l, a) && !r.some(b => b.join() === a.join())) r.push(a); }
  else r = [arestaPerto(g)].filter(a => temParede(l, a));
  return r.filter(a => noLote(l, ...a)).slice(0, 64);
}
function quadradosObra() {
  const l = meuLote(), g = obra.g; if (!g) return [];
  const a = (obra.ini || g).map(Math.floor), b = g.map(Math.floor), r = [];
  for (let x = Math.max(l.x, Math.min(a[0], b[0])); x <= Math.min(l.x + LOTE_L - 1, Math.max(a[0], b[0])); x++)
    for (let z = Math.max(l.z, Math.min(a[1], b[1])); z <= Math.min(l.z + LOTE_P - 1, Math.max(a[1], b[1])); z++) r.push([x, z]);
  return r;
}
function cabe(tipo, x, z) {
  const l = meuLote(), [w, d] = tam(tipo, obra.rot), passa = !!cat.objetos[tipo].passa;
  if (x < l.x || z < l.z || x + w > l.x + LOTE_L || z + d > l.z + LOTE_P) return false;
  for (const o of j.objetos.values()) { if (o.id === obra.mover || !!cat.objetos[o.tipo].passa !== passa) continue; const [ow, od] = tam(o.tipo, o.rot); if (x < o.x + ow && x + w > o.x && z < o.z + od && z + d > o.z) return false; }
  return !l.paredes.some(([o, px, pz]) => o === 'v' ? px > x && px < x + w && pz >= z && pz < z + d : pz > z && pz < z + d && px >= x && px < x + w);
}
function soltarObra(px, py) {
  const f = obra.f, g = obra.g;
  if (!f) {
    const l = meuLote(), a = escolher(px, py, { gente: false, filtro: o => o.lote === l.id }); if (!a) return;
    const o = a.obj, c = cat.objetos[o.tipo], op = d => enviar({ t: 'construir', id: o.id, ...d });
    return abrirMenu(px, py, c.nome, null, [{ icone: '✋', nome: 'Mover', faz: () => { obra.rot = o.rot; ferramenta({ f: 'por', tipo: o.tipo, cor: o.cor, mover: o.id }); } },
      { icone: '🔄', nome: 'Girar', faz: () => op({ op: 'mover', x: o.x, z: o.z, rot: (o.rot + 1) % 4 }) },
      { icone: '🏷️', nome: 'Vender', nota: `+${Math.round(c.preco * 0.7)}`, faz: () => op({ op: 'vender' }) }]);
  }
  if (!g) return;
  if (f === 'por') {
    const [x, z] = cantoObj(obra.tipo, g); if (!cabe(obra.tipo, x, z)) { obra.ini = null; return toque(50); }
    enviar({ t: 'construir', op: obra.mover ? 'mover' : 'comprar', id: obra.mover, tipo: obra.tipo, x, z, rot: obra.rot, cor: obra.cor || 0 }); toque(62, 67);
    if (obra.mover) ferramenta({});
  } else if (f === 'piso') { const lista = quadradosObra(); if (lista.length) enviar({ t: 'construir', op: 'pisos', tipo: obra.piso, lista }); toque(64); }
  else { const lista = arestasObra(); if (lista.length) enviar({ t: 'construir', op: 'paredes', tipo: { parede: 1, porta: 2, janela: 3, derrubar: 0, pintar: 4 }[f], cor: corAtual, lista }); toque(57); }
  if (obra) { obra.ini = null; obra.pega = null; }
}
function itensObra() {
  if (!obra?.g) return [];
  const r = [], bom = [0.45, 0.85, 0.4, 0.55], mau = [0.9, 0.2, 0.15, 0.7];
  if (obra.f === 'por') { const [x, z] = cantoObj(obra.tipo, obra.g); r.push({ malha: malhaDe(obra.tipo, obra.cor || 0, obra.tipo === 'canteiro' ? 'vazio' : ''), m: matObj(obra.tipo, x, z, obra.rot), tinta: cabe(obra.tipo, x, z) ? [...bom.slice(0, 3), 0.3] : mau, alfa: 0.85 }); }
  else if (obra.f === 'piso') for (const [x, z] of quadradosObra()) r.push({ malha: cubo, m: cadeia(mover(x + 0.5, 0.03, z + 0.5), escala(0.96, 0.03, 0.96)), tinta: [...bom.slice(0, 3), 1], alfa: 0.6 });
  else if (obra.f) {
    for (const [o, x, z] of arestasObra()) r.push({ malha: cubo, m: cadeia(mover(o === 'h' ? x + 0.5 : x, 0, o === 'h' ? z : z + 0.5), o === 'h' ? escala(1, 1.2, 0.2) : escala(0.2, 1.2, 1)), tinta: obra.f === 'derrubar' ? [...mau.slice(0, 3), 1] : [...bom.slice(0, 3), 1], alfa: 0.7 });
    if (obra.f === 'parede') r.push({ malha: cubo, m: cadeia(mover(Math.round(obra.g[0]), 0, Math.round(obra.g[1])), escala(0.16, 0.6, 0.16)), tinta: [0.9, 0.65, 0.2, 1], alfa: 0.9 });
  }
  return r;
}

// ---------- entrada ----------
const teclas = new Set(); let arrasto = null;
canvas.addEventListener('contextmenu', e => e.preventDefault());
canvas.addEventListener('pointerdown', e => {
  canvas.setPointerCapture(e.pointerId); canvas.focus(); fecharMenu();
  arrasto = { x: e.clientX, y: e.clientY, px: e.clientX, py: e.clientY, b: e.button, andou: false };
  if (obra?.f && e.button === 0) { obra.g = obra.ini = noChao(e.clientX, e.clientY); arrasto.obra = true; }
});
canvas.addEventListener('pointermove', e => {
  if (obra) obra.g = noChao(e.clientX, e.clientY);
  if (!arrasto || arrasto.obra || j.voce === null) return;
  const dx = e.clientX - arrasto.px, dy = e.clientY - arrasto.py;
  if (!arrasto.andou && Math.hypot(e.clientX - arrasto.x, e.clientY - arrasto.y) < 5) return;
  arrasto.andou = true; arrasto.px = e.clientX; arrasto.py = e.clientY;
  if (arrasto.b === 0) { const k = cam.dist * 0.0011 * 900 / innerHeight; panear(-dx * k, -dy * k * 1.3); }
  else { camLivre = 3; cam.yaw -= dx * 0.006; cam.pitch = Math.max(0.12, Math.min(1.45, cam.pitch + dy * 0.005)); }
});
canvas.addEventListener('pointerup', e => {
  const a = arrasto; arrasto = null; if (!a || j.voce === null) return;
  if (a.b === 0 && obra && (a.obra || !a.andou)) soltarObra(e.clientX, e.clientY); else if (a.b === 0 && !a.andou) clicar(e.clientX, e.clientY);
});
canvas.addEventListener('wheel', e => { e.preventDefault(); cam.dist = Math.max(3.5, Math.min(85, cam.dist * Math.exp(Math.sign(e.deltaY) * 0.12))); }, { passive: false });
function panear(d, f) { cam.seguir = false; const s = Math.sin(cam.yaw), c = Math.cos(cam.yaw); cam.x = Math.max(0, Math.min(LARG, cam.x + d * c + f * s)); cam.z = Math.max(0, Math.min(PROF, cam.z - d * s + f * c)); }
addEventListener('keydown', e => {
  if (e.target.matches('input') || j.voce === null || document.querySelector('dialog[open]') || e.ctrlKey || e.metaKey) return;
  const k = e.key.toLowerCase(); teclas.add(k);
  if (k === 'f') cam.seguir = true; if (k === 'm') abrirMapa();
  if (meuCarro()) { if (k === ' ') e.preventDefault(); if (k === 'x') enviar({ t: 'sair_carro' }); if (k === 'h' && !e.repeat) enviar({ t: 'buzina' }); if (k.startsWith('arrow')) e.preventDefault(); }
  if (k === 'escape') { if (!$('#menu').hidden) fecharMenu(); else if (obra?.f) ferramenta({}); else fecharObra(); }
  if (k === 'r' && obra) obra.rot = (obra.rot + 1) % 4;
  if (k === 'c' && obra?.f === 'por' && !obra.mover) obra.cor = ((obra.cor || 0) + 1) % TECIDOS.length;
  if (k === 'enter' && e.target === canvas) { e.preventDefault(); $('#c-texto').focus(); }
});
addEventListener('keyup', e => teclas.delete(e.key.toLowerCase())); addEventListener('blur', () => teclas.clear());
$('#f-chat').onsubmit = e => { e.preventDefault(); const c = $('#c-texto'); if (c.value.trim()) enviar({ t: 'chat', texto: c.value }); c.value = ''; canvas.focus(); };
$('#b-obra').onclick = () => obra ? fecharObra() : abrirObra();
$('#b-seguir').onclick = () => { cam.seguir = true; };
$('#b-paredes').onclick = () => { modo = (modo + 1) % 3; textos(); };
$('#b-som').onclick = e => e.currentTarget.setAttribute('aria-pressed', alternarMusica());
$('#b-mapa').onclick = abrirMapa; $('#b-ajuda').onclick = () => $('#ajuda').showModal(); $('#b-fechar').onclick = () => $('#ajuda').close();
$('#b-destravar').onclick = () => { enviar({ t: 'destravar' }); $('#ajuda').close(); };
$('#b-auto').onclick = () => enviar({ t: 'autonomia', v: !j.eu.autonomia });
$('#b-casa').onclick = () => enviar({ t: 'casa_aberta', v: !meuLote().aberta });
function textos() { $('#b-paredes span').textContent = MODOS[modo]; $('#b-auto').textContent = j.eu.autonomia ? 'Vontade própria: sim' : 'Vontade própria: não'; const l = meuLote(); $('#b-casa').hidden = !l; if (l) $('#b-casa').textContent = l.aberta ? 'Visitas: podem entrar' : 'Visitas: não'; }

// ---------- quadro ----------
let antes = performance.now(), cenario = null;
const angulo = (a, b, f) => a + (((b - a) % (2 * Math.PI) + 3 * Math.PI) % (2 * Math.PI) - Math.PI) * f;
function quadro(agora) {
  requestAnimationFrame(quadro);
  const dt = Math.min(0.1, (agora - antes) / 1000); antes = agora;
  const e = Math.min(devicePixelRatio || 1, 1.5); tela.ajustar(Math.round(innerWidth * e), Math.round(innerHeight * e));
  if (j.voce === null) {
    if (!previa) return;
    const larg = innerWidth > 900 ? 0.55 : 0;
    if (!cenario) { cenario = [{ malha: tela.malha(terreno(cat.mapa, [])) }]; for (const [t, x, z] of [['arvore', 39, 19], ['ipe', 45, 17], ['palmeira', 52, 20], ['arbusto', 43, 22], ['poste', 47.5, 23.5], ['arvore', 57, 17], ['cerca', 49, 22], ['cerca', 50, 22], ['ipe', 34, 15]]) cenario.push({ malha: malhaDe(t, 0), m: mover(x, 0, z) }); }
    return void tela.desenhar({ de: [42 - larg, 1.45, 31.9], para: [42 - larg, 1.0, 28], fov: 0.62 }, luzDoDia(600), [...cenario, ...itensCarro(tela, cat, { id: 1, modelo: 'joaninha', cor: 3, x: 45.2, z: 25.4, rot: 1.9, vel: 0 }, dt), ...previa.itens(42, 0.02, 28, 0.15 + Math.sin(agora / 2500) * 0.5, 'parado', dt)], [], 16, 190);
  }
  dirigir(dt); const v = dirigindo() ? 0 : cam.dist * dt * 0.8, t = k => teclas.has(k);
  if (!dirigindo()) { if (t('w') || t('arrowup')) panear(0, -v); if (t('s') || t('arrowdown')) panear(0, v); if (t('a') || t('arrowleft')) panear(-v, 0); if (t('d') || t('arrowright')) panear(v, 0); }
  if (t('q')) cam.yaw -= dt * 1.6; if (t('e')) cam.yaw += dt * 1.6;
  const f = Math.min(1, dt * 8), eu = j.moradores.get(j.voce), gente = [], frota = [];
  for (const c of j.carros.values()) { if (!(c === meuCarro() && direcao.ativo)) { seguirRumo(c); if (c.arot !== undefined) c.rot = angulo(c.rot, c.arot, Math.min(1, dt * 11)); c.dir = (c.dir || 0) * 0.9; } if (Math.hypot(c.x - cam.x, c.z - cam.z) < 110) frota.push(...itensCarro(tela, cat, c, dt)); }
  for (const m of j.moradores.values()) {
    if (m.ax === null) continue;
    let banco = null, pose = m.pose;
    const cr = m.carro && j.carros.get(m.carro);
    if (cr) { const fo = cat.carros[cr.modelo].forma, [lx, lz] = lugar(fo, m.assento), s = Math.sin(cr.rot), k = Math.cos(cr.rot); m.x = cr.x + lx * k + lz * s; m.z = cr.z - lx * s + lz * k; m.y = 0; m.rot = cr.rot; banco = alturaBanco(fo); pose = m.assento ? 'carona' : 'dirigir'; }
    else { seguirRumo(m); m.rot = angulo(m.rot, m.arot, f); }
    if (Math.hypot(m.x - cam.x, m.z - cam.z) > 95) continue;
    const l = loteEm(m.x, m.z); m.oculto = l && !abertoVista(l) && l.cob.has(Math.floor(m.x) + ',' + Math.floor(m.z));
    gente.push(...m.boneco.itens(m.x, m.y + 0.02, m.z, m.rot, pose, dt, { banco, humor: m.id === j.voce ? j.eu.humor : 75 }));
  }
  if (cam.seguir && eu) { const g = eu.carro ? Math.min(1, dt * 12) : f * 0.5; cam.x += (eu.x - cam.x) * g; cam.z += (eu.z - cam.z) * g; }
  if (gruposSujos) agrupar();
  const itens = [{ malha: chao }, ...grupos, ...gente, ...frota, ...itensObra()];
  for (const o of j.objetos.values()) if (o.tipo === 'vitrine') itens.push(...itensCarro(tela, cat, { id: 0, modelo: 'andorinha', cor: o.cor, x: o.x + 1, z: o.z + 2, rot: o.rot * Math.PI / 2, vel: 0 }, dt).map(i => ({ ...i, m: mul(mover(0, 0.07, 0), i.m) })));
  for (const l of j.lotes.values()) { if (Math.hypot(l.x + 7 - cam.x, l.z + 8 - cam.z) > 60 + cam.dist * 1.5) continue; itens.push({ malha: l.gPiso, semSombra: true }); if (abertoVista(l)) itens.push({ malha: l.gBaixa }); else itens.push({ malha: l.gAlta }, { malha: l.gTeto }); }
  if (eu && !eu.carro) itens.push({ malha: aro, m: mul(mover(eu.x, 0.02, eu.z), rotY(agora / 3000)), semSombra: true });
  const luz = luzDoDia(j.minuto), lamp = [];
  if (luz.noite > 0.05) for (const o of j.objetos.values()) { const c = cat.objetos[o.tipo]; if (c.luz) lamp.push([(o.x + 0.5 - cam.x) ** 2 + (o.z + 0.5 - cam.z) ** 2, [o.x + 0.5, c.luz[0], o.z + 0.5, c.luz[1]]]); }
  if (luz.noite > 0.05) for (const c of j.carros.values()) if (Math.abs(c.vel) > 0.1 || c === meuCarro()) { const s = Math.sin(c.rot), k = Math.cos(c.rot); lamp.push([(c.x - cam.x) ** 2 + (c.z - cam.z) ** 2 - 60, [c.x + s * 4.2, 0.9, c.z + k * 4.2, 6.5]]); }
  tela.desenhar({ de: olho(), para: [cam.x, 0.9, cam.z], fov: FOV, janela: cam.dist < 26 && !eu?.carro ? 2.4 : 0 }, luz, itens, lamp.sort((a, b) => a[0] - b[0]).map(l => l[1]), Math.max(14, Math.min(70, cam.dist * 1.3)), 150 + cam.dist);
  for (const m of j.moradores.values()) {
    const alt = m.pose === 'deitar' ? 0.7 : m.carro ? 1.75 : m.pose === 'sentar' ? 1.55 : 1.95, p = [m.x, m.y * (m.pose === 'sentar' ? 0 : 1) + alt, m.z], w = tela.vp[3] * p[0] + tela.vp[7] * p[1] + tela.vp[11] * p[2] + tela.vp[15];
    const s = ponto(tela.vp, p), vis = w > 0 && !m.oculto && cam.dist < 48 && Math.hypot(m.x - cam.x, m.z - cam.z) < 45; m.et.hidden = !vis; if (!vis) continue;
    m.et.style.transform = `translate(${((s[0] / w + 1) / 2 * innerWidth).toFixed(1)}px,${((1 - s[1] / w) / 2 * innerHeight).toFixed(1)}px)`;
    if (m.i.textContent !== m.icone) m.i.textContent = m.icone; m.i.hidden = !m.icone;
  }
  relogio(j.minuto); if ($('#mapa').open) desenharMapa($('#m-tela'), j, noMapa);
}
window.opensim = { j, cam, tela, direcao };   // para depuração no console
conectar(); requestAnimationFrame(quadro);
