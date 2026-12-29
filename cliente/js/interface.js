// Painéis em HTML. Textos vindos de jogadores entram sempre por textContent.
import { toque } from './som.js';
export const $ = s => document.querySelector(s);
export function el(tag, props = {}, ...filhos) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(props)) if (k.includes('-') || k === 'role') e.setAttribute(k, v); else e[k] = v;
  e.append(...filhos.filter(f => f != null)); return e;
}
export function aviso(t) {
  const d = el('div', { textContent: t }); $('#avisos').append(d); setTimeout(() => d.remove(), 4200);
  while ($('#avisos').children.length > 3) $('#avisos').firstChild.remove();
}

// ---------- menu de ações ----------
export function fecharMenu() { $('#menu').hidden = true; }
export function abrirMenu(x, y, titulo, sub, itens) {
  const m = $('#menu');
  m.replaceChildren(el('h3', {}, titulo, sub ? el('small', { textContent: sub }) : null),
    ...itens.map(i => el('button', { role: 'menuitem', disabled: !!i.nao, title: i.nao || '', onclick: () => { fecharMenu(); toque(69, 74); i.faz(); } },
      i.icone ? el('span', { textContent: i.icone }) : null, i.nome, i.nota || i.nao ? el('small', { textContent: i.nao || i.nota }) : null)));
  if (!itens.length) m.append(el('p', { className: 'vazio', textContent: 'Nada para fazer aqui.', style: 'margin:4px 8px 8px' }));
  m.hidden = false;
  const r = m.getBoundingClientRect();
  m.style.left = Math.max(8, Math.min(x + 10, innerWidth - r.width - 8)) + 'px';
  m.style.top = Math.max(8, Math.min(y - 20, innerHeight - r.height - 8)) + 'px';
}

// ---------- caderneta ----------
const ABAS = [['estado', 'Estado'], ['planos', 'Planos'], ['pessoas', 'Pessoas'], ['saberes', 'Saberes'], ['trabalho', 'Trabalho'], ['carros', 'Carros']];
let aba = 0, ultimo = '';
const laco = r => r < -20 ? 'rixa' : r < 15 ? 'conhecidos' : r < 40 ? 'colegas' : r < 70 ? 'amigos' : 'grandes amigos';
const HUMOR = [[78, 'Radiante'], [60, 'De bem com a vida'], [42, 'Mais ou menos'], [24, 'Para baixo'], [0, 'Precisando de cuidados']];
const DIAS = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
export const diaDaSemana = min => DIAS[Math.floor(min / 1440) % 7];
export const icone = n => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg'), u = document.createElementNS('http://www.w3.org/2000/svg', 'use'); u.setAttribute('href', '#i-' + n); s.append(u); return s; };
const barra = (v, classe = '') => { const i = el('i', { className: classe }); i.style.width = Math.max(0, Math.min(100, v)) + '%'; return el('div', { className: 'barra' }, i); };
export function abrirAba(j, i) { aba = i; caderneta(j); }
const botao = (texto, faz, extra = {}) => el('button', { textContent: texto, onclick: faz, ...extra });

