// Matrizes 4x4 em ordem de coluna.
export const ident = () => new Float32Array([1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1]);
export function mul(a, b) {
  const r = new Float32Array(16);
  for (let c = 0; c < 4; c++) for (let l = 0; l < 4; l++)
    r[c*4+l] = a[l]*b[c*4] + a[4+l]*b[c*4+1] + a[8+l]*b[c*4+2] + a[12+l]*b[c*4+3];
  return r;
}
export const mover = (x, y, z) => { const m = ident(); m[12]=x; m[13]=y; m[14]=z; return m; };
export const escala = (x, y, z) => { const m = ident(); m[0]=x; m[5]=y; m[10]=z; return m; };
export const rotX = a => { const m = ident(), c = Math.cos(a), s = Math.sin(a); m[5]=c; m[6]=s; m[9]=-s; m[10]=c; return m; };
export const rotY = a => { const m = ident(), c = Math.cos(a), s = Math.sin(a); m[0]=c; m[2]=-s; m[8]=s; m[10]=c; return m; };
export const rotZ = a => { const m = ident(), c = Math.cos(a), s = Math.sin(a); m[0]=c; m[1]=s; m[4]=-s; m[5]=c; return m; };
export const cadeia = (...ms) => ms.reduce(mul);
export const ponto = (m, [x, y, z]) => [m[0]*x+m[4]*y+m[8]*z+m[12], m[1]*x+m[5]*y+m[9]*z+m[13], m[2]*x+m[6]*y+m[10]*z+m[14]];
export const sub = (a, b) => [a[0]-b[0], a[1]-b[1], a[2]-b[2]];
export const vet = (a, b) => [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]];
export const esc = (a, b) => a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
export const norm = a => { const l = Math.hypot(...a) || 1; return [a[0]/l, a[1]/l, a[2]/l]; };
export function perspectiva(fov, asp, n, f) {
  const t = 1/Math.tan(fov/2), m = new Float32Array(16);
  m[0]=t/asp; m[5]=t; m[10]=(f+n)/(n-f); m[11]=-1; m[14]=2*f*n/(n-f); return m;
}
export function orto(r, n, f) {
  const m = ident(); m[0]=1/r; m[5]=1/r; m[10]=-2/(f-n); m[14]=-(f+n)/(f-n); return m;
}
export function olhar(de, para, cima = [0,1,0]) {
  const z = norm(sub(de, para)), x = norm(vet(cima, z)), y = vet(z, x);
  return new Float32Array([x[0],y[0],z[0],0, x[1],y[1],z[1],0, x[2],y[2],z[2],0, -esc(x,de),-esc(y,de),-esc(z,de),1]);
}
