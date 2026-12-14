/* =================== 3D WORLD =================== */
const cvs = $('#world');
let gl = null;
try { gl = cvs.getContext('webgl2', { antialias: false, alpha: false, powerPreference: 'high-performance', preserveDrawingBuffer: true }); } catch (e) { gl = null; }
let landed = false;
function noGL() { document.body.classList.add('nogl'); cvs.classList.remove('on'); landed = true; }
const FS = {};
const SHADERS = ['clouds', 'town', 'isles', 'hall'];
const VS = `#version 300 es
void main(){vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2);gl_Position=vec4(p*2.-1.,0,1);}`;
const DAY = { sun: [.75, .34, -.4], sunC: [2.5, 2.35, 2.15], top: [.025, .11, .42], hor: [.52, .7, .92], night: 0 };
const TOWNL = { sun: [.5, .62, .35], sunC: [2.6, 2.45, 2.2], top: [.025, .12, .45], hor: [.55, .72, .93], night: 0 };
const SC = { hero: { type: 0 }, isles: { type: 1 }, town: { type: 2 }, none: { type: 3 }, hall: { type: 4 } };
/* four seasons on one landscape: I spring (who I am), II summer in Toronto (work), III autumn (goals), IV a winter night (what's next).
   Each stop is [x, z, radius, height of its landmark's top]. */
const ISL = [[0, -30, 7, 9], [-26, -64, 7.5, 10.5], [22, -98, 7, 5.5], [-6, -134, 8, 3.6]];
const ISL_NAMES = [['Spring', 'Who I am'], ['Summer', 'My work'], ['Autumn', 'This year'], ['Winter', "What's next"]];
const PIL = ISL;
const PILARR = new Float32Array(48); PIL.forEach((q, i) => PILARR.set(q, i * 4));
const ISLE_LIGHT = [
  /* spring morning */ { sun: [-.45, .55, .55], sunC: [2.5, 2.32, 2.12], top: [.06, .2, .55], hor: [.64, .75, .9], fogC: [.68, .76, .88], fogD: .0045, deep: [.03, .1, .13], moss: 1, night: 0, aur: 0 },
  /* summer noon */ { sun: [-.2, .85, .4], sunC: [2.8, 2.6, 2.3], top: [.03, .16, .56], hor: [.5, .7, .95], fogC: [.6, .72, .9], fogD: .003, deep: [.02, .09, .12], moss: 1, night: 0, aur: 0 },
  /* autumn golden hour */ { sun: [.35, .3, -.88], sunC: [2.8, 1.85, 1.05], top: [.08, .14, .4], hor: [.92, .68, .5], fogC: [.86, .66, .5], fogD: .005, deep: [.04, .07, .08], moss: 1, night: 0, aur: 0 },
  /* winter night, by moonlight, under the aurora */ { sun: [.3, .45, -.84], sunC: [.36, .42, .6], top: [.004, .01, .04], hor: [.05, .08, .16], fogC: [.05, .07, .13], fogD: .006, deep: [.01, .02, .04], moss: 1, night: 1, aur: 1 }
];
const isleCam = i => { const q = ISL[i]; return [[q[0] + 4, 8.5, q[1] + 28], [q[0] - 6, 4.5, q[1]]]; };
/* the landscape's height, mirrored from ground() in shaders/isles.glsl using the same noise, so flights stay above it */
let NOISE = null;
function n3js(x, y, z) {
  const N = 64, f = v => v * 4 - .5, X = f(x), Y = f(y), Z = f(z), ix = Math.floor(X), iy = Math.floor(Y), iz = Math.floor(Z), fx = X - ix, fy = Y - iy, fz = Z - iz;
  const g = (a, b, c) => NOISE[(((a % N) + N) % N) + (((b % N) + N) % N) * N + (((c % N) + N) % N) * N * N] / 255;
  const l = (a, b, k) => a + (b - a) * k;
  return l(l(l(g(ix, iy, iz), g(ix + 1, iy, iz), fx), l(g(ix, iy + 1, iz), g(ix + 1, iy + 1, iz), fx), fy), l(l(g(ix, iy, iz + 1), g(ix + 1, iy, iz + 1), fx), l(g(ix, iy + 1, iz + 1), g(ix + 1, iy + 1, iz + 1), fx), fy), fz);
}
function fbmjs(x, y, z, o) { let a = .5, s = 0, w = 0; for (let i = 0; i < o; i++) { s += a * n3js(x, y, z); w += a; x = x * 2.07 + .93; y = y * 2.07 + 2.19; z = z * 2.07 + .51; a *= .5; } return s / w; }
function segD(px, pz, a, b) { const bx = b[0] - a[0], bz = b[1] - a[1], h = Math.max(0, Math.min(1, ((px - a[0]) * bx + (pz - a[1]) * bz) / (bx * bx + bz * bz))); return Math.hypot(px - a[0] - bx * h, pz - a[1] - bz * h); }
/* lowest safe height: skim low over the lakes, clear the treetops over land */
function above(x, z, overWater, overLand) { const g = groundAt(x, z); return Math.max(g, 0) + overWater + (overLand - overWater) * smooth(g / .6); }
function groundAt(x, z) {
  if (!NOISE) return 0;
  const S = ISL, a0 = [S[0][0] + 4, S[0][1] + 44];
  let h = (fbmjs(x * .045, z * .045, 3.1, 2) - .5) * 9 + 1.2;
  const c = Math.min(segD(x, z, a0, S[0]), segD(x, z, S[0], S[1]), segD(x, z, S[1], S[2]), segD(x, z, S[2], S[3]));
  if (c > 22) h += smooth((c - 22) / 42) * (fbmjs(x * .02, z * .02, 7.3, 3) * 34 - 6);
  const sd = Math.min(...S.map(q => Math.hypot(x - q[0], z - q[1])));
  return h + (1.5 - h) * smooth((12 - sd) / 5.5);
}
let isleP = 0, isleSm = 0, room = null;
const norm = v => { const l = Math.hypot(...v) || 1; return v.map(x => x / l); };
const lerp = (a, b, k) => a.map((x, i) => x + (b[i] - x) * k);
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const sub = (a, b) => a.map((x, i) => x - b[i]);
const add = (a, b) => a.map((x, i) => x + b[i]);
const mul = (a, k) => a.map(x => x * k);
const dot3 = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];

