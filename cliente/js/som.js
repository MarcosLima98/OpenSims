// Som gerado na hora: uma melodia mansa e improvisada, e toques curtos da interface.
let ctx, geral, musica, timer, ligado = false;
function iniciar() {
  if (ctx) return;
  ctx = new AudioContext(); geral = ctx.createGain(); geral.gain.value = 0.5; geral.connect(ctx.destination);
  musica = ctx.createGain(); musica.gain.value = 0; musica.connect(geral);
}
function nota(f, t, d, v, dest, tipo = 'triangle') {
  const o = ctx.createOscillator(), g = ctx.createGain(); o.type = tipo; o.frequency.value = f;
  g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(v, t + 0.012); g.gain.exponentialRampToValueAtTime(0.0008, t + d);
  o.connect(g); g.connect(dest); o.start(t); o.stop(t + d + 0.05);
}
const hz = n => 440 * 2 ** ((n - 69) / 12);
const ACORDES = [[50, 57, 62, 66], [55, 59, 62, 67], [52, 59, 64, 67], [57, 61, 64, 69]], ESCALA = [62, 64, 66, 69, 71, 74, 76, 78];
let passo = 0, prox = 0, grau = 3;
function tocar() {
  while (prox < ctx.currentTime + 0.4) {
    const ac = ACORDES[Math.floor(passo / 16) % 4], k = passo % 16;
    if ([0, 6, 10].includes(k)) nota(hz(ac[0] - (k === 10 ? 5 : 0)), prox, 0.9, 0.16, musica, 'sine');
    if ([2, 5, 8, 11, 14].includes(k)) nota(hz(ac[1 + (passo * 7 >> 1) % 3]), prox, 0.7, 0.05, musica);
    if (k % 2 === 0 && Math.random() < 0.42) { grau = Math.max(0, Math.min(7, grau + Math.floor(Math.random() * 5) - 2)); nota(hz(ESCALA[grau]), prox, 1.3, 0.07, musica); }
    passo++; prox += 0.19;
  }
}
export function alternarMusica(v = !ligado) {
  iniciar(); ctx.resume(); ligado = v; musica.gain.setTargetAtTime(v ? 0.7 : 0, ctx.currentTime, 0.4);
  clearInterval(timer);
  if (v) { prox = ctx.currentTime + 0.1; timer = setInterval(tocar, 120); }
  return v;
}
export function toque(...notas) { try { iniciar(); if (ctx.state !== 'running') return; notas.forEach((n, i) => nota(hz(n), ctx.currentTime + i * 0.07, 0.25, 0.09, geral)); } catch { /* sem áudio */ } }

// motor: dois osciladores graves abafados; nível entre 0 e 1, ou null para desligar
let mt;
export function motor(nivel, acelera = false) {
  try {
    if (nivel === null) { if (mt) { const m = mt; mt = null; m.g.gain.setTargetAtTime(0, ctx.currentTime, 0.12); setTimeout(() => { m.a.stop(); m.b.stop(); }, 700); } return; }
    if (!mt) { iniciar(); if (ctx.state !== 'running') return; const a = ctx.createOscillator(), b = ctx.createOscillator(), f = ctx.createBiquadFilter(), g = ctx.createGain(); a.type = 'sawtooth'; b.type = 'triangle'; f.type = 'lowpass'; f.frequency.value = 260; g.gain.value = 0; a.connect(f); b.connect(f); f.connect(g); g.connect(geral); a.start(); b.start(); mt = { a, b, f, g }; }
    const t = ctx.currentTime, h = 38 + nivel * 74; mt.a.frequency.setTargetAtTime(h, t, 0.1); mt.b.frequency.setTargetAtTime(h * 1.51, t, 0.1); mt.f.frequency.setTargetAtTime(190 + nivel * 420, t, 0.1); mt.g.gain.setTargetAtTime(0.045 + nivel * 0.05 + (acelera ? 0.025 : 0), t, 0.1);
  } catch { /* sem áudio */ }
}
export function buzina() { try { iniciar(); if (ctx.state !== 'running') return; for (const f of [392, 494]) nota(f, ctx.currentTime, 0.42, 0.1, geral, 'square'); } catch { /* sem áudio */ } }
export function batida() { try { if (ctx?.state !== 'running') return; nota(70, ctx.currentTime, 0.22, 0.4, geral, 'triangle'); nota(48, ctx.currentTime + 0.03, 0.25, 0.4, geral, 'sine'); } catch { /* sem áudio */ } }
