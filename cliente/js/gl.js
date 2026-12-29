// Desenho em WebGL2: sol com sombra, luz do céu, lâmpadas à noite e neblina leve.
import { ident, mul, orto, olhar, perspectiva, norm, vet } from './mat.js';

// Material por vértice (c.a): 0 comum, 1 acende à noite, 2 sempre aceso, -1 grama, -2 água, -3 folhagem, -4 lataria e metal, -5 asfalto
const VENTO = `
uniform float tempo;
vec3 vento(vec3 w, float a){ if (a < -2.5 && a > -3.5) { float k = clamp(w.y*.5, 0., 1.3); w.x += sin(tempo*1.3+w.x*.7+w.z*.4)*.045*k; w.z += cos(tempo*1.1+w.z*.8+w.y)*.035*k; } return w; }`;
const VS = `#version 300 es
layout(location=0) in vec3 p; layout(location=1) in vec3 n; layout(location=2) in vec4 c; layout(location=3) in mat4 m;
uniform mat4 vp, lvp; out vec3 vn, vw; out vec4 vc, vl;${VENTO}
void main(){ vec4 w = m*vec4(p,1.); w.xyz = vento(w.xyz, c.a); vw=w.xyz; vn=mat3(m)*n; vc=c; vl=lvp*w; gl_Position=vp*w; }`;
const RUIDO = `
float sorte(vec2 p){ p = fract(p*vec2(.1031,.1137)); p += dot(p, p.yx+33.33); return fract((p.x+p.y)*p.x*7.13); }
float ruido(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f); return mix(mix(sorte(i),sorte(i+vec2(1,0)),f.x), mix(sorte(i+vec2(0,1)),sorte(i+vec2(1,1)),f.x), f.y); }
float nuvem(vec2 p){ return ruido(p)*.5+ruido(p*2.1+7.)*.3+ruido(p*4.3+3.)*.2; }
vec3 tom(vec3 c){ c *= .68; c = mix(vec3(dot(c, vec3(.3,.59,.11))), c, .93); c = (c*(2.1*c+.12))/(c*(1.95*c+.62)+.16); return pow(clamp(c,0.,1.), vec3(1./2.2)); }`;
const CEU = `
vec3 abobada(vec3 d, vec3 nev, vec3 sol, vec3 corSol, float noite, float t){
  vec3 h = pow(nev, vec3(2.2)), z = mix(vec3(.13,.33,.66), vec3(.012,.02,.06), noite); float y = max(d.y, 0.);
  vec3 c = mix(h, z, 1.-exp(-y*3.4));
  float s = max(dot(d, sol), 0.); c += corSol*(pow(s, 900.)*3.+pow(s, 24.)*.12);
  if (d.y > .02) { vec2 q = d.xz/(d.y+.12); float n = smoothstep(.52,.78,nuvem(q*1.1+t*.006)); c = mix(c, mix(vec3(.95), vec3(.05,.06,.1), noite)+corSol*.08, n*.8*smoothstep(.02,.25,d.y));
    if (noite > .4) c += step(.9975, sorte(floor(d.xz/(d.y+.3)*170.)))*(noite-.4)*(1.-n); }
  return c; }`;
