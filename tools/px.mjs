// Tiny pixel-art kit: draw into RGBA buffers and save PNGs. No dependencies.
import zlib from 'node:zlib'; import fs from 'node:fs';
export const hex = (h) => { if (Array.isArray(h)) return h; const n = parseInt(h.slice(1), 16); return [(n >> 16) & 255, (n >> 8) & 255, n & 255, 255]; };
export const mix = (a, b, t) => { a = hex(a); b = hex(b); return [0, 1, 2].map((i) => Math.round(a[i] + (b[i] - a[i]) * t)).concat(255); };
export const rng = (a) => () => { a |= 0; a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
export class Img {
  constructor(w, h, fill) { this.w = w; this.h = h; this.d = new Uint8Array(w * h * 4); if (fill) this.rect(0, 0, w, h, fill); }
  set(x, y, c) { x |= 0; y |= 0; if (x < 0 || y < 0 || x >= this.w || y >= this.h || !c) return this; c = hex(c); const i = (y * this.w + x) * 4; this.d[i] = c[0]; this.d[i + 1] = c[1]; this.d[i + 2] = c[2]; this.d[i + 3] = c[3] ?? 255; return this; }
  get(x, y) { if (x < 0 || y < 0 || x >= this.w || y >= this.h) return [0, 0, 0, 0]; const i = (y * this.w + x) * 4; return [...this.d.subarray(i, i + 4)]; }
  a(x, y) { return x < 0 || y < 0 || x >= this.w || y >= this.h ? 0 : this.d[(y * this.w + x) * 4 + 3]; }
  clear(x, y) { const i = (y * this.w + x) * 4; this.d.fill(0, i, i + 4); return this; }
  rect(x, y, w, h, c) { c = hex(c); for (let j = y; j < y + h; j++) for (let i = x; i < x + w; i++) this.set(i, j, c); return this; }
  box(x, y, w, h, c) { return this.rect(x, y, w, 1, c).rect(x, y + h - 1, w, 1, c).rect(x, y, 1, h, c).rect(x + w - 1, y, 1, h, c); }
  hl(x0, x1, y, c) { for (let x = Math.min(x0, x1); x <= Math.max(x0, x1); x++) this.set(x, y, c); return this; }
  vl(x, y0, y1, c) { for (let y = Math.min(y0, y1); y <= Math.max(y0, y1); y++) this.set(x, y, c); return this; }
  line(x0, y0, x1, y1, c, w = 1) { x0 |= 0; y0 |= 0; x1 |= 0; y1 |= 0; const dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1; let e = dx + dy; for (;;) { if (w === 1) this.set(x0, y0, c); else this.rect(x0 - (w >> 1), y0 - (w >> 1), w, w, c); if (x0 === x1 && y0 === y1) break; const e2 = 2 * e; if (e2 >= dy) { e += dy; x0 += sx; } if (e2 <= dx) { e += dx; y0 += sy; } } return this; }
  // ellipse centred on (cx, cy); half-pixel centres allowed
  oval(cx, cy, rx, ry, c) { for (let y = Math.floor(cy - ry); y <= cy + ry + 1; y++) for (let x = Math.floor(cx - rx); x <= cx + rx + 1; x++) { const a = (x - cx) / rx, b = (y - cy) / ry; if (a * a + b * b <= 1.02) this.set(x, y, typeof c === 'function' ? c(x, y, a, b) : c); } return this; }
  poly(p, c) { let y0 = 1e9, y1 = -1e9; for (const q of p) { y0 = Math.min(y0, q[1]); y1 = Math.max(y1, q[1]); } for (let y = Math.floor(y0); y <= y1; y++) { const xs = []; for (let i = 0; i < p.length; i++) { const [ax, ay] = p[i], [bx, by] = p[(i + 1) % p.length], yy = y + 0.5; if ((ay <= yy) !== (by <= yy)) xs.push(ax + ((yy - ay) / (by - ay)) * (bx - ax)); } xs.sort((a, b) => a - b); for (let i = 0; i + 1 < xs.length; i += 2) for (let x = Math.ceil(xs[i] - 0.5); x <= xs[i + 1] - 0.5; x++) this.set(x, y, typeof c === 'function' ? c(x, y) : c); } return this; }
  blit(o, x, y, { flip = false, flipY = false, sx = 0, sy = 0, w = o.w, h = o.h } = {}) { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) { const q = ((sy + (flipY ? h - 1 - j : j)) * o.w + sx + (flip ? w - 1 - i : i)) * 4; if (o.d[q + 3]) this.set(x + i, y + j, [o.d[q], o.d[q + 1], o.d[q + 2], o.d[q + 3]]); } return this; }
  // outline every opaque shape with one colour (4-neighbour)
  outline(c, diag = false) { const m = []; for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) if (!this.a(x, y) && (this.a(x - 1, y) || this.a(x + 1, y) || this.a(x, y - 1) || this.a(x, y + 1) || (diag && (this.a(x - 1, y - 1) || this.a(x + 1, y - 1) || this.a(x - 1, y + 1) || this.a(x + 1, y + 1))))) m.push([x, y]); for (const [x, y] of m) this.set(x, y, c); return this; }
  swap(from, to) { from = hex(from); to = hex(to); for (let i = 0; i < this.d.length; i += 4) if (this.d[i + 3] && this.d[i] === from[0] && this.d[i + 1] === from[1] && this.d[i + 2] === from[2]) { this.d[i] = to[0]; this.d[i + 1] = to[1]; this.d[i + 2] = to[2]; } return this; }
  map(rows, pal, ox = 0, oy = 0) { rows.forEach((r, y) => { for (let x = 0; x < r.length; x++) { const c = pal[r[x]]; if (c) this.set(ox + x, oy + y, c); } }); return this; }
  dither(x, y, w, h, c, k = 2) { for (let j = y; j < y + h; j++) for (let i = x; i < x + w; i++) if (this.a(i, j) && (k === 2 ? (i + j) % 2 === 0 : (i % 2 === 0 && j % 2 === 0))) this.set(i, j, c); return this; }
  copy() { const o = new Img(this.w, this.h); o.d.set(this.d); return o; }
  up(k, bg) { const o = new Img(this.w * k, this.h * k, bg); for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) { const q = ((((y / k) | 0) * this.w + ((x / k) | 0)) * 4); if (this.d[q + 3]) { const p = (y * o.w + x) * 4; o.d.set(this.d.subarray(q, q + 4), p); } } return o; }
  save(f) { fs.writeFileSync(f, png(this)); return this; }
}
export const spr = (rows, pal) => new Img(Math.max(...rows.map((r) => r.length)), rows.length).map(rows, pal);
const T = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
const crc = (b) => { let c = 0xffffffff; for (const v of b) c = T[(c ^ v) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
function png(o) {
  const ch = (t, d) => { const b = Buffer.alloc(12 + d.length); b.writeUInt32BE(d.length, 0); b.write(t, 4, 'latin1'); Buffer.from(d).copy(b, 8); b.writeUInt32BE(crc(b.subarray(4, 8 + d.length)), 8 + d.length); return b; };
  const h = Buffer.alloc(13); h.writeUInt32BE(o.w, 0); h.writeUInt32BE(o.h, 4); h[8] = 8; h[9] = 6; const raw = Buffer.alloc((o.w * 4 + 1) * o.h);
  for (let y = 0; y < o.h; y++) Buffer.from(o.d.buffer, y * o.w * 4, o.w * 4).copy(raw, y * (o.w * 4 + 1) + 1);
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), ch('IHDR', h), ch('IDAT', zlib.deflateSync(raw, { level: 9 })), ch('IEND', Buffer.alloc(0))]);
}
// ---- light and texture, added on top of the flat drawings
const INKY = [26, 28, 44], inky = (c) => c[0] === INKY[0] && c[1] === INKY[1] && c[2] === INKY[2];
const hash = (x, y, s = 0) => { let h = (x * 374761393 + y * 668265263 + s * 1274126177) | 0; h = Math.imul(h ^ (h >>> 13), 1274126177); return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
export const lite = (c, k) => { const q = hex(c); return [0, 1, 2].map((i) => Math.max(0, Math.min(255, Math.round(k > 0 ? q[i] + (255 - q[i]) * k : q[i] * (1 + k))))).concat(q[3] ?? 255); };
// Smooth noise that repeats every P dots, so patches join without a seam. f(x, y, cell)
export const pnoise = (seed, P = 64) => { const r = rng(seed), g = Array.from({ length: 8192 }, r); return (x, y, c) => { const n = P / c, X = x / c, Y = y / c, a = Math.floor(X), b = Math.floor(Y), f = X - a, h = Y - b, s = f * f * (3 - 2 * f), t = h * h * (3 - 2 * h), v = (i, j) => g[((((j % n) + n) % n) * n + (((i % n) + n) % n) + c * 97) & 8191]; return (v(a, b) * (1 - s) + v(a + 1, b) * s) * (1 - t) + (v(a, b + 1) * (1 - s) + v(a + 1, b + 1) * s) * t; }; };
// Three-step speckle, so flat fills look like a material and the picture still squeezes well.
export function grain(o, amt = 0.05, seed = 1) { for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) { const i = (y * o.w + x) * 4; if (o.d[i + 3] < 255) continue; const v = hash(x, y, seed), k = v < 0.22 ? -amt : v > 0.8 ? amt : 0; if (k) for (let j = 0; j < 3; j++) o.d[i + j] = Math.max(0, Math.min(255, o.d[i + j] * (1 + k) + (k > 0 ? 3 : 0))); } return o; }
// Rounds every shape: the side towards the top left catches the light, the other side falls into shade.
export function relight(o, { k = 0.2, r = 5, speck = 0.045, foot = 0.1, seed = 3 } = {}) {
  const { w, h } = o, D = new Float32Array(w * h).fill(99), at = (x, y) => (x < 0 || y < 0 || x >= w || y >= h ? 0 : D[y * w + x]), px = (i) => o.d.subarray(i * 4, i * 4 + 4);
  for (let i = 0; i < w * h; i++) { const c = px(i); if (c[3] < 255 || inky(c)) D[i] = 0; }
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const i = y * w + x; if (D[i]) D[i] = Math.min(D[i], at(x - 1, y) + 1, at(x, y - 1) + 1, at(x - 1, y - 1) + 1.4, at(x + 1, y - 1) + 1.4); }
  for (let y = h - 1; y >= 0; y--) for (let x = w - 1; x >= 0; x--) { const i = y * w + x; if (D[i]) D[i] = Math.min(D[i], at(x + 1, y) + 1, at(x, y + 1) + 1, at(x + 1, y + 1) + 1.4, at(x - 1, y + 1) + 1.4); }
  const H = D.map((v) => Math.sqrt(Math.min(v, r) / r)), q = (x, y) => (x < 0 || y < 0 || x >= w || y >= h ? 0 : H[y * w + x]); let y0 = h, y1 = 0; for (let i = 0; i < w * h; i++) if (D[i]) { const y = (i / w) | 0; y0 = Math.min(y0, y); y1 = Math.max(y1, y); }
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const i = y * w + x; if (!D[i]) continue; const gx = q(x + 1, y) - q(x - 1, y), gy = q(x, y + 1) - q(x, y - 1); let v = Math.max(-1, Math.min(1, gx * 0.9 + gy * 0.8)) * k; v += (0.35 - (y - y0) / Math.max(1, y1 - y0)) * foot; const n = hash(x, y, seed); v += n < 0.25 ? -speck : n > 0.8 ? speck : 0; v = Math.round(v * 28) / 28; const c = px(i); for (let j = 0; j < 3; j++) c[j] = Math.max(0, Math.min(255, v > 0 ? c[j] + (255 - c[j]) * v * 0.75 : c[j] * (1 + v))); }
  return o;
}
// Turns hard black lines into a deep shade of whatever they surround.
export function soften(o, k = 0.68) { const q = o.copy(), dark = [22, 20, 38]; for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) { const c = q.get(x, y); if (!c[3] || !inky(c)) continue; let n = 0; const s = [0, 0, 0]; for (const [dx, dy, m] of [[1, 0, 2], [-1, 0, 2], [0, 1, 2], [0, -1, 2], [1, 1, 1], [-1, 1, 1], [1, -1, 1], [-1, -1, 1]]) { const e = q.get(x + dx, y + dy); if (e[3] < 255 || inky(e)) continue; n += m; for (let j = 0; j < 3; j++) s[j] += e[j] * m; } if (n) o.set(x, y, [0, 1, 2].map((j) => Math.round((s[j] / n) * (1 - k) + dark[j] * k)).concat(c[3])); } return o; }