const CHAR = [1.62, .9, .62], HEAD = [1.615, 1.635, .6], BUBBLE_AT = [1.62, 1.95, .62], HIDE = [0, -80, 0];
function cr(p0, p1, p2, p3, t) { const t2 = t * t, t3 = t2 * t; return p1.map((_, i) => .5 * ((2 * p1[i]) + (-p0[i] + p2[i]) * t + (2 * p0[i] - 5 * p1[i] + 4 * p2[i] - p3[i]) * t2 + (-p0[i] + 3 * p1[i] - 3 * p2[i] + p3[i]) * t3)); }
/* a smooth flight path through waypoints, walked at an even speed; the first and last points only steer */
function mkPath(P) {
  const S = [], L = [0];
  for (let s = 1; s < P.length - 2; s++) for (let k = 0; k < 24; k++) S.push(cr(P[s - 1], P[s], P[s + 1], P[s + 2], k / 24));
  S.push(P[P.length - 2]);
  for (let i = 1; i < S.length; i++) L.push(L[i - 1] + Math.hypot(...sub(S[i], S[i - 1])));
  const T = L[L.length - 1] || 1;
  const at = u => {
    const x = Math.max(0, Math.min(1, u)) * T; let lo = 0, hi = L.length - 1;
    while (hi - lo > 1) { const m = (lo + hi) >> 1; if (L[m] < x) lo = m; else hi = m; }
    return lerp(S[lo], S[hi], (x - L[lo]) / Math.max(1e-6, L[hi] - L[lo]));
  };
  const dir = u => { const d = .2 / T; return norm(sub(at(Math.min(1, u + d)), at(Math.max(0, u - d)))); };
  const bend = u => { const d = .5 / T; return cross(dir(Math.max(0, u - d)), dir(Math.min(1, u + d)))[1]; };
  return { at, dir, bend };
}
const ends = P => [sub(mul(P[0], 2), P[1]), ...P, sub(mul(P[P.length - 1], 2), P[P.length - 2])];
const smooth = x => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); };
const inOut = x => { x = Math.max(0, Math.min(1, x)); return x < .5 ? 2 * x * x : 1 - (-2 * x + 2) ** 2 / 2; };
let roll = 0, pp = HIDE, pm = [1, 0, 0, 0, 1, 0, 0, 0, 1], ps = .38;
/* right-handed frame: x = her left, y = up, z = the nose */
function basis(f, rl) {
  const r = norm(cross([0, 1, 0], f)), up = cross(f, r), c = Math.cos(rl), s = Math.sin(rl);
  return [...r.map((x, i) => x * c + up[i] * s), ...up.map((x, i) => x * c - r[i] * s), ...f];
}
/* put the plane at u along a path, banking into its turns; f0/f1 ease the heading in from and out to a resting one */
function fly(path, u, dt, f0, w0, f1, w1) {
  let f = path.dir(u);
  roll += (Math.max(-.9, Math.min(.9, -path.bend(u) * 7)) - roll) * Math.min(1, dt * 5);
  const a = f0 ? smooth(u / w0) : 1, b = f1 ? smooth((u - 1 + w1) / w1) : 0;
  if (f0) f = norm(lerp(f0, f, a));
  if (f1) f = norm(lerp(f, f1, b));
  pp = path.at(u); pm = basis(f, roll * a * (1 - b));
}
/* the hero, choreographed: Ellis always arrives riding the paper plane and settles it onto her cloud to sketch.
   Leaving, she takes off again and leads the way. */
const RK = .85, RIDE = 1.5 / RK, SEAT_F = [Math.sin(.38), 0, Math.cos(.38)];
const DOCK = add(add(CHAR, [0, -.07 * RIDE, 0]), mul(SEAT_F, .08 * RIDE));
const T_IN = 5.4, T_OUT = 2.1;
let heroMode = 'wait', heroT0 = 0, PIN = null, POUT = null;
function setHero(m, t) { heroMode = m; heroT0 = t; landed = m === 'rest'; }
function heroPaths() {
  PIN = mkPath(ends([[-30, 10, -46], [-9, 7.5, -32], [8, 5, -18], [5, 2.5, -7.5], [.3, 1.35, -2.4], DOCK]));
  POUT = mkPath(ends([DOCK, add(DOCK, add(mul(SEAT_F, .8), [0, .3, 0])), [3, 2.2, .2], [3.8, 3, -6], [0, 3.4, -19], [-9, 3.2, -38]]));
}
function heroStep(t) {
  const ft = t - heroT0;
  if (heroMode === 'in' && ft >= T_IN) setHero(targetKey === 'isles' ? 'out' : 'rest', t);
  else if (heroMode === 'rest' && targetKey === 'isles') setHero('out', t);
  else if (heroMode === 'out' && ft >= T_OUT && targetKey === 'hero') takeoff();
}
function heroFrame(t, dt) {
  heroStep(t);
  const ft = t - heroT0; let ride = 0, land = 1, follow = 0;
  pp = HIDE;
  if (heroMode === 'wait') land = 0;
  else if (heroMode === 'in') {
    const x = ft / T_IN, u = x * .3 + inOut(x) * .7;
    fly(PIN, u, dt, null, 0, SEAT_F, .1); ps = RIDE; ride = 1; land = 0;
    follow = .22 * Math.max(0, 1 - u * 1.5);
  } else if (heroMode === 'rest') { pp = DOCK; pm = basis(SEAT_F, 0); ps = RIDE; }
  else if (heroMode === 'out') {
    const x = Math.min(1, ft / T_OUT), u = x * x * (1.6 - .6 * x);
    fly(POUT, u, dt, SEAT_F, .1, null, 0); ps = RIDE; ride = 1; land = 0;
    follow = .45 * smooth(x / .6);
  }
  return { ride, land, follow };
}
const CAM = [0, 1.85, 6.1], TARGET = [1.1, 1.08, 0];
let baseYaw = 0, yaw = 0, pitch = 0, vy = 0, vp = 0, look = [0, 0, -1], lookX = 0, lookY = 0, mxN = 0, myN = 0, camNow = CAM, cmNow = null, Fnow = 1.6;
function camMatrix(cam, target, ey, ep, rl = 0) {
  const f0 = norm(sub(target, cam));
  baseYaw = Math.atan2(f0[0], -f0[2]);
  const y0 = baseYaw + ey, p0 = Math.max(-1.2, Math.min(1.2, Math.asin(f0[1]) + ep));
  const f = [Math.sin(y0) * Math.cos(p0), Math.sin(p0), -Math.cos(y0) * Math.cos(p0)];
  let r = norm(cross(f, [0, 1, 0])), u = cross(r, f);
  if (rl) { const c = Math.cos(rl), s = Math.sin(rl); [r, u] = [add(mul(r, c), mul(u, s)), sub(mul(u, c), mul(r, s))]; }
  look = f;
  return [...r, ...u, -f[0], -f[1], -f[2]];
}
const NAMES = ['uRide', 'uR', 'uF', 'uT', 'uLand', 'uNight', 'uMist', 'uFogD', 'uMoss', 'uAur', 'uSkyCl', 'uPS', 'uSteps', 'uNP', 'uCam', 'uSun', 'uSunC', 'uTop', 'uHor', 'uPP', 'uCP', 'uFogC', 'uDeep', 'uCM', 'uPM', 'uPil', 'uArch', 'uN', 'uKind', 'uRad', 'uItem', 'uAt', 'uRK', 'uSeason'];
let par = null, progC = null, progT = null, progI = null, progH = null, listMode = false;
function startProg(src) {
  const mk = (type, s) => { const o = gl.createShader(type); gl.shaderSource(o, s); gl.compileShader(o); return o; };
  const vs = mk(gl.VERTEX_SHADER, VS), fs = mk(gl.FRAGMENT_SHADER, src), prog = gl.createProgram();
  gl.attachShader(prog, vs); gl.attachShader(prog, fs); gl.linkProgram(prog);
  return { prog, vs, fs, state: 'pending', U: {} };
}
function poll(o) {
  if (!o || o.state !== 'pending') return o && o.state;
  if (par && !gl.getProgramParameter(o.prog, par.COMPLETION_STATUS_KHR)) return 'pending';
  if (!gl.getProgramParameter(o.prog, gl.LINK_STATUS)) { console.warn('shader failed:', gl.getShaderInfoLog(o.fs) || gl.getProgramInfoLog(o.prog)); o.state = 'failed'; return 'failed'; }
  NAMES.forEach(n => o.U[n] = gl.getUniformLocation(o.prog, n));
  gl.useProgram(o.prog); gl.uniform1i(o.U.uN, 0); if (o.U.uAt) gl.uniform1i(o.U.uAt, 1);
  o.state = 'ready'; return 'ready';
}
function makeNoise() {
  const N = 64, L = 16, lat = new Float32Array(L * L * L), data = new Uint8Array(N * N * N);
  for (let i = 0; i < lat.length; i++) lat[i] = Math.random();
  const sm = t => t * t * t * (t * (t * 6 - 15) + 10), g = (x, y, z) => lat[(x % L) + (y % L) * L + (z % L) * L * L];
  for (let z = 0; z < N; z++) for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
    const X = x / 4, Y = y / 4, Z = z / 4, ix = X | 0, iy = Y | 0, iz = Z | 0, fx = sm(X - ix), fy = sm(Y - iy), fz = sm(Z - iz);
    const a = g(ix, iy, iz) + (g(ix + 1, iy, iz) - g(ix, iy, iz)) * fx, b = g(ix, iy + 1, iz) + (g(ix + 1, iy + 1, iz) - g(ix, iy + 1, iz)) * fx;
    const c = g(ix, iy, iz + 1) + (g(ix + 1, iy, iz + 1) - g(ix, iy, iz + 1)) * fx, d = g(ix, iy + 1, iz + 1) + (g(ix + 1, iy + 1, iz + 1) - g(ix, iy + 1, iz + 1)) * fx;
    const e = a + (b - a) * fy, f = c + (d - c) * fy;
    data[x + y * N + z * N * N] = Math.round((e + (f - e) * fz) * 255);
  }
  NOISE = data;
  const tex = gl.createTexture(); gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_3D, tex);
  gl.texImage3D(gl.TEXTURE_3D, 0, gl.R8, N, N, N, 0, gl.RED, gl.UNSIGNED_BYTE, data);
  [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T, gl.TEXTURE_WRAP_R].forEach(w => gl.texParameteri(gl.TEXTURE_3D, w, gl.REPEAT));
  gl.texParameteri(gl.TEXTURE_3D, gl.TEXTURE_MIN_FILTER, gl.LINEAR); gl.texParameteri(gl.TEXTURE_3D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
  gl.bindVertexArray(gl.createVertexArray());
}
/* The scene is ray-marched into an offscreen buffer at a fraction of the screen's real (device) pixels, then
   scaled up to full resolution with a contrast-adaptive sharpen, so edges stay crisp on retina screens.
   `scale` adapts to the frame rate. */