const FS = `#version 300 es
precision highp float; precision highp sampler2DShadow;
in vec3 vn, vw; in vec4 vc, vl; out vec4 o;
uniform sampler2DShadow sombra; uniform vec3 sol, corSol, ceu, chao, nevoa, olho; uniform vec4 tinta; uniform float alfa, noite, longe, tempo;
uniform vec4 lamp[14]; uniform int nl; uniform vec4 foco;${RUIDO}${CEU}
void main(){
  if (foco.w > 0. && vw.y > .7) {   // abre uma janela pontilhada no que fica entre a câmera e o foco
    vec3 e = foco.xyz-olho; float t = dot(vw-olho, e)/dot(e, e);
    if (t < 1.-2.2/length(e)) { float r = length(vw-olho-e*t)/(foco.w*(.35+.65*t));
      if (r < 1. && mod(floor(gl_FragCoord.x)+floor(gl_FragCoord.y)*2., 5.) > r*r*4.) discard; }
  }
  float mt = vc.a; vec3 n = normalize(vn), base = pow(mix(vc.rgb, tinta.rgb, tinta.a), vec3(2.2)), v = normalize(olho-vw);
  float dist = distance(vw, olho), brilho = 0., f0 = .03, aspero = 24.;
  if (mt < -.5 && mt > -1.5) { float g = nuvem(vw.xz*.16), h = ruido(vw.xz*2.3), k = ruido(vw.xz*vec2(11.,9.));
    base *= .72+g*.62; base = mix(base, base*vec3(1.22,1.06,.62), smoothstep(.45,.8,ruido(vw.xz*.07+9.))*.55);
    base *= mix(1., .82+.22*h+.2*k, clamp(1.6-dist*.018, 0., 1.)); }
  else if (mt < -1.5 && mt > -2.5) { vec2 q = vw.xz*1.7; float a = ruido(q+tempo*.35), b = ruido(q*1.9-tempo*.42), c = ruido(q*.5+tempo*.1);
    n = normalize(vec3((a-.5)*.13+(c-.5)*.08, 1., (b-.5)*.13)); brilho = 1.; f0 = .06; aspero = 140.; base *= .75+.5*c; }
  else if (mt < -2.5 && mt > -3.5) { base *= .86+.3*ruido(vw.xz*5.+vw.y*4.); }
  else if (mt < -3.5 && mt > -4.5) { brilho = .42; f0 = .05; aspero = 70.; }
  else if (mt < -4.5) { base *= .8+.22*ruido(vw.xz*9.)+.2*nuvem(vw.xz*.6); }
  vec3 s = vl.xyz/vl.w*.5+.5; float luz = 1.;
  if (all(greaterThan(s.xy, vec2(0.))) && all(lessThan(s, vec3(1.)))) {
    luz = 0.; vec2 t = 1.15/vec2(textureSize(sombra,0));
    for (int i=-1;i<=1;i++) for (int j=-1;j<=1;j++) luz += texture(sombra, vec3(s.xy+vec2(i,j)*t, s.z-.0012));
    luz /= 9.;
  }
  float d = max(dot(n, sol), 0.); if (mt < -2.5 && mt > -3.5) d = d*.75+.25*max(dot(-v, sol), 0.)+.08;
  float chaoPerto = abs(n.y) < .6 ? mix(.66, 1., smoothstep(0., .8, vw.y)) : 1.;
  vec3 r = corSol*d*luz + mix(chao, ceu, n.y*.5+.5)*chaoPerto;
  for (int i=0;i<nl;i++) { vec3 e = lamp[i].xyz-vw; float q = length(e), a = clamp(1.-q/lamp[i].w, 0., 1.);
    r += vec3(1.7,.98,.48)*a*a*(.35+.65*max(dot(n, e/q),0.))*noite; }
  vec3 cor = base*r;
  if (brilho > 0.) { vec3 rf = reflect(-v, n); float fr = f0+(1.-f0)*pow(1.-max(dot(n, v), 0.), 5.);
    cor = mix(cor, (mt < -3. ? .75 : 1.)*abobada(normalize(vec3(rf.x, abs(rf.y)+.02, rf.z)), nevoa, sol, vec3(0.), noite, tempo), min(fr*1.1, .85)*brilho);
    cor += corSol*luz*pow(max(dot(n, normalize(sol+v)), 0.), aspero)*(mt < -3. ? .45 : 1.1); }
  else { float bd = pow(1.-max(dot(n, v), 0.), 3.); cor += base*ceu*bd*.35; }
  float b = mt>1.5 ? 1. : max(mt, 0.)*noite;
  cor = mix(cor, mt>1.5 ? base*1.35 : mix(base, vec3(1.,.62,.25), .7)*1.6, clamp(b,0.,1.));
  float f = smoothstep(longe*.5, longe, dist); f *= f;
  cor = mix(cor, pow(nevoa, vec3(2.2)), f);
  o = vec4(tom(cor), alfa);
}`;
const VC = `#version 300 es
out vec2 q; void main(){ q = vec2(gl_VertexID==1 ? 3. : -1., gl_VertexID==2 ? 3. : -1.); gl_Position = vec4(q, 1., 1.); }`;
const FC = `#version 300 es
precision highp float; in vec2 q; out vec4 o; uniform vec3 f, d, c, nevoa, sol, corSol; uniform float noite, tempo;${RUIDO}${CEU}
void main(){ vec3 r = normalize(f+d*q.x+c*q.y); o = vec4(tom(abobada(r, nevoa, sol, corSol, noite, tempo)), 1.); }`;
const VS2 = `#version 300 es
layout(location=0) in vec3 p; layout(location=2) in vec4 c; layout(location=3) in mat4 m; uniform mat4 lvp;${VENTO}
void main(){ vec4 w=m*vec4(p,1.); w.xyz=vento(w.xyz, c.a); gl_Position=lvp*w; }`;
const FS2 = `#version 300 es
precision mediump float; void main(){}`;
const TAM = 2048;

