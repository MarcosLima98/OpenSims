import { modelo } from './modelos.js';
import GLib from 'gi://GLib';
const out = {}, T = 'chuveiro vitrola violao cavalete damas canteiro banco luminaria fonte churrasqueira balcao_cafe bancada_oficina horta coreto rede comoda piano espelho bancada_casa saco pebolim aquario forno mesa_som maca mesa_consulta palco prancheta banca bomba elevador vitrine'.split(' ');
for (const t of T) for (const e of t === 'canteiro' ? ['vazio', 'plantado', 'regado', 'maduro'] : ['']) out[t + (e ? '|' + e : '')] = modelo(t, 0, e).ops;
GLib.file_set_contents(ARGV[0], JSON.stringify(out));