const DPR = Math.min(2, devicePixelRatio || 1);
let scale = innerWidth < 700 ? .45 : .55, steps = innerWidth < 700 ? 64 : 96, RW = 0, RH = 0;
let up = null, fbo = null, fboTex = null, fboW = 0, fboH = 0;
function resize() {
  const W = Math.round(innerWidth * DPR), H = Math.round(innerHeight * DPR);
  if (cvs.width !== W || cvs.height !== H) { cvs.width = W; cvs.height = H; }
  RW = Math.max(160, Math.round(W * scale)); RH = Math.max(100, Math.round(H * scale));
  if (RW > W * .97) { RW = W; RH = H; }
}
function target() {
  if (RW === cvs.width) { gl.bindFramebuffer(gl.FRAMEBUFFER, null); return false; }
  if (!fbo) { fbo = gl.createFramebuffer(); fboTex = gl.createTexture(); }
  if (fboW !== RW || fboH !== RH) {
    fboW = RW; fboH = RH; gl.activeTexture(gl.TEXTURE2); gl.bindTexture(gl.TEXTURE_2D, fboTex);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, RW, RH, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
    [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER].forEach(k => gl.texParameteri(gl.TEXTURE_2D, k, gl.LINEAR));
    [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T].forEach(k => gl.texParameteri(gl.TEXTURE_2D, k, gl.CLAMP_TO_EDGE));
    gl.bindFramebuffer(gl.FRAMEBUFFER, fbo); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, fboTex, 0);
    gl.activeTexture(gl.TEXTURE0);
  }
  gl.bindFramebuffer(gl.FRAMEBUFFER, fbo); return true;
}
const UP_FS = `#version 300 es
precision highp float;uniform sampler2D uS;uniform vec2 uIn,uOut;uniform float uK;out vec4 O;
void main(){vec2 uv=gl_FragCoord.xy/uOut,px=1./uIn;
 vec3 c=texture(uS,uv).rgb,n=texture(uS,uv+vec2(0,px.y)).rgb,s=texture(uS,uv-vec2(0,px.y)).rgb,e=texture(uS,uv+vec2(px.x,0)).rgb,w=texture(uS,uv-vec2(px.x,0)).rgb;
 vec3 mn=min(c,min(min(n,s),min(e,w))),mx=max(c,max(max(n,s),max(e,w)));
 vec3 a=sqrt(clamp(min(mn,1.-mx)/max(mx,vec3(1e-4)),0.,1.)),k=-a*uK;
 O=vec4(clamp((c+(n+s+e+w)*k)/(1.+4.*k),0.,1.),1.);}`;