export class Tela {
  constructor(canvas) {
    this.canvas = canvas;
    const gl = this.gl = canvas.getContext('webgl2', { antialias: true, powerPreference: 'high-performance' });
    if (!gl) throw new Error('Este navegador não tem WebGL2, que o jogo usa para desenhar.');
    this.prog = this._prog(VS, FS); this.progS = this._prog(VS2, FS2); this.progC = this._prog(VC, FC); this.vazio = gl.createVertexArray();
    this.tex = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, this.tex);
    gl.texStorage2D(gl.TEXTURE_2D, 1, gl.DEPTH_COMPONENT24, TAM, TAM);
    for (const [k, v] of [[gl.TEXTURE_COMPARE_MODE, gl.COMPARE_REF_TO_TEXTURE], [gl.TEXTURE_COMPARE_FUNC, gl.LEQUAL],
      [gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR],
      [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
    this.fbo = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, this.fbo);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.TEXTURE_2D, this.tex, 0);
    gl.drawBuffers([gl.NONE]); gl.readBuffer(gl.NONE);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    gl.enable(gl.DEPTH_TEST);
    gl.blendFuncSeparate(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA, gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
  }
  _prog(vs, fs) {
    const gl = this.gl, p = gl.createProgram();
    for (const [t, s] of [[gl.VERTEX_SHADER, vs], [gl.FRAGMENT_SHADER, fs]]) {
      const h = gl.createShader(t); gl.shaderSource(h, s); gl.compileShader(h);
      if (!gl.getShaderParameter(h, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(h));
      gl.attachShader(p, h);
    }
    gl.linkProgram(p);
    if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(p));
    const u = {}, n = gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS);
    for (let i = 0; i < n; i++) { const nome = gl.getActiveUniform(p, i).name; u[nome.replace('[0]', '')] = gl.getUniformLocation(p, nome); }
    return { p, u };
  }
  malha(m) {
    const gl = this.gl, vbo = gl.createBuffer(), dados = new Float32Array(m.v);
    gl.bindBuffer(gl.ARRAY_BUFFER, vbo); gl.bufferData(gl.ARRAY_BUFFER, dados, gl.STATIC_DRAW);
    const r = { vbo, n: dados.length / 10, inst: null, ni: 0 };
    r.vao = this._vao(vbo, null);
    return r;
  }
  _vao(vbo, inst) {
    const gl = this.gl, vao = gl.createVertexArray(); gl.bindVertexArray(vao);
    gl.bindBuffer(gl.ARRAY_BUFFER, vbo);
    [[0, 3, 0], [1, 3, 12], [2, 4, 24]].forEach(([l, n, o]) => { gl.enableVertexAttribArray(l); gl.vertexAttribPointer(l, n, gl.FLOAT, false, 40, o); });
    if (inst) {
      gl.bindBuffer(gl.ARRAY_BUFFER, inst);
      for (let i = 0; i < 4; i++) { gl.enableVertexAttribArray(3 + i); gl.vertexAttribPointer(3 + i, 4, gl.FLOAT, false, 64, i * 16); gl.vertexAttribDivisor(3 + i, 1); }
    }
    gl.bindVertexArray(null);
    return vao;
  }
  instancias(r, matrizes) {
    const gl = this.gl;
    if (!r.inst) { r.inst = gl.createBuffer(); r.vaoi = this._vao(r.vbo, r.inst); }
    const d = new Float32Array(matrizes.length * 16);
    matrizes.forEach((m, i) => d.set(m, i * 16));
    gl.bindBuffer(gl.ARRAY_BUFFER, r.inst); gl.bufferData(gl.ARRAY_BUFFER, d, gl.DYNAMIC_DRAW);
    r.ni = matrizes.length;
  }
  apagar(r) {
    if (!r) return;
    const gl = this.gl; gl.deleteBuffer(r.vbo); gl.deleteVertexArray(r.vao);
    if (r.inst) { gl.deleteBuffer(r.inst); gl.deleteVertexArray(r.vaoi); }
  }
  _lista(itens, u) {
    const gl = this.gl;
    for (const it of itens) {
      const r = it.malha; if (!r || !r.n) continue;
      if (u) { gl.uniform4fv(u.tinta, it.tinta || [0, 0, 0, 0]); gl.uniform1f(u.alfa, it.alfa ?? 1); }
      if (it.inst) { if (r.ni) { gl.bindVertexArray(r.vaoi); gl.drawArraysInstanced(gl.TRIANGLES, 0, r.n, r.ni); } }
      else {
        gl.bindVertexArray(r.vao); const m = it.m || IDENT;
        for (let i = 0; i < 4; i++) gl.vertexAttrib4f(3 + i, m[i*4], m[i*4+1], m[i*4+2], m[i*4+3]);
        gl.drawArrays(gl.TRIANGLES, 0, r.n);
      }
    }
    gl.bindVertexArray(null);
  }
  ajustar(w, h) { if (this.canvas.width !== w || this.canvas.height !== h) { this.canvas.width = w; this.canvas.height = h; } }
  // cam: {de, para, fov}; luz: resultado de luzDoDia; itens: [{malha, m|inst, tinta, alfa, semSombra}]
  desenhar(cam, luz, itens, lampadas = [], raio = 30, longe = 170) {
    const gl = this.gl, { width: w, height: h } = this.canvas;
    // o centro do mapa de sombra anda em passos para a borda não tremer
    const c = cam.para.map(v => Math.round(v));
    const lvp = mul(orto(raio, 1, 160), olhar([0, 1, 2].map(i => c[i] + luz.dir[i] * 80), c));
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.fbo); gl.viewport(0, 0, TAM, TAM); gl.clear(gl.DEPTH_BUFFER_BIT);
    const seg = performance.now() / 1000 % 5000;
    gl.useProgram(this.progS.p); gl.uniform1f(this.progS.u.tempo, seg); gl.uniformMatrix4fv(this.progS.u.lvp, false, lvp);
    this._lista(itens.filter(i => !i.semSombra && (i.alfa ?? 1) === 1));
    gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, w, h);
    gl.clearColor(...luz.nevoa, luz.fundo ?? 1); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
    if ((luz.fundo ?? 1) === 1) {      // céu com sol, nuvens e estrelas
      const p = norm([0, 1, 2].map(i => cam.para[i] - cam.de[i])), d = norm(vet(p, [0, 1, 0])), k = vet(d, p), t = Math.tan(cam.fov / 2), u = this.progC.u;
      gl.useProgram(this.progC.p); gl.uniform3fv(u.f, p); gl.uniform3fv(u.d, d.map(v => v * t * w / h)); gl.uniform3fv(u.c, k.map(v => v * t));
      gl.uniform3fv(u.nevoa, luz.nevoa); gl.uniform3fv(u.sol, luz.dir); gl.uniform3fv(u.corSol, luz.corSol); gl.uniform1f(u.noite, luz.noite); gl.uniform1f(u.tempo, seg);
      gl.disable(gl.DEPTH_TEST); gl.bindVertexArray(this.vazio); gl.drawArrays(gl.TRIANGLES, 0, 3); gl.bindVertexArray(null); gl.enable(gl.DEPTH_TEST);
    }
    const vp = this.vp = mul(perspectiva(cam.fov, w / h, 0.3, 420), olhar(cam.de, cam.para)), { p, u } = this.prog;
    gl.useProgram(p); gl.bindTexture(gl.TEXTURE_2D, this.tex);
    gl.uniformMatrix4fv(u.vp, false, vp); gl.uniformMatrix4fv(u.lvp, false, lvp);
    for (const k of ['corSol', 'ceu', 'chao', 'nevoa']) gl.uniform3fv(u[k], luz[k]);
    gl.uniform3fv(u.sol, luz.dir); gl.uniform3fv(u.olho, cam.de); gl.uniform1f(u.noite, luz.noite); gl.uniform1f(u.longe, longe); gl.uniform1f(u.tempo, seg); gl.uniform4f(u.foco, ...cam.para, cam.janela || 0);
    const l = lampadas.slice(0, 14); gl.uniform1i(u.nl, l.length); if (l.length) gl.uniform4fv(u.lamp, l.flat());
    this._lista(itens.filter(i => (i.alfa ?? 1) === 1), u);
    const vidro = itens.filter(i => (i.alfa ?? 1) < 1);
    if (vidro.length) { gl.enable(gl.BLEND); this._lista(vidro, u); gl.disable(gl.BLEND); }
  }
}
const IDENT = ident();
const mistura = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const suave = (a, b, x) => { x = Math.max(0, Math.min(1, (x - a) / (b - a))); return x * x * (3 - 2 * x); };