function paginaTrabalho(j) {
  const { cat, eu } = j, t = eu.trab, pedir = d => () => j.enviar({ t: 'emprego', ...d });
  if (!t) return [el('p', { className: 'vazio', textContent: 'Escolha uma carreira. Dá para trocar quando quiser.' }), ...Object.entries(cat.carreiras).map(([k, c]) => el('div', { className: 'vaga' },
    el('div', { className: 'item' }, el('b', { textContent: `${c.icone} ${c.nome}` }), botao('Entrar', pedir({ op: 'entrar', carreira: k }), { className: 'leve' })),
    el('p', { textContent: `${c.desc} ${c.turno[0]}h às ${c.turno[1]}h, ${c.niveis[0].hora} por hora. Usa ${cat.habilidades[c.hab].nome}.` })))];
  const c = cat.carreiras[t.c], h = c.hab, sabe = Math.floor(eu.hab[h]), indo = eu.fila.some(f => f.icone === '💼'), r = [
    el('h3', {}, `${c.icone} ${t.cargo} `, el('small', { textContent: t.r ? c.ramos[t.r].nome : c.nome })),
    el('div', { className: 'item' }, el('small', { textContent: `${c.turno[0]}h às ${c.turno[1]}h, folga ${c.folgas.map(d => DIAS[d]).join(' e ') || 'nenhuma'}` }), el('small', { textContent: `${t.hora} por hora` })),
    el('div', { className: 'rotulo' }, el('span', { textContent: 'Reconhecimento' }), el('span', { textContent: Math.floor(t.p) + '%' })), barra(t.p, t.p < 25 ? 'b' : t.p < 50 ? 'm' : '')];
  if (t.escolher) r.push(el('div', { className: 'rotulo' }, 'Escolha seu caminho, que é definitivo nesta carreira:'), ...Object.entries(c.ramos).map(([k, m]) => el('div', { className: 'vaga' }, el('div', { className: 'item' }, el('b', { textContent: m.nome }), botao('Seguir', pedir({ op: 'ramo', v: k }))), el('p', { textContent: m.desc }))));
  else if (t.prox) r.push(el('p', { className: 'vazio', textContent: `Próximo cargo: ${t.prox.nome}. ${sabe >= t.prox.pede ? 'Habilidade pronta' : `Pede ${cat.habilidades[h].nome} ${t.prox.pede} (você tem ${sabe})`}.` }));
  else if (t.topo) r.push(el('p', { className: 'vazio', textContent: 'Você chegou ao topo da carreira!' }));
  r.push(el('div', { className: 'fichas' }, ...Object.entries(cat.ritmos).map(([k, x]) => botao(x.nome, pedir({ op: 'ritmo', v: k }), { title: x.desc, 'aria-pressed': t.ritmo === k }))),
    el('div', { className: 'fichas' }, botao(indo ? 'A caminho' : 'Ir trabalhar', pedir({ op: 'ir' }), { disabled: indo }), botao(t.auto ? 'Vai sozinho: sim' : 'Vai sozinho: não', pedir({ op: 'auto', v: !t.auto })), botao('Sair do emprego', () => confirmar(j, 'Sair do emprego?', `Você deixa o cargo de ${t.cargo}. Se voltar um dia, recomeça um nível abaixo.`, 'Sair do emprego', pedir({ op: 'sair' })))));
  return r;
}
function paginaCarros(j) {
  const { cat, eu } = j;
  if (eu.casa == null) return [el('p', { className: 'vazio', textContent: 'Para ter um carro é preciso ter casa com vaga.' })];
  const meus = [...j.carros.values()].filter(c => c.lote === eu.casa), op = (c, d) => () => j.enviar({ t: 'carro', id: c.id, ...d });
  return [...meus.map(c => { const d = cat.carros[c.modelo], tq = eu.tanques[c.id] ?? 100; return el('div', { className: 'vaga' },
    el('div', { className: 'carrinho' }, el('img', { src: j.fotoCarro(c.modelo, c.cor), alt: '' }), el('div', { className: 'g' }, el('b', { textContent: d.nome }), el('div', { className: 'rotulo' }, el('span', { textContent: 'Tanque' }), el('span', { textContent: tq + '%' })), barra(tq, tq < 15 ? 'b' : tq < 40 ? 'm' : ''))),
    el('div', { className: 'fichas' }, botao('Dirigir', () => j.enviar({ t: 'entrar_carro', id: c.id })), botao('Mostrar', () => j.mostrar(c.x, c.z)), botao('Abastecer', op(c, { op: 'abastecer' }), { disabled: tq >= 99 }), botao('Trazer (15)', op(c, { op: 'guincho' }), { title: 'Leva o carro para a vaga de casa' }), botao('Pintar', () => j.pintarCarro(c)), botao('Vender', () => confirmar(j, `Vender ${d.nome}?`, `Você recebe ${Math.round(d.preco * 0.6)} pitangas e não dá para desfazer.`, 'Vender', op(c, { op: 'vender' }))))); }),
    meus.length < 2 ? el('div', { className: 'fichas' }, botao(meus.length ? 'Comprar outro carro' : 'Ver carros à venda', () => j.abrirLoja())) : null].filter(Boolean);
}
export function confirmar(j, titulo, texto, sim, faz) {
  $('#l-titulo').textContent = titulo; $('#l-texto').textContent = texto;
  $('#l-itens').replaceChildren(botao(sim, () => { $('#loja').close(); faz(); })); $('#loja').showModal();
}
export function caderneta(j) {
  const { eu, cat } = j;
  $('#humor').textContent = HUMOR.find(h => eu.humor >= h[0])[1];
  $('#saldo').textContent = eu.dinheiro.toLocaleString('pt-BR');
  if (!$('#abas').children.length) $('#abas').append(...ABAS.map(([ic, n], i) => el('button', { role: 'tab', title: n, 'aria-label': n, onclick: () => abrirAba(j, i) }, icone(ic), el('span', { textContent: n }))));
  [...$('#abas').children].forEach((b, i) => b.setAttribute('aria-selected', i === aba));
  const p = $('#pagina');
  if (aba === 0) {
    if (p.dataset.aba !== '0') p.replaceChildren(...Object.values(cat.necessidades).map(n => el('div', { className: 'nec', style: 'height:34px' }, el('span', { textContent: n.icone }), n.nome, barra(0))));
    p.dataset.aba = '0'; ultimo = '';
    Object.values(eu.nec).forEach((v, i) => { const b = p.children[i].querySelector('i'); b.style.width = v + '%'; b.className = v < 22 ? 'b' : v < 48 ? 'm' : ''; });
  } else {
    const nomeAcao = a => cat.acoes[a] || cat.sociais[a] || { nome: a, icone: '' };
    const linhas = [null,
      () => eu.planos.map(q => el('div', { className: 'item' + (q.feito >= q.meta ? ' ok' : '') }, `${nomeAcao(q.acao).icone} ${nomeAcao(q.acao).nome}`, el('small', { textContent: (q.trab ? 'encomenda, ' : '') + (q.feito >= q.meta ? 'feito' : `${q.feito}/${q.meta}, vale ${q.premio}`) }))),
      () => [...j.moradores.values()].filter(m => m.id !== j.voce).sort((a, b) => (eu.rel[b.id] || 0) - (eu.rel[a.id] || 0))
        .map(m => el('div', { className: 'item' }, m.nome + (m.npc ? '' : ' ●'), el('small', { textContent: `${laco(eu.rel[m.id] || 0)} (${eu.rel[m.id] || 0})` }))),
      () => Object.entries(cat.habilidades).map(([k, h]) => { const v = eu.hab[k]; return el('div', { className: 'nec', style: 'height:26px;grid-template-columns:22px 108px 1fr' }, el('span', { textContent: h.icone }), `${h.nome} ${Math.floor(v)}`, barra(v >= 10 ? 100 : (v % 1) * 100)); }),
      () => paginaTrabalho(j), () => paginaCarros(j)][aba]();
    if (aba === 2 && !linhas.length) linhas.push(el('p', { className: 'vazio', textContent: 'Ninguém por perto agora.' }));
    const k = aba + linhas.map(l => l.outerHTML).join('');
    if (k !== ultimo) {                                      // guarda a rolagem e o foco ao redesenhar
      const topo = p.dataset.aba === String(aba) ? p.scrollTop : 0, bs = () => [...p.querySelectorAll('button')], foco = bs().indexOf(document.activeElement);
      p.replaceChildren(...linhas); ultimo = k; p.dataset.aba = aba; p.scrollTop = topo; if (foco >= 0) bs()[foco]?.focus();
    }
  }
  fila(j);
}
let chaveFila = '';
function fila(j) {
  const f = j.eu.fila, k = f.map(t => t.id).join();
  if (k !== chaveFila) {
    chaveFila = k;
    $('#fila').replaceChildren(...f.map(t => el('button', { className: t.sozinho ? 'so' : '', title: 'Clique para cancelar', onclick: () => j.enviar({ t: 'cancelar', id: t.id }) }, `${t.icone} ${t.nome}`, el('i'))));
  }
  f.forEach((t, i) => { $('#fila').children[i].querySelector('i').style.width = t.p * 100 + '%'; });
}
export function relogio(min) {
  const h = Math.floor(min / 60) % 24, t = `${String(h).padStart(2, '0')}:${String(Math.floor(min % 60 / 10) * 10).padStart(2, '0')}`;
  if ($('#hora').textContent === t) return;
  $('#hora').textContent = t; $('#dia').textContent = `Dia ${Math.floor(min / 1440) + 1}, ${diaDaSemana(min)}`;
  const c = $('#arco').getContext('2d'), dia = h >= 6 && h < 18, a = (((min / 60 - (dia ? 6 : 18)) % 24 + 24) % 24) / 12 * Math.PI;
  c.clearRect(0, 0, 112, 56); c.strokeStyle = '#d9c9a6'; c.lineWidth = 4; c.setLineDash([3, 7]); c.lineCap = 'round';
  c.beginPath(); c.arc(56, 54, 42, Math.PI, 0); c.stroke(); c.setLineDash([]);
  c.fillStyle = dia ? '#dca030' : '#5a6fa8'; c.beginPath(); c.arc(56 - Math.cos(a) * 42, 54 - Math.sin(a) * 42 + 2, 10, 0, 7); c.fill();
}
export function fala(nome, texto) {
  const f = $('#falas'), fim = f.scrollHeight - f.scrollTop - f.clientHeight < 30;
  f.append(nome ? el('p', {}, el('b', { textContent: nome + ': ' }), texto) : el('p', { className: 's', textContent: texto }));
  while (f.children.length > 80) f.firstChild.remove();
  if (fim) f.scrollTop = f.scrollHeight;
}