function upscale() {
  if (!up) { up = startProg(UP_FS); up.state = 'ready'; ['uS', 'uIn', 'uOut', 'uK'].forEach(n => up.U[n] = gl.getUniformLocation(up.prog, n)); }
  gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, cvs.width, cvs.height); gl.useProgram(up.prog);
  gl.activeTexture(gl.TEXTURE2); gl.bindTexture(gl.TEXTURE_2D, fboTex); gl.uniform1i(up.U.uS, 2); gl.activeTexture(gl.TEXTURE0);
  gl.uniform2f(up.U.uIn, RW, RH); gl.uniform2f(up.U.uOut, cvs.width, cvs.height);
  gl.uniform1f(up.U.uK, Math.min(.2, .08 + (cvs.width / RW - 1) * .1));
  gl.drawArrays(gl.TRIANGLES, 0, 3);
}
let sceneKey = 'hero', targetKey = 'hero', mist = 0, mistDir = 0, drawn = 0;
let last = performance.now(), frames = [];
/* season hops: Ellis flies ahead on her plane and the camera chases her, each hop on its own route */
const SEG = [
  /* spring → summer: under the cherry tree's branches, low over the meadow and lakes */
  [[5, 4, -20], [3, 3.6, -34], [-9, 3.6, -44], [-17, 5.5, -47]],
  /* summer → autumn: buzz past the CN Tower's pod, then skim the autumn canopy */
  [[-24, 7.5, -57], [-25.1, 6.9, -63.8], [-21, 6.5, -73], [-5, 5, -86], [12, 5.5, -88]],
  /* autumn → winter: night falls, the snow starts, and she circles the cottage by the frozen lake under the aurora */
  [[20, 9, -86], [12, 10, -118], [2, 9, -152], [-18, 8, -150], [-22, 7, -128]]
];
const CHASE = [[6, 2, 1], [6, 1.4, .6], [9, 4, 2]];
/* where the camera keeps its eye during each hop, if anywhere: the third circles the winter cottage */
const FOCUS = [null, null, [-7.2, 3, -133.4]];
const TRANSIT = [
  ['into summer', 'Toronto'],
  ['into autumn', 'The woods'],
  ['into winter', 'The frozen lake']
];
let isleArrive = -9, transitK = -1, camRoll = 0;
function isleRest(i, t, mob) {
  const [c, g] = isleCam(i), tg = mob ? add(g, [6, 2.5, 0]) : g, cam = add(c, [0, Math.sin(t * .4) * .15, 0]);
  const fw = norm(sub(tg, cam)), rr = norm(cross(fw, [0, 1, 0])), up = cross(rr, fw);
  const off = s => add(add(mul(fw, 6), mul(rr, Math.sin(s * .45) * 2 + 2.5)), mul(up, Math.sin(s * .7) * .5 - .6));
  const o1 = off(t), o2 = off(t + .05);
  return { cam, tgt: tg, fw, rr, up, pp: add(cam, o1), f: norm(add(add(mul(rr, -1), mul(fw, -.3)), mul(sub(o2, o1), 4))), sway: Math.sin(t * .45) * .18 };
}
function enterScene(k, t) {
  const from = sceneKey; sceneKey = k; yaw = pitch = 0;
  if (k === 'hero' && from !== 'hero') takeoff();
  if (k === 'isles' && from === 'hero') isleArrive = t;
}
function frame(now) {
  const dt = Math.min(.1, (now - last) / 1000); last = now;
  const t = now / 1000;
  if (poll(progC) === 'failed') { noGL(); return false; }
  if (progC.state !== 'ready') return true;
  if (!progI) progI = startProg(FS.isles);
  poll(progI);
  if (room === 'town' && !progT) progT = startProg(FS.town);
  if (progT) poll(progT);
  if (hallRoom() && !progH) progH = startProg(FS.hall);
  if (progH) poll(progH);
  const want = room === 'town' ? 'town' : hallRoom() ? 'hall' : room ? 'none' : targetKey;
  if (want !== targetKey) targetKey = want;
  const goingIn = SC[targetKey].type === 3, comingFrom = SC[sceneKey].type === 3;
  if (targetKey !== sceneKey && mistDir === 0) {
    if (reduce || goingIn || comingFrom) enterScene(targetKey, t);
    /* leaving the hero: let her fetch her plane and fly off first; the mist only comes as she's away */
    else if (sceneKey === 'hero' && targetKey === 'isles' && heroMode !== 'wait' && heroMode !== 'in') { if (heroMode === 'out' && t - heroT0 > T_OUT * .5) mistDir = 1; }
    else mistDir = 1;
  }
  if (mistDir > 0) { mist += dt / .5; if (mist >= 1) { mist = 1; enterScene(targetKey, t); mistDir = -1; } }
  else if (mistDir < 0) { mist -= dt / .9; if (mist <= 0) { mist = 0; mistDir = 0; } }
  document.body.classList.toggle('lead', sceneKey === 'hero' && targetKey === 'isles');
  const S = SC[sceneKey];
  cvs.classList.toggle('on', drawn > 0 && S.type !== 3);
  if (S.type === 3) { updateOverlays(null, false); return true; }
  lookX += (mxN * .12 - lookX) * Math.min(1, dt * 3); lookY += (-myN * .06 - lookY) * Math.min(1, dt * 3);
  if (!dragging) { yaw += vy; pitch += vp; vy *= .93; vp *= .93; }
  pitch = Math.max(-.6, Math.min(.55, pitch));
  const town = S.type === 2 && progT && progT.state === 'ready';
  const hall = S.type === 4 && progH && progH.state === 'ready';
  const isles = S.type === 1 && progI.state === 'ready';
  let cam, tgt, P, uLandV = 0, rideV = 0, IL = null, seasonV = 0;
  const mob = innerWidth < 700;
  camRoll = 0; transitK = -1;
  if (isles) {
    isleSm += (isleP - isleSm) * Math.min(1, dt * 3);
    const k = Math.max(0, Math.min(3, isleSm)), i0 = Math.min(2, Math.floor(k)), f = k - i0;
    const A = isleRest(i0, t, mob), B = isleRest(i0 + 1, t, mob), L0 = ISLE_LIGHT[i0], L1 = ISLE_LIGHT[i0 + 1];
    let e;
    ps = 1.1; rideV = 1;
    if (reduce) {
      e = smooth((f - .3) / .4); const R = e < .5 ? A : B;
      cam = lerp(A.cam, B.cam, e); cam[1] += Math.sin(e * Math.PI) * 6; tgt = lerp(A.tgt, B.tgt, e); pp = R.pp; pm = basis(R.f, 0);
    } else {
      const sp = smooth((f - .2) / .6); e = sp;
      if (sp <= 0 || sp >= 1) {
        const R = sp >= 1 ? B : A; cam = R.cam; tgt = R.tgt;
        roll += (R.sway - roll) * Math.min(1, dt * 3); pp = R.pp; pm = basis(R.f, roll);
        /* just arrived from the clouds: she swoops in past the camera and takes the lead */
        const a = (t - isleArrive) / 2.2;
        if (a < 1) {
          const from = add(R.cam, add(add(mul(R.rr, -2.6), mul(R.up, -1.7)), mul(R.fw, 2.2)));
          const s = inOut(a), arc = Math.sin(s * Math.PI), dir = norm(add(sub(R.pp, from), mul(R.up, 2.5 * Math.cos(s * Math.PI))));
          pp = add(lerp(from, R.pp, s), mul(R.up, arc * .9)); pm = basis(norm(lerp(dir, R.f, smooth((a - .6) / .4))), roll - .55 * arc);
        }
      } else {
        const path = mkPath([sub(A.pp, mul(A.f, 4)), A.pp, ...SEG[i0], B.pp, add(B.pp, mul(B.f, 4))]);
        fly(path, sp, dt, A.f, .1, B.f, .1);
        pp = [pp[0], Math.max(pp[1], above(pp[0], pp[2], 1.6, 5.2)), pp[2]];
        const D = path.dir(sp), Dh = norm([D[0], D[1] * .35, D[2]]), [bk, hi, ld] = CHASE[i0];
        const w = smooth(sp / .28) * smooth((1 - sp) / .28);
        let cc = add(sub(pp, mul(Dh, bk)), [0, hi, 0]), ct = add(add(pp, mul(Dh, 6)), [0, -ld, 0]);
        const F = FOCUS[i0];
        if (F) { /* orbit: the camera stays just outside her circle, a beat behind, with the cottage beyond her */
          const dx = pp[0] - F[0], dz = pp[2] - F[2], an = Math.atan2(dx, dz) - .14, rad = Math.hypot(dx, dz) + 9;
          cc = [F[0] + Math.sin(an) * rad, pp[1] + hi, F[2] + Math.cos(an) * rad]; ct = lerp(F, pp, .55);
        }
        cam = lerp(lerp(A.cam, B.cam, sp), cc, w); tgt = lerp(lerp(A.tgt, B.tgt, sp), ct, w);
        cam[1] = Math.max(cam[1], above(cam[0], cam[2], 1.5, 5.6)); camRoll = roll * .35 * w;
        if (sp > .18 && sp < .8) transitK = i0;
      }
    }
    IL = {}; ['sun', 'sunC', 'top', 'hor', 'fogC', 'deep'].forEach(n => IL[n] = lerp(L0[n], L1[n], e)); ['fogD', 'moss', 'night', 'aur'].forEach(n => IL[n] = L0[n] + (L1[n] - L0[n]) * e); seasonV = i0 + e;
    P = IL;
  } else if (!town && !hall) {
    P = DAY; cam = CAM.slice(); tgt = mob ? [1.45, 1.05, 0] : TARGET;
    if (sceneKey === 'hero') { const h = heroFrame(t, dt); rideV = h.ride; uLandV = h.land; if (h.follow) tgt = lerp(tgt, pp, h.follow); }
    else { pp = HIDE; uLandV = S.type === 0 ? 1 : 0; }
  } else if (hall) {
    P = TOWNL; cam = [0, 1.72, 0]; tgt = [hallKind && !mob ? -1.7 : 0, hallKind ? 1.5 : 1.38, -6];
    pp = [0, -80, 0]; ps = .3;
    for (let k = 0; k < 24; k++) { hov[k] += ((k === hovK ? 1 : 0) - hov[k]) * Math.min(1, dt * (k === hovK ? 1.6 : 2.5)); ITEMS[k * 4 + 1] = hov[k]; }
  } else {
    P = TOWNL; cam = [0, 3.3 + Math.sin(t * .5) * .04, mob ? 3.2 : 4.4]; tgt = [0, 2.3, -12];
    const pa = t * .3, ppos = [Math.sin(pa) * 7, 6 + Math.sin(t * .8) * .3, -Math.cos(pa) * 7], pnext = [Math.sin(pa + .05) * 7, 6 + Math.sin((t + .17) * .8) * .3, -Math.cos(pa + .05) * 7];
    pp = ppos; pm = basis(norm(sub(pnext, ppos)), -.45); ps = .5;
  }
  if (mist > 0) cam = add(cam, mul(look, mist * 1.5));
  const cm = camMatrix(cam, tgt.map((x, i) => i === 1 ? x + (reduce ? 0 : Math.sin(t * .5) * .015) : x), yaw + lookX, pitch + lookY, camRoll);
  const prog = hall ? progH : town ? progT : isles ? progI : progC, U = prog.U;
  gl.useProgram(prog.prog);
  resize(); const off = target();
  gl.viewport(0, 0, RW, RH);
  const asp = RW / RH, F0 = hall ? 1.05 : town ? 1.25 : 1.6, F = asp < 1.1 ? F0 * Math.max(.5, asp) * 1.05 : F0;
  gl.uniform1f(U.uF, F);
  gl.uniform2f(U.uR, RW, RH); gl.uniform1f(U.uT, reduce ? 4 : t % 1000);
  gl.uniform1i(U.uSteps, steps); gl.uniform1f(U.uMist, mist);
  gl.uniform1f(U.uRide, rideV); gl.uniform1f(U.uRK, RK); gl.uniform1f(U.uLand, uLandV); gl.uniform1f(U.uPS, ps);
  gl.uniform1f(U.uNight, P.night); gl.uniform3fv(U.uSun, norm(P.sun)); gl.uniform3fv(U.uSunC, P.sunC);
  gl.uniform3fv(U.uTop, P.top); gl.uniform3fv(U.uHor, P.hor);
  gl.uniform3fv(U.uCam, cam); gl.uniform3fv(U.uPP, pp); gl.uniform3fv(U.uCP, CHAR);
  gl.uniformMatrix3fv(U.uCM, false, cm); gl.uniformMatrix3fv(U.uPM, false, pm);
  gl.uniform1f(U.uSkyCl, town ? .8 : isles ? .9 : 0); gl.uniform1f(U.uAur, isles ? IL.aur : 0); gl.uniform1f(U.uSeason, seasonV);
  if (isles) { gl.uniform4fv(U.uPil, PILARR); gl.uniform1i(U.uNP, PIL.length); gl.uniform4fv(U.uArch, [-14, 0, -92, 5]); gl.uniform1f(U.uMoss, IL.moss); gl.uniform3fv(U.uFogC, IL.fogC); gl.uniform1f(U.uFogD, IL.fogD); gl.uniform3fv(U.uDeep, IL.deep); }
  if (hall) { gl.uniform1i(U.uKind, hallKind); gl.uniform1f(U.uRad, hallKind ? 4.7 : 6.3); gl.uniform4fv(U.uItem, ITEMS); gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, atlasTex); gl.activeTexture(gl.TEXTURE0); }
  gl.drawArrays(gl.TRIANGLES, 0, 3);
  if (off) upscale();
  drawn++;
  camNow = cam; cmNow = cm; Fnow = F;
  updateOverlays(town, isles);
  updateHall(hall);
  frames.push(dt); if (frames.length > 30) {
    const avg = frames.reduce((a, b) => a + b) / frames.length; frames = [];
    if (avg > .036 && scale > .25) scale *= .88; else if (avg < .02 && scale < 1) scale = Math.min(1, scale * 1.06);
    if (avg > .06 && steps > 50) steps -= 10;
  }
  return true;
}
function project(P) {
  if (!cmNow) return null;
  const r = [cmNow[0], cmNow[1], cmNow[2]], u = [cmNow[3], cmNow[4], cmNow[5]], f = [-cmNow[6], -cmNow[7], -cmNow[8]];
  const v = sub(P, camNow), z = dot3(v, f); if (z < .3) return null;
  const H = innerHeight; return [innerWidth / 2 + dot3(v, r) / z * Fnow * H, H / 2 - dot3(v, u) / z * Fnow * H, z];
}
function updateOverlays(town, isles) {
  const iOn = !!isles && sceneKey === 'isles' && targetKey === 'isles' && mist < .35;
  isignsEl.classList.toggle('on', iOn);
  if (iOn) ISIGNS.forEach((el, i) => { const q = ISL[i], p = project([q[0], q[3] + 1.2, q[1]]); if (!p || p[0] < -200 || p[0] > innerWidth + 200) { el.style.visibility = 'hidden'; return; } const k = Math.max(.55, Math.min(1.05, 30 / p[2])); el.style.visibility = 'visible'; el.style.transform = `translate(${p[0].toFixed(1)}px,${p[1].toFixed(1)}px) translate(-50%,-100%) scale(${k.toFixed(3)})`; });
  const bOn = sceneKey === 'hero' && targetKey === 'hero' && heroMode === 'rest' && performance.now() / 1000 - heroT0 > .6 && mist < .2 && scrollY < innerHeight * .6;
  if (bOn) { const q = project(BUBBLE_AT); if (q) bubbleEl.style.transform = `translate(${(q[0] - 30).toFixed(1)}px,${(q[1] - bubbleEl.offsetHeight - 14).toFixed(1)}px)`; }
  bubbleEl.classList.toggle('on', !!bOn);
  const k = !!isles && mist < .2 ? transitK : -1;
  if (k >= 0 && transEl.dataset.k !== String(k)) { transEl.dataset.k = k; transEl.innerHTML = `<small>${esc(TRANSIT[k][0])}</small><b>${esc(TRANSIT[k][1])}</b>`; }
  transEl.classList.toggle('on', k >= 0);
  const sOn = !!town && sceneKey === 'town' && room === 'town' && mist < .35;
  signsEl.classList.toggle('on', sOn);
  if (!sOn) return;
  SHOPS.forEach(s => {
    const q = project(s.anchor);
    if (!q || q[0] < -150 || q[0] > innerWidth + 150) { s.el.style.visibility = 'hidden'; return; }
    const k = Math.max(.6, Math.min(1.15, 13 / q[2]));
    s.el.style.visibility = 'visible'; s.el.style.zIndex = String(1000 - Math.round(q[2] * 10));
    s.el.style.transform = `translate(${q[0].toFixed(1)}px,${q[1].toFixed(1)}px) translate(-50%,-100%) scale(${k.toFixed(3)})`;
  });
}
function pickShop(x, y) {
  if (!cmNow || sceneKey !== 'town') return -1;
  const H = innerHeight, ux = (x - innerWidth / 2) / H, uy = -(y - H / 2) / H;
  const r = [cmNow[0], cmNow[1], cmNow[2]], u = [cmNow[3], cmNow[4], cmNow[5]], f = [-cmNow[6], -cmNow[7], -cmNow[8]];
  const d = norm(add(add(mul(r, ux), mul(u, uy)), mul(f, Fnow)));
  const o = camNow;
  if (d[2] < -.05) { const tt = (-7.4 - o[2]) / d[2], x = o[0] + d[0] * tt, y = o[1] + d[1] * tt;
    if (y > 0 && y < 4.6 && Math.abs(x) < 6.6) return Math.max(0, Math.min(4, Math.round(x / 2.62) + 2)); }
  return -1;
}
function loop(now) {
  let ok = true;
  if (!document.hidden) { try { ok = frame(now); } catch (e) { console.error(e); ok = false; noGL(); } } else last = now;
  if (ok) requestAnimationFrame(loop);
}
function takeoff() {
  heroPaths(); roll = 0;
  setHero(reduce ? 'rest' : 'in', performance.now() / 1000);
}

