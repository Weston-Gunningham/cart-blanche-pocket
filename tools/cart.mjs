// The cart, drawn from sixteen sides. It is a small model of boxes and wheels, looked at from above and turned a bit each time.
// Cells are 40x50, or 48x56 for the wider one two people share. Columns: right, then clockwise. Rows: behind the rider, in front of the rider, then both again with the wheels turned.
import { Img, lite } from './px.mjs'; import { P, person, paintKey, tone } from './people.mjs';
const ONE = { KW: 40, KH: 50, BASE: 40 }, TWO = { KW: 48, KH: 56, BASE: 46 }, TILT = 0.45, SEAT = [-3, 0, 9];
const RISE = Math.sqrt(1 - TILT * TILT);
const paint = [P.L, P.v, P.V], cream = ['#fff2d0', '#f0e2c0', '#c9b48a'], dark = ['#565f78', '#3b4058', '#2a2d44'], white = ['#ffffff', '#e4e8f4', '#b4bace'], tan = ['#c98a5a', '#a86a42', '#7d4a2c'], steel = [P.w, P.W, P.g];
// [x0,x1, y0,y1, z0,z1, colours, group, slope]: x forward, y to the right, z up. Slope lowers the top towards the front.
const one = [
  [-12, 13, -8, 8, 3, 6, dark, 1], [-13, -5, -10, 10, 5, 11, paint, 2], [5, 14, -10, 10, 5, 14, paint, 3, 4.5], [-5, 6, -10, 10, 4, 7, paint, 2], [14, 15.4, -9.5, 9.5, 4, 6.5, white, 4], [-14.2, -13, -9.5, 9.5, 4, 6.5, white, 4],
  [-7, 0, -8.5, 8.5, 7, 11, cream, 5], [-8, -6, -8.5, 8.5, 11, 18, cream, 5], [-13, -9, -4, 4, 11, 20, tan, 6], [4.4, 6, -6, -1, 14, 16.4, dark, 7],
  [-12, 6, -11, 11, 31, 32.2, paint, 9], [-12, 6, -11, 11, 32.2, 34, white, 9],
];
// Three wider on each side, a higher roof, and a low basket instead of the bag, so two heads show from everywhere.
const two = [
  [-12, 13, -11, 11, 3, 6, dark, 1], [-13, -5, -13, 13, 5, 11, paint, 2], [5, 14, -13, 13, 5, 13, paint, 3, 4], [-5, 6, -13, 13, 4, 7, paint, 2], [14, 15.4, -12.5, 12.5, 4, 6.5, white, 4], [-14.2, -13, -12.5, 12.5, 4, 6.5, white, 4],
  [-7, 0, -11.5, 11.5, 7, 11, cream, 5], [-8, -6.6, -11.5, 11.5, 11, 16, cream, 5], [-12.6, -9, -6, 6, 11, 14, tan, 6], [4.4, 6, -9, -4, 13, 15.4, dark, 7],
  [-12, 6, -14, 14, 34, 35.2, paint, 9], [-12, 6, -14, 14, 35.2, 37, white, 9],
];
const post = [[5.4, 9], [5.4, -9], [-10.4, 9], [-10.4, -9]], club = [[-11, -2.4, 26, 0], [-11, 0.4, 28, 1], [-11, 2.6, 25, 0]];
const lamps = [[14.1, 6.6, 9, '#ffe98a'], [14.1, -6.6, 9, '#ffe98a'], [-13.2, 7.6, 9, P.e], [-13.2, -7.6, 9, P.e]];
export function cartSheet(pair = false) {
  const { KW, KH, BASE } = pair ? TWO : ONE, boxes = pair ? two : one, wide = (Y) => Y + (pair ? 3 * Math.sign(Y) : 0), S = new Img(KW * 16, KH * 4);
  for (let q = 0; q < 16; q++) for (let f = 0; f < 2; f++) {
    const a = q * Math.PI / 8, c = Math.cos(a), s = Math.sin(a), up = f; const L = [0, 1].map(() => ({ z: new Float32Array(KW * KH).fill(-1e9), c: new Array(KW * KH).fill(null), g: new Int8Array(KW * KH) }));
    const deep = (X, Y, Z) => (X * s + Y * c) * RISE + Z * TILT, mine = deep(...SEAT.map((v, i) => (i === 2 ? 15 : v)));
    const dot = (X, Y, Z, col, g, lift = up) => {
      const sx = Math.round(KW / 2 - 0.5 + X * c - Y * s), sy = Math.round(BASE + (X * s + Y * c) * TILT - (Z + lift)); if (sx < 0 || sy < 0 || sx >= KW || sy >= KH) return; const d = deep(X, Y, Z), l = L[g === 9 || d >= mine ? 1 : 0], i = sy * KW + sx; if (d > l.z[i]) { l.z[i] = d; l.c[i] = col; l.g[i] = g; }
    };
    const low = (set, Z) => (Array.isArray(set) && set[2] === 254 ? set : lite(set, -0.16 * Math.max(0, 1 - Z / 12))); const lit = (nx, ny, set) => { const gx = nx * c - ny * s, gy = nx * s + ny * c, v = -gx * 0.55 + gy * 0.5; return v > 0.15 ? set[1] : set[2]; };
    const H = 0.45;
    for (const [x0, x1, y0, y1, z0, z1, set, g, slope] of boxes) {
      const top = (X) => z1 - (slope ? slope * Math.max(0, (X - x0) / (x1 - x0)) ** 1.4 : 0);
      for (let X = x0; X <= x1; X += H) for (let Y = y0; Y <= y1; Y += H) dot(X, Y, top(X), set[0], g);
      for (let X = x0; X <= x1; X += H) for (let Z = z0; Z <= top(X); Z += H) { dot(X, y0, Z, low(lit(0, -1, set), Z), g); dot(X, y1, Z, low(lit(0, 1, set), Z), g); }
      for (let Y = y0; Y <= y1; Y += H) for (const [X, n] of [[x0, -1], [x1, 1]]) for (let Z = z0; Z <= top(X); Z += H) dot(X, Y, Z, low(lit(n, 0, set), Z), g);
    }
    for (const [X, Y, Z, col] of lamps) for (let i = -1; i <= 1; i += 0.5) for (let j = -1; j <= 1; j += 0.5) dot(X, wide(Y) + i, Z + j, col, 8);
    for (const [X, Y] of post) for (let Z = 9; Z < (pair ? 34 : 31); Z += H) for (const o of [0, 0.7]) dot(X, wide(Y) + o * Math.sign(-Y), Z, o ? P.W : P.g, 10);
    if (!pair) for (const [X, Y, Z, k] of club) { for (let z = 19; z < Z; z += H) dot(X, Y, z, P.g, 6); for (let i = -1; i <= 1; i += 0.5) for (let j = 0; j <= 1.5; j += 0.5) dot(X, Y + i, Z + j, k ? P.W : P.w, 6); }
    // wheels stay on the ground while the body bounces
    for (const X of [9, -8.6]) for (const Y of [wide(9.6), wide(-9.6)]) for (let r = 0; r <= 4.3; r += 0.4) for (let t = 0; t < 6.283; t += 0.12) for (let w = -1.4; w <= 1.4; w += 0.4) {
      if (r < 3.8 && Math.abs(w) < 1.2) continue; const spoke = r > 1.4 && r < 2.9 && Math.abs(Math.sin(t * 1.5 + f * 1.2)) < 0.3; dot(X + Math.cos(t) * r, Y + w, 4.3 + Math.sin(t) * r, r > 3 ? '#2a2d44' : r < 1.5 || spoke ? P.W : '#565f78', 11, 0);
    }
    L.forEach((l, k) => {
      const o = new Img(KW, KH); for (let i = 0; i < KW * KH; i++) if (l.c[i]) o.set(i % KW, (i / KW) | 0, l.c[i]);
      // a dark line round the outside, and wherever one part stands well in front of another
      const e = o.copy(); const at = (x, y) => (x < 0 || y < 0 || x >= KW || y >= KH ? null : l.c[y * KW + x]);
      for (let y = 0; y < KH; y++) for (let x = 0; x < KW; x++) { const i = y * KW + x; let edge = false; for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const n = at(x + dx, y + dy), j = (y + dy) * KW + x + dx; if (!l.c[i]) { if (n) edge = true; } else if (n && l.g[i] !== l.g[j] && l.z[j] - l.z[i] > 1.1 && l.g[i] !== 9) edge = true; } if (edge) e.set(x, y, P.K); }
      S.blit(tone(e, { light: false, line: 0.72 }), q * KW, (f * 2 + k) * KH);
    });
  }
  return S;
}
// A whole cart with somebody in it, the way the game puts it together.
export function rider(people, carts, q, f, look, pt) {
  const { KW, KH, BASE } = ONE, a = q * Math.PI / 8, c = Math.cos(a), s = Math.sin(a), d = Math.abs(s) > 0.5 ? (s > 0 ? 0 : 1) : 2, o = new Img(KW, KH), at = (r) => o.blit(carts, 0, 0, { sx: q * KW, sy: r * KH, w: KW, h: KH });
  at(f * 2); o.blit(person(people, { ...look, dir: d }), Math.round(KW / 2 - 8 + SEAT[0] * c), Math.round(BASE + SEAT[0] * s * TILT - SEAT[2] - 18) - f, { h: 18, flip: d === 2 && c > 0 }); at(f * 2 + 1); pt.forEach((x, i) => paintKey(o, 11 + i, x)); return o;
}