// ---------- criação do personagem ----------
const PELES = ['#f2cdaa', '#dba77f', '#b98058', '#8d5a3b', '#5f3b28', '#432a1f'], CABS = ['#1f1917', '#5b3420', '#a5652f', '#dcb263', '#b5402f', '#d8d3cb'];
const CORES = ['#d65f43', '#3f8f86', '#e2ae3f', '#6d6fae', '#7f9f4d', '#c9718f', '#f0e6d2', '#39424f'];
export function criacao(cat, listas, aoMudar, aoCriar) {
  const ap = {}, tracos = new Set(), ops = [], sorteia = l => l[Math.floor(Math.random() * l.length)];
  const linha = (nome, chave, valores, cor) => {
    const bs = valores.map((v, i) => el('button', { type: 'button', className: cor ? 'cor' : '', title: cor ? `${nome} ${i + 1}` : '', 'aria-label': cor ? `${nome} ${i + 1}` : v, textContent: cor ? '' : v, style: cor ? `background:${v}` : '', onclick: () => { por(cor ? v : i); aoMudar(ap); } }));
    const por = v => { ap[chave] = v; bs.forEach((b, i) => b.setAttribute('aria-pressed', (cor ? valores[i] : i) === v)); };
    ops.push(() => por(cor ? sorteia(valores) : Math.floor(Math.random() * valores.length)));
    $('#f-opcoes').append(el('div', { className: 'op' }, el('span', { textContent: nome }), el('div', { className: 'fichas' }, ...bs)));
  };
  linha('Pele', 'pele', PELES, true); linha('Corpo', 'corpo', listas.CORPOS); linha('Cabelo', 'cabelo', listas.CABELOS); linha('Cor', 'corcabelo', CABS, true);
  linha('Acessório', 'acess', listas.ACESSORIOS); linha('Roupa', 'roupa', listas.ROUPAS); linha('Em cima', 'corroupa', CORES, true); linha('Embaixo', 'corbaixo', CORES, true);
  const bt = Object.entries(cat.tracos).map(([k, t]) => el('button', { type: 'button', textContent: t.nome, title: t.desc, value: k, onclick: () => { tracos.has(k) ? tracos.delete(k) : tracos.add(k); if (tracos.size > 2) tracos.delete(tracos.values().next().value); pinta(); } }));
  const pinta = () => bt.forEach(b => b.setAttribute('aria-pressed', tracos.has(b.value)));
  $('#f-tracos').append(...bt);
  const sortear = () => { ops.forEach(f => f()); tracos.clear(); while (tracos.size < 2) tracos.add(sorteia(Object.keys(cat.tracos))); pinta(); aoMudar(ap); };
  $('#f-sortear').onclick = sortear; sortear();
  $('#ficha').onsubmit = e => { e.preventDefault(); if (tracos.size !== 2) { $('#f-erro').textContent = 'Escolha dois jeitos de ser.'; return; } $('#f-erro').textContent = ''; aoCriar({ nome: $('#f-nome').value, ap, tracos: [...tracos] }); };
}