let dragging = false, lx = 0, ly = 0, moved = 0;
addEventListener('pointerdown', e => {
  if (e.button > 0 || modalOpen || !lb.hidden || (room && !room3D()) || e.target.closest('a,button,input,textarea,nav,.txt,.card,.modal,.lightbox,.room')) return;
  dragging = true; lx = e.clientX; ly = e.clientY; moved = 0; document.body.classList.add('drag'); hero.classList.add('moved');
});
addEventListener('pointermove', e => {
  if (e.pointerType === 'mouse') { mxN = e.clientX / innerWidth - .5; myN = e.clientY / innerHeight - .5; }
  if (!dragging) {
    if (hallRoom() && e.pointerType === 'mouse' && !modalOpen && lb.hidden && !e.target.closest('.card,nav,.modal,button')) { const k = pickSlot(e.clientX, e.clientY); hovK = k; document.body.style.cursor = k >= 0 ? 'pointer' : ''; HSIGNS.forEach((el, i) => el && el.classList.toggle('hov', i === k)); }
    if (room === 'town' && e.pointerType === 'mouse' && !modalOpen && !e.target.closest('.txt,nav,.modal')) { const i = pickShop(e.clientX, e.clientY); document.body.style.cursor = i >= 0 ? 'pointer' : ''; SHOPS.forEach((s, k) => s.el.classList.toggle('hov', k === i)); }
    return;
  }
  const dx = e.clientX - lx, dy = e.clientY - ly; lx = e.clientX; ly = e.clientY; moved += Math.abs(dx) + Math.abs(dy);
  vy = -dx * .004; vp = dy * .003; yaw += vy; pitch += vp;
});
addEventListener('pointerup', e => {
  if (dragging && moved < 6 && room === 'town') { const i = pickShop(e.clientX, e.clientY); if (i >= 0) openShop(i); }
  if (dragging && moved < 6 && hallRoom()) { const k = pickSlot(e.clientX, e.clientY); if (k >= 0) openSlot(k); }
  dragging = false; document.body.classList.remove('drag');
});
addEventListener('pointercancel', () => { dragging = false; document.body.classList.remove('drag'); });
addEventListener('wheel', e => {
  if (modalOpen || SC[targetKey].type === 3 || (room && !room3D())) return;
  if (Math.abs(e.deltaX) > Math.abs(e.deltaY) * 1.2) { e.preventDefault(); yaw -= e.deltaX * .0025; vy = 0; hero.classList.add('moved'); }
}, { passive: false });
addEventListener('keydown', e => { if (modalOpen || (e.target.closest && e.target.closest('input,textarea'))) return; if (SC[targetKey].type === 3) return; if (e.key === 'ArrowLeft') vy = .03; if (e.key === 'ArrowRight') vy = -.03; });

