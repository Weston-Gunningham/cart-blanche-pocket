// Playing surfaces, drawn flat on the ground, and their measurements in dots. The game reads the same numbers from world.json.
import { Img, mix, lite, pnoise, rng, grain } from './px.mjs';
// w, h: size of the picture. hw, hl: half the width and length of the playing area. Everything is measured from the middle of the net, the ring, or the foul line.
export const COURT = {
  tennis: { w: 224, h: 464, hw: 68, hd: 88, hl: 176, box: 95, net: 13, post: 98 },
  pickle: { w: 176, h: 352, hw: 60, hd: 60, hl: 132, box: 42, net: 12, post: 70 },
  volley: { w: 224, h: 432, hw: 84, hd: 84, hl: 160, box: 0, net: 37, low: 22, post: 98 },
  hoops: { w: 224, h: 240, ringy: 40, arc: 100, corner: 92, key: 33, foul: 58, rim: 44, base: -22, half: 175, side: 104 },
  bowl: { w: 272, h: 304, lane: 64, half: 24, gutter: 8, foul: 296, head: 234, gap: 16 },
};
const LINE = '#efeee6';
function surface(w, h, seed) { const o = new Img(w, h), n = pnoise(seed, 64), q = rng(seed); return { o, n, q, fill(x0, y0, x1, y1, c, amt = 0.07) { for (let y = y0; y < y1; y++) for (let x = x0; x < x1; x++) { const v = (n(x, y, 16) - 0.5) * amt * 1.6 + (n(x, y, 4) - 0.5) * amt + (q() < 0.12 ? -0.035 : q() > 0.93 ? 0.05 : 0); o.set(x, y, lite(c, Math.round(v * 40) / 40)); } return this; }, line(x0, y0, x1, y1, c = LINE) { for (let y = y0; y < y1; y++) for (let x = x0; x < x1; x++) if (q() > 0.035) o.set(x, y, lite(c, -q() * 0.07)); return this; }, wear(cx, cy, rx, ry, c, k = 0.5) { for (let y = cy - ry; y <= cy + ry; y++) for (let x = cx - rx; x <= cx + rx; x++) { const d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2; if (d < 1 && q() < (1 - d) * k) o.set(x, y, mix(o.get(x, y), c, 0.3)); } return this; }, ring(cx, cy, r, a0, a1, c = LINE, t = 2) { for (let a = a0; a <= a1; a += 0.35 / r) for (let k = 0; k < t; k++) if (q() > 0.03) o.set(Math.round(cx + Math.cos(a) * (r - k)), Math.round(cy + Math.sin(a) * (r - k)), lite(c, -q() * 0.07)); return this; } }; }
function tennis() {
  const C = COURT.tennis, s = surface(C.w, C.h, 3), X = C.w / 2, Y = C.h / 2, L = (u0, v0, u1, v1) => s.line(X + u0, Y + v0, X + u1, Y + v1); s.fill(0, 0, C.w, C.h, '#5c8f64').fill(X - C.hd, Y - C.hl, X + C.hd, Y + C.hl, '#3f6e9c');
  for (const m of [-1, 1]) { s.wear(X, Y + m * (C.hl + 6), 44, 16, '#b8c8b8').wear(X, Y + m * C.box, 26, 10, '#8fb0cc'); const v = m < 0 ? -C.hl : C.hl - 3; L(-C.hd, v, C.hd, v + 3); const b = m * C.box; L(-C.hw, b - 1, C.hw, b + 1); L(-1, m < 0 ? -C.hl : C.hl - 8, 1, m < 0 ? -C.hl + 8 : C.hl); }
  for (const u of [-C.hd, C.hd - 2, -C.hw, C.hw - 2]) L(u, -C.hl, u + 2, C.hl); L(-1, -C.box, 1, C.box); for (let x = 0; x < C.w; x++) for (const y of [0, C.h - 1]) s.o.set(x, y, '#4a7552'); for (let y = 0; y < C.h; y++) for (const x of [0, C.w - 1]) s.o.set(x, y, '#4a7552');
  for (let u = -C.post; u < C.post; u++) for (let j = 1; j < 7; j++) s.o.set(X + u, Y + j, lite(s.o.get(X + u, Y + j), -0.24 + j * 0.03)); return s.o;
}
function pickle() {
  const C = COURT.pickle, s = surface(C.w, C.h, 8), X = C.w / 2, Y = C.h / 2, L = (u0, v0, u1, v1) => s.line(X + u0, Y + v0, X + u1, Y + v1); s.fill(0, 0, C.w, C.h, '#47708c').fill(X - C.hw, Y - C.hl, X + C.hw, Y + C.hl, '#5a9a68').fill(X - C.hw, Y - C.box, X + C.hw, Y + C.box, '#c07a4e');
  for (const m of [-1, 1]) { s.wear(X, Y + m * C.hl, 36, 14, '#c8d8c8'); const v = m < 0 ? -C.hl : C.hl - 2; L(-C.hw, v, C.hw, v + 2); L(-C.hw, m * C.box - 1, C.hw, m * C.box + 1); L(-1, m < 0 ? -C.hl : C.box, 1, m < 0 ? -C.box : C.hl); } for (const u of [-C.hw, C.hw - 2]) L(u, -C.hl, u + 2, C.hl);
  for (let x = 0; x < C.w; x++) for (const y of [0, C.h - 1]) s.o.set(x, y, '#36566e'); for (let y = 0; y < C.h; y++) for (const x of [0, C.w - 1]) s.o.set(x, y, '#36566e'); for (let u = -C.post; u < C.post; u++) for (let j = 1; j < 6; j++) s.o.set(X + u, Y + j, lite(s.o.get(X + u, Y + j), -0.22 + j * 0.03)); return s.o;
}
function volley() {
  const C = COURT.volley, o = new Img(C.w, C.h), n = pnoise(19, 64), q = rng(19), X = C.w / 2, Y = C.h / 2, R = ['#cdae74', '#dcc088', '#e8cf9a', '#f0dcae', '#f8ebca'];
  for (let y = 0; y < C.h; y++) for (let x = 0; x < C.w; x++) { const e = Math.min(x, y, C.w - 1 - x, C.h - 1 - y); if (e < 2 + n(x, y, 8) * 7) continue; let v = n(x, y, 16) * 0.4 + n(x, y, 8) * 0.35 + n(x, y, 4) * 0.25; v = (v - 0.5) * 2 + 0.52 + (q() < 0.05 ? -0.2 : q() > 0.96 ? 0.22 : 0); o.set(x, y, R[Math.max(0, Math.min(4, Math.floor(v * 5)))]); }
  for (let i = 0; i < 150; i++) { const x = 14 + q() * (C.w - 28), y = 14 + q() * (C.h - 28); o.oval(x, y, 1.7, 2.3, (a, b) => lite(o.get(a, b), -0.13)).set(Math.round(x), Math.round(y + 3), '#fbf0d4'); }
  const B = '#3f7ca8'; for (const m of [-1, 1]) { o.rect(X - C.hw, Y + (m < 0 ? -C.hl : C.hl - 3), C.hw * 2, 3, B); for (let i = 0; i < C.hw * 2; i++) o.set(X - C.hw + i, Y + (m < 0 ? -C.hl + 3 : C.hl), lite('#c4a468', -0.05)); } for (const u of [-C.hw, C.hw - 3]) o.rect(X + u, Y - C.hl, 3, C.hl * 2, B);
  for (let u = -C.post; u < C.post; u++) for (let j = 2; j < 9; j++) if ((u + j) % 2) o.set(X + u, Y + j, lite(o.get(X + u, Y + j), -0.2)); return grain(o, 0.02);
}
function hoops() {
  const C = COURT.hoops, s = surface(C.w, C.h, 27), X = C.w / 2, Y = C.ringy, o = s.o; s.fill(0, 0, C.w, C.h, '#5d6270', 0.1); const b = Y + C.base, h = Y + C.half;
  s.fill(X - C.side, b, X + C.side, h, '#3d7f88', 0.12); for (let y = b; y < h; y++) for (let x = X - C.side; x < X + C.side; x++) { const d = Math.hypot(x - X, y - Y); if (d < C.arc && Math.abs(x - X) < C.corner) o.set(x, y, lite('#46659a', (s.n(x, y, 16) - 0.5) * 0.2 + (s.n(x, y, 4) - 0.5) * 0.1)); } s.fill(X - C.key, b, X + C.key, Y + C.foul, '#a8483e', 0.12);
  s.line(X - C.side, b, X + C.side, b + 2).line(X - C.side, b, X - C.side + 2, h).line(X + C.side - 2, b, X + C.side, h).line(X - C.side, h - 2, X + C.side, h).line(X - C.key, b, X - C.key + 2, Y + C.foul).line(X + C.key - 2, b, X + C.key, Y + C.foul).line(X - C.key, Y + C.foul - 2, X + C.key, Y + C.foul);
  const th = Math.asin(Math.sqrt(C.arc ** 2 - C.corner ** 2) / C.arc); s.ring(X, Y, C.arc, th, Math.PI - th).ring(X, Y + C.foul, 25, 0, Math.PI).ring(X, h, 25, Math.PI, Math.PI * 2).ring(X, Y, 17, 0, Math.PI, LINE, 1); for (let a = Math.PI; a < 6.28; a += 0.3) s.ring(X, Y + C.foul, 25, a, a + 0.15); const cy = Math.round(Y + Math.sqrt(C.arc ** 2 - C.corner ** 2)); s.line(X - C.corner, b, X - C.corner + 2, cy).line(X + C.corner - 2, b, X + C.corner, cy);
  for (let k = 0; k < 4; k++) for (const m of [-1, 1]) s.line(m < 0 ? X - C.key - 4 : X + C.key, Y + 6 + k * 13, m < 0 ? X - C.key : X + C.key + 4, Y + 8 + k * 13);
  for (let i = 0; i < 7; i++) { let x = s.q() * C.w, y = s.q() * C.h, a = s.q() * 6.28; for (let j = 0; j < 26; j++) { o.set(Math.round(x), Math.round(y), lite(o.get(Math.round(x), Math.round(y)).slice(0, 4), -0.32)); a += (s.q() - 0.5) * 0.9; x += Math.cos(a); y += Math.sin(a); if (x < 1 || y < 1 || x > C.w - 2 || y > C.h - 2) break; } } return o;
}
function lanes() {
  const C = COURT.bowl, o = new Img(C.w, C.h, '#2a2a48'), q = rng(44), n = pnoise(44, 64); const lane = (x0) => { o.rect(x0, 0, C.lane, C.h, '#3a3d50'); for (const g of [x0, x0 + C.lane - C.gutter]) for (let y = 0; y < C.foul; y++) for (let i = 0; i < C.gutter; i++) o.set(g + i, y, ['#1c1e2c', '#2c2f42', '#3a3f56', '#444a64', '#3e435a', '#343850', '#282b3e', '#1c1e2c'][i]);
    for (let i = 0; i < 48; i += 3) { const c = lite('#d8a868', (q() - 0.5) * 0.15), cut = 40 + q() * 60; for (let y = 0; y < C.h; y++) for (let k = 0; k < 3; k++) { const gl = Math.exp(-(((i + k - 17) / 9) ** 2)) * 0.2 * (0.6 + 0.4 * Math.sin(y / 40)), far = y < 74 ? -0.05 : 0, seam = (y + ((cut * (i + 3)) | 0)) % 97 === 0 ? -0.14 : 0; o.set(x0 + 8 + i + k, y, lite(c, (k === 2 ? -0.07 : 0) + gl + far + seam + (n(i + k, y, 8) - 0.5) * 0.06)); } }
    for (let i = 0; i < 48; i++) for (let y = 0; y < 18; y++) o.set(x0 + 8 + i, y, lite('#141626', y * 0.004)); o.rect(x0 + 8, C.foul, 48, 2, '#2a2432'); const cx = x0 + 32; for (let k = -3; k <= 3; k++) { const x = cx + k * 6, y = 224 + Math.abs(k) * 5; o.set(x, y, '#6a3a24').hl(x - 1, x, y + 1, '#6a3a24').hl(x - 1, x + 1, y + 2, '#6a3a24').vl(x, y + 3, y + 5, '#6a3a24'); } for (const k of [-3, -2, -1, 1, 2, 3]) o.rect(cx + k * 6 - 1, 268, 2, 2, '#6a3a24');
    for (let r = 0; r < 4; r++) for (let i = 0; i <= r; i++) o.oval(cx + (i - r / 2) * 13.9 - 0.5, C.foul - C.head - r * 12, 1.6, 1.2, '#8a6240'); };
  lane(0); lane(64); lane(144); lane(208); for (let y = 0; y < C.h; y++) for (let i = 0; i < 16; i++) o.set(128 + i, y, lite('#4a3f78', i < 2 || i > 13 ? -0.35 : i < 5 ? 0.12 : 0)); o.rect(134, 24, 4, 270, '#6fd8f0').vl(133, 24, 293, '#3a6a98').vl(138, 24, 293, '#3a6a98'); return o;
}
export function packCourts() { // one sheet, side by side
  const P = { tennis: tennis(), pickle: pickle(), volley: volley(), hoops: hoops(), bowl: lanes() }, table = {}; const sheet = new Img(1024, 548); const put = (n, x, y) => { const q = P[n]; if (x + q.w > sheet.w || y + q.h > sheet.h) throw new Error(n + ' is off the sheet'); for (const [k, r] of Object.entries(table)) if (x < r[0] + r[2] && r[0] < x + q.w && y < r[1] + r[3] && r[1] < y + q.h) throw new Error(n + ' covers ' + k); sheet.blit(q, x, y); table[n] = [x, y, q.w, q.h]; }; put('tennis', 0, 0); put('volley', 226, 0); put('pickle', 452, 0); put('bowl', 630, 0); put('hoops', 630, 306); return { sheet, table, P };
}