export function luzDoDia(minuto) {
  const h = (minuto / 60) % 24, alt = Math.sin((h - 6) / 12 * Math.PI), dia = suave(-0.08, 0.28, alt);
  const lua = suave(0.02, -0.15, alt) ? 1 - suave(-0.15, 0.02, alt) : 0, baixo = 1 - suave(0.1, 0.6, alt);
  const az = (h - 12) / 12 * Math.PI * 0.75;
  const dir = alt > -0.06 ? norm([-Math.sin(az), 0.55 + Math.max(alt, 0) * 0.75, 0.55]) : norm([0.45, 1, 0.35]);
  const sol = mistura([1.75, 1.58, 1.3], [2.3, 1.25, 0.6], baixo).map(v => v * suave(-0.05, 0.3, alt));
  return {
    dir, noite: 1 - dia,
    corSol: sol.map((v, i) => v + [0.16, 0.22, 0.38][i] * lua),
    ceu: mistura([0.13, 0.17, 0.32], [0.56, 0.66, 0.78], dia),
    chao: mistura([0.07, 0.08, 0.14], [0.42, 0.38, 0.3], dia),
    nevoa: mistura(mistura([0.09, 0.12, 0.22], [0.74, 0.87, 0.89], dia), [0.95, 0.7, 0.52], baixo * dia * 0.7),
  };
}