if (gl) {
  try {
    par = gl.getExtension('KHR_parallel_shader_compile');
    cvs.addEventListener('webglcontextlost', e => { e.preventDefault(); noGL(); });
    makeNoise();
    setTimeout(() => {
      Promise.all(SHADERS.map(n => fetch('shaders/' + n + '.glsl', { cache: 'no-cache' }).then(r => { if (!r.ok) throw new Error(n); return r.text(); }).then(t => { FS[n] = t; })))
        .then(() => { progC = startProg(FS.clouds); requestAnimationFrame(loop); setTimeout(takeoff, 200); })
        .catch(e => { console.error(e); noGL(); });
    }, 60);
    setTimeout(() => { if (!drawn) { console.warn('3D took too long; showing the painted sky instead.'); noGL(); } }, 12000);
  } catch (err) { console.error(err); noGL(); }
} else noGL();
window.__sim = { land: () => { heroPaths(); setHero('rest', performance.now() / 1000 - 1); }, hero: (m, ago = 0) => { heroPaths(); setHero(m, performance.now() / 1000 - ago); }, isle: v => { isleP = isleSm = v; }, scene: k => { sceneKey = targetKey = k; mist = 0; mistDir = 0; }, render: () => { const n = performance.now(); last = n - 16; return frame(n); }, scale: v => { scale = v; }, look: (y, p) => { yaw = y; pitch = p; vy = vp = 0; }, state: () => ({ c: progC && progC.state, t: progT && progT.state, h: progH && progH.state, drawn }), hover: k => { hovK = k; } };

/* =================== breeze: light motes your cursor blows aside =================== */
const ov = $('#motes'), oc = ov.getContext('2d');
let motes = [], MX = -999, MY = -999, PMX = -999, PMY = -999, OW = 0, OH = 0;
function sizeOv() {
  const dpr = Math.min(2, devicePixelRatio || 1); OW = innerWidth; OH = innerHeight;
  ov.width = OW * dpr; ov.height = OH * dpr; oc.setTransform(dpr, 0, 0, dpr, 0, 0);
  motes = Array.from({ length: Math.round(OW * OH / 15000) }, () => ({ x: Math.random() * OW, y: Math.random() * OH, r: Math.random() * 1.6 + .6, p: Math.random() * 6, vx: 0, vy: 0, dx: .15 + Math.random() * .25 }));
}
addEventListener('resize', sizeOv); sizeOv();
addEventListener('pointermove', e => { MX = e.clientX; MY = e.clientY; });
document.addEventListener('pointerleave', () => { MX = MY = -999; });
function drawOv(t) {
  oc.clearRect(0, 0, OW, OH);
  if (SC[targetKey].type === 3) return;
  const vis = 1 - mist, mvx = PMX > -999 ? MX - PMX : 0, mvy = PMY > -999 ? MY - PMY : 0; PMX = MX; PMY = MY;
  for (const m of motes) {
    const dx = m.x - MX, dy = m.y - MY, d2 = dx * dx + dy * dy;
    if (d2 < 16000 && !reduce) { const f = 1 - d2 / 16000; m.vx += dx / Math.sqrt(d2 + 1) * f * .9 + mvx * f * .06; m.vy += dy / Math.sqrt(d2 + 1) * f * .9 + mvy * f * .06; }
    m.vx *= .94; m.vy *= .94;
    if (!reduce) { m.x += m.dx + m.vx + Math.sin(t / 1400 + m.p) * .15; m.y += m.vy + Math.cos(t / 1700 + m.p) * .12; }
    if (m.x > OW + 10) m.x = -10; if (m.x < -10) m.x = OW + 10; if (m.y > OH + 10) m.y = -10; if (m.y < -10) m.y = OH + 10;
    oc.fillStyle = `rgba(255,255,255,${((.55 + .45 * Math.sin(t / 700 + m.p)) * .5 * vis).toFixed(3)})`;
    oc.beginPath(); oc.arc(m.x, m.y, m.r, 0, 7); oc.fill();
  }
}
(function ovLoop(t) { if (!document.hidden) drawOv(t); requestAnimationFrame(ovLoop); })(0);

/* =================== scroll: scene + nav =================== */
const secs = [...document.querySelectorAll('[data-scene]')];
const railLinks = [...document.querySelectorAll('.rail a')], topLinks = [...document.querySelectorAll('.topnav a')], railPlane = $('#railPlane');
const islesEl = document.querySelector('#isles'), panels = [...document.querySelectorAll('.ipanel')], cue = document.querySelector('#scrollcue'), cueTo = document.querySelector('#cueTo');
function isleTop(k) { return islesEl.offsetTop + (k + .5) * innerHeight; }
function onScroll() {
  const inIsles = islesEl.getBoundingClientRect().top < innerHeight * .5;
  if (!room) { targetKey = inIsles ? 'isles' : 'hero'; document.body.dataset.sc = targetKey; }
  if (targetKey !== 'hero') bubbleEl.classList.remove('on');
  isleP = Math.max(0, Math.min(3, (scrollY - islesEl.offsetTop - innerHeight * .5) / innerHeight));
  const cur = Math.round(isleP);
  panels.forEach((p, i) => p.classList.toggle('on', inIsles && i === cur && Math.abs(isleP - cur) < .32));
  cue.style.opacity = inIsles && cur < 3 ? 1 : 0;
  if (cur < 3) cueTo.textContent = NEXT_STOP[cur + 1];
  document.body.classList.toggle('panelon', panels.some(p => p.classList.contains('on')));
  const c = inIsles ? cur + 1 : 0;
  railLinks.forEach((a, i) => a.classList.toggle('on', i === c));
  const on = railLinks[c]; railPlane.style.top = (on.offsetTop + on.offsetHeight / 2 - 8) + 'px';
  topLinks.forEach((a, i) => a.classList.toggle('on', i === c));
}
document.querySelectorAll('[data-k]').forEach(a => a.addEventListener('click', e => { const k = +a.dataset.k; e.preventDefault(); scrollTo({ top: k < 0 ? 0 : isleTop(k), behavior: reduce ? 'auto' : 'smooth' }); }));
const NEXT_STOP = ['who I am', 'my work', 'my goals', 'what\'s next'];
const isignsEl = document.querySelector('#isigns'), transEl = document.querySelector('#transit');
const ISIGNS = ISL_NAMES.map(n => { const el = document.createElement('div'); el.className = 'isign'; el.innerHTML = `<small>${esc(n[0])}</small><b>${esc(n[1])}</b>`; isignsEl.appendChild(el); return el; });
/* =================== the 3D halls: museum rotunda and garden gallery =================== */
let hallKind = 0, hovK = -1;
const hov = new Float32Array(24), ITEMS = new Float32Array(96), SLOTS = new Array(24).fill(null);
const hsignsEl = $('#hsigns'), HSIGNS = new Array(24).fill(null);
function hallRoom() { return (room === 'museum' || room === 'gallery') && !listMode; }
function room3D() { return room === 'town' || hallRoom(); }
function buildHall() {
  SLOTS.fill(null); ITEMS.fill(0); hov.fill(0); hovK = -1;
  for (let k = 0; k < 24; k++) { ITEMS[k * 4] = -1; ITEMS[k * 4 + 2] = -1; }
  if (hallKind === 0) {
    MUSEUM.forEach((m, k) => { SLOTS[k] = { kind: 'case', m }; ITEMS[k * 4] = m.shape; ITEMS[k * 4 + 2] = m.cell; ITEMS[k * 4 + 3] = m.g; });
    SLOTS[23] = { kind: 'reserved' }; ITEMS[23 * 4 + 3] = 0;
  } else GARDEN.forEach(g => { SLOTS[g.slot] = { kind: 'goal', g }; ITEMS[g.slot * 4] = 15; ITEMS[g.slot * 4 + 2] = g.cell; });
  hsignsEl.innerHTML = ''; HSIGNS.fill(null);
  SLOTS.forEach((s, k) => {
    if (!s) return; const el = document.createElement('button'); el.type = 'button'; el.className = 'hsign';
    const kick = s.kind === 'case' ? s.m.c.cat : s.kind === 'goal' ? 'Self-portrait · ' + GOALS[s.g.i].y : 'Coming soon';
    const title = s.kind === 'case' ? s.m.c.t : s.kind === 'goal' ? GOALS[s.g.i].t : 'Reserved for what\'s next';
    el.innerHTML = `<small>${esc(kick)}</small><b>${esc(title)}</b>`;
    if (s.kind === 'reserved') el.disabled = true; else el.addEventListener('click', () => openSlot(k));
    el.addEventListener('mouseenter', () => { hovK = k; }); el.addEventListener('mouseleave', () => { if (hovK === k) hovK = -1; });
    el.addEventListener('focus', () => { hovK = k; });
    hsignsEl.appendChild(el); HSIGNS[k] = el;
  });
}
function slotPos(k, y) { const a = k * Math.PI * 2 / 24, R = hallKind ? 4.7 : 6.3; return [Math.sin(a) * R, y, -Math.cos(a) * R]; }
function openSlot(k) { const s = SLOTS[k]; if (!s || s.kind === 'reserved') return; if (s.kind === 'case') openCase(s.m.c); else openGoal(s.g.i); }
function pickSlot(x, y) {
  if (!cmNow || sceneKey !== 'hall') return -1;
  const H = innerHeight, ux = (x - innerWidth / 2) / H, uy = -(y - H / 2) / H;
  const r = [cmNow[0], cmNow[1], cmNow[2]], u = [cmNow[3], cmNow[4], cmNow[5]], f = [-cmNow[6], -cmNow[7], -cmNow[8]];
  const d = norm(add(add(mul(r, ux), mul(u, uy)), mul(f, Fnow)));
  const R = hallKind ? 4.7 : 6.3, hz = Math.hypot(d[0], d[2]); if (hz < .05) return -1;
  const tt = R / hz, yy = camNow[1] + d[1] * tt; if (yy < 0 || yy > 2.3) return -1;
  let a = Math.atan2(d[0], -d[2]); const st = Math.PI * 2 / 24; let k = Math.round(a / st); const off = Math.abs(a - k * st);
  k = ((k % 24) + 24) % 24; if (off > st * .42 || !SLOTS[k] || SLOTS[k].kind === 'reserved') return -1; return k;
}
function updateHall(hall) {
  const on = !!hall && sceneKey === 'hall' && hallRoom() && mist < .35;
  hsignsEl.classList.toggle('on', on); if (!on) return;
  HSIGNS.forEach((el, k) => {
    if (!el) return; const s = SLOTS[k], y = s.kind === 'goal' ? 2.22 : s.m && s.m.shape === 14 ? 2.08 : 1.96;
    const q = project(slotPos(k, y)); if (!q || q[0] < -160 || q[0] > innerWidth + 160) { el.style.visibility = 'hidden'; return; }
    const sc = Math.max(.62, Math.min(1.05, 5.4 / q[2])); el.style.visibility = 'visible'; el.style.zIndex = String(1000 - Math.round(q[2] * 10));
    el.style.transform = `translate(${q[0].toFixed(1)}px,${q[1].toFixed(1)}px) translate(-50%,-100%) scale(${sc.toFixed(3)})`;
  });
}
/* photos and paintings for the halls, packed into one texture */
let atlasTex = null;
const atlas = document.createElement('canvas'); atlas.width = 1200; atlas.height = 1200;
const actx = atlas.getContext('2d'); actx.fillStyle = '#e9e5de'; actx.fillRect(0, 0, 1200, 1200);
function upAtlas() { if (!gl) return; if (!atlasTex) atlasTex = gl.createTexture(); gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, atlasTex); try { gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, atlas); } catch (e) { console.warn(e); } gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE); gl.activeTexture(gl.TEXTURE0); }
function drawCell(img, cell) {
  const cw = 300, ch = 400, x = (cell % 4) * cw, y = Math.floor(cell / 4) * ch, s = Math.max(cw / img.width, ch / img.height), w = img.width * s, h = img.height * s;
  actx.save(); actx.beginPath(); actx.rect(x, y, cw, ch); actx.clip(); actx.drawImage(img, x + (cw - w) / 2, y + (ch - h) / 2, w, h); actx.restore(); upAtlas();
}
if (gl) {
  upAtlas();
  PHOTOS.forEach((src, i) => { const im = new Image(); im.onload = () => drawCell(im, i); im.src = src; });
  GOALS.forEach((g, i) => { const im = new Image(); im.onload = () => drawCell(im, 8 + i); im.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 250" width="400" height="500">${ART[g.art]}</svg>`); });
}

/* rooms: the town (3D), the museum and the gallery */
const ROOMS = { town: document.querySelector('#townUI'), museum: document.querySelector('#roomMuseum'), gallery: document.querySelector('#roomGallery'), hall: document.querySelector('#hallUI') };
let roomReturn = null;
const HALL_TXT = {
  museum: ['Summer · Toronto', 'The museum', 'A rotunda of things I\'ve made, places I\'ve worked and led, and a few honours. Drag to turn around; tap any piece to read its story.'],
  gallery: ['Autumn · the pavilion', 'Who I\'m becoming', 'Each portrait is a pencil sketch of who I am now. Hover to watch her fill with colour; tap to read the goal.']
};
function openRoom(k) {
  roomReturn = document.activeElement; room = k; document.body.classList.add('inroom');
  const is3D = (k === 'museum' || k === 'gallery') && gl && !document.body.classList.contains('nogl');
  listMode = !is3D;
  if (is3D) { hallKind = k === 'gallery' ? 1 : 0; buildHall(); const t = HALL_TXT[k]; $('#hallKick').textContent = t[0]; $('#hallTitle').textContent = t[1]; $('#hallText').textContent = t[2]; }
  Object.entries(ROOMS).forEach(([n, el]) => el.hidden = is3D ? n !== 'hall' : n !== k);
  document.body.dataset.sc = k === 'town' || is3D ? 'town' : 'none';
  if (k !== 'town' && !is3D) document.documentElement.style.overflow = 'hidden';
  const b = (is3D ? ROOMS.hall : ROOMS[k]).querySelector('[data-close]'); if (b) b.focus();
}
function showList() { if (!room) return; listMode = true; ROOMS.hall.hidden = true; ROOMS[room].hidden = false; document.documentElement.style.overflow = 'hidden'; const b = ROOMS[room].querySelector('[data-close]'); if (b) b.focus(); }
function closeRoom() {
  if (!room) return; Object.values(ROOMS).forEach(el => el.hidden = true); room = null; listMode = false; hovK = -1; document.body.classList.remove('inroom');
  document.documentElement.style.overflow = ''; signsEl.classList.remove('on'); hsignsEl.classList.remove('on'); onScroll(); if (roomReturn) roomReturn.focus();
}
$('#hallList').addEventListener('click', showList);
document.querySelectorAll('[data-room]').forEach(b => b.addEventListener('click', () => openRoom(b.dataset.room)));
document.querySelectorAll('[data-close]').forEach(b => b.addEventListener('click', closeRoom));
addEventListener('keydown', e => { if (e.key === 'Escape' && room && !modalOpen && lb.hidden) closeRoom(); });
addEventListener('scroll', onScroll, { passive: true }); addEventListener('resize', onScroll); onScroll();
