// Every 16x16 map tile. T.id('name') gives the index the map stores; frames of an animated tile sit side by side.
import { Img, rng, mix, hex } from './px.mjs';
const K = '#1a1c2c', N = 1, E = 2, S = 4, W = 8;
export const THEMES = ['meadow', 'snack', 'cove', 'dino', 'galaxy'];
export const TH = {
  meadow: { g: ['#9ad96a', '#7fc957', '#b4e884', '#5fae45'], path: ['#ecd9a0', '#d9bf7c', '#c2a15e'], felt: ['#3aa65a', '#42b264', '#2c8a4a'], cap: ['#e07a62', '#f29b82', '#b8523f'], face: ['#a8433a', '#7a2c2c'], rough: ['#2f8a3f', '#56b54a', '#1d6331'], flag: '#e2443b' },
  snack: { g: ['#fff0cf', '#ffe2ae', '#fff8e6', '#f2c98a'], path: ['#c98a5a', '#b57647', '#9a5f36'], felt: ['#e8638c', '#ef759b', '#c4436c'], cap: ['#fff6ea', '#ffffff', '#f0c8c8'], face: ['#e2443b', '#a3262e'], rough: ['#5cb84a', '#8ed868', '#378a3a'], flag: '#ffd23f' },
  cove: { g: ['#f6e3a8', '#ead08a', '#fdf2c8', '#d2b068'], path: ['#c69a62', '#b08450', '#8f673a'], felt: ['#2aa198', '#34b0a6', '#1c7d78'], cap: ['#d9a05b', '#efc07e', '#a8713a'], face: ['#8a5a2b', '#5f3a1a'], rough: ['#7fae4a', '#b0d068', '#557f34'], flag: '#4aa3e0' },
  dino: { g: ['#e0b070', '#d09c5a', '#eec48a', '#b07c40'], path: ['#f2dcae', '#dfc48c', '#c0a068'], felt: ['#7f9a3a', '#8ca846', '#637c28'], cap: ['#cfc4a8', '#e8e0c8', '#a0967c'], face: ['#80765e', '#585040'], rough: ['#4f7f35', '#7fae4c', '#365c26'], flag: '#ff8a3d' },
  galaxy: { g: ['#2a2350', '#241d47', '#352c63', '#443a7c'], path: ['#4a4080', '#40376f', '#6a5cb0'], felt: ['#4a37b0', '#5541c0', '#36278a'], cap: ['#1b1640', '#57e6ff', '#120e2c'], face: ['#d83fc0', '#7a1f78'], rough: ['#2a7fae', '#57e6ff', '#1d4a7a'], flag: '#57ffb0' },
};
export class Tiles {
  constructor() { this.list = [new Img(16, 16)]; this.names = { none: 0 }; }
  add(name, ...f) { this.names[name] = this.list.length; this.list.push(...f); return this.names[name]; }
  id(n) { const v = this.names[n]; if (v === undefined) throw new Error('no tile ' + n); return v; }
  sheet(cols = 32) { const o = new Img(cols * 16, Math.ceil(this.list.length / cols) * 16); this.list.forEach((t, i) => o.blit(t, (i % cols) * 16, ((i / cols) | 0) * 16)); return o; }
}
const inside = (x, y, m, r, ins) => {
  const l = m & W ? -9 : ins, R = m & E ? 25 : 15 - ins, t = m & N ? -9 : ins, b = m & S ? 25 : 15 - ins; if (x < l || x > R || y < t || y > b) return false;
  const cx = x < 8 ? l + r : R - r, cy = y < 8 ? t + r : b - r, ox = x < 8 ? !(m & W) && x < cx : !(m & E) && x > cx, oy = y < 8 ? !(m & N) && y < cy : !(m & S) && y > cy;
  return !(ox && oy && Math.hypot(x - cx, y - cy) > r + 0.3);
};
export function patch(m, col, { edge, edge2, r = 5, ins = 1 } = {}) {
  const o = new Img(16, 16); for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) if (inside(x, y, m, r, ins)) { const near = (d) => !inside(x - d, y, m, r, ins) || !inside(x + d, y, m, r, ins) || !inside(x, y - d, m, r, ins) || !inside(x, y + d, m, r, ins); o.set(x, y, edge && near(1) ? edge : edge2 && near(2) ? edge2 : col(x, y)); } return o;
}
const FR = [0, 1, 2, 3], M16 = [...Array(16).keys()];
export function buildTiles() {
  const T = new Tiles();
  for (const t of THEMES) {
    const c = TH[t], R = rng(t.length * 97 + t.charCodeAt(0));
    // ---- ground
    const base = (v) => {
      const o = new Img(16, 16, c.g[0]);
      if (t === 'snack') { for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const a = x < 8, b = y < 8; o.set(x, y, a && b ? c.g[1] : a || b ? mix(c.g[0], c.g[1], 0.5) : c.g[0]); } }
      if (t === 'galaxy') { const st = [[2, 3], [11, 6], [6, 12], [13, 13]]; if (v > 0) st.slice(0, v).forEach(([x, y], i) => o.set(x, y, ['#57e6ff', '#ff7ae0', '#ffe14d', '#57ffb0'][(i + v) % 4])); if (v === 3) { o.line(3, 9, 5, 7, '#d83fc0').line(5, 7, 7, 9, '#d83fc0').line(7, 9, 9, 7, '#d83fc0'); } if (v === 2) o.oval(10, 10, 2.4, 2.4, '#57e6ff').oval(10, 10, 1.3, 1.3, c.g[0]); return o; }
      const tuft = (x, y) => (t === 'cove' ? o.hl(x, x + 2, y, c.g[1]).hl(x + 3, x + 4, y + 1, c.g[1]) : t === 'dino' ? o.set(x, y, c.g[1]).hl(x + 1, x + 2, y + 1, c.g[1]).set(x + 3, y, c.g[1]) : o.set(x, y, c.g[1]).set(x + 1, y + 1, c.g[1]).set(x + 2, y, c.g[1]));
      if (t !== 'snack') { [[[2, 3], [10, 11]], [[5, 6], [11, 2], [1, 12]], [[3, 10], [9, 4]], [[1, 2], [12, 13]]][v].forEach(([x, y]) => tuft(x, y)); }
      if (t === 'meadow' && v === 2) o.map(['.k.k.', 'k.k.k', '.kjk.', '..k..'], { k: c.g[3], j: c.g[3] }, 8, 9);
      if (v === 3) {
        if (t === 'meadow') { for (const [x, y, k] of [[3, 4, '#ffffff'], [10, 9, '#ffe14d']]) o.set(x, y - 1, k).set(x - 1, y, k).set(x + 1, y, k).set(x, y + 1, k).set(x, y, k === '#ffffff' ? '#ffd23f' : '#ff8a3d').set(x, y + 2, c.g[3]); }
        if (t === 'snack') { o.rect(4, 5, 3, 2, '#d99a5a').hl(4, 6, 7, '#b5733a').rect(10, 11, 2, 2, '#d99a5a').set(12, 4, '#c98a5a'); }
        if (t === 'cove') o.map(['.kk.', 'kwpk', 'kpwk', '.kk.'], { k: '#d98a7a', w: '#fff0e6', p: '#ffc2b0' }, 6, 7);
        if (t === 'dino') o.line(3, 4, 7, 7, c.g[3]).line(7, 7, 6, 11, c.g[3]).line(7, 7, 12, 6, c.g[3]).line(12, 6, 13, 9, c.g[3]);
      }
      return o;
    };
    T.add(`${t}.g`, base(0), base(1), base(2), base(3));
    // ---- tall rough: blades, solid look
    { const o = new Img(16, 16, c.rough[2]); for (const [bx, by] of [[0, 0], [8, 0], [4, 8], [12, 8], [-4, 8]]) { o.poly([[bx + 1, by + 9], [bx, by + 2], [bx + 3, by + 6], [bx + 4, by], [bx + 5, by + 6], [bx + 8, by + 2], [bx + 7, by + 9]], c.rough[0]); o.vl(bx + 4, by + 1, by + 5, c.rough[1]).set(bx + 1, by + 4, c.rough[1]).set(bx + 6, by + 5, c.rough[1]); }
      if (t === 'galaxy') o.set(4, 1, '#ffffff').set(12, 1, '#ffffff').set(8, 9, '#ffffff'); if (t === 'snack') o.set(3, 3, '#c8f088').set(11, 11, '#c8f088').set(12, 3, '#c8f088'); T.add(`${t}.rough`, o);
      const f = new Img(16, 16); f.blit(o, 0, 9, { sy: 9, h: 7 }); for (let x = 0; x < 16; x++) if ((x * 5) % 7 > 2) f.set(x, 8, c.rough[1]); T.add(`${t}.roughtop`, f); }
    // ---- path, 16 joins
    T.add(`${t}.path`, ...M16.map((m) => patch(m, (x, y) => { const h = (x * 7 + y * 13 + m * 5) % 23; return h === 0 ? c.path[1] : c.path[0]; }, { edge: c.path[2], edge2: c.path[1], r: 5, ins: 0 })));
    // ---- felt
    const felt = (k, sh) => { const o = new Img(16, 16, c.felt[k]); for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) if ((x * 3 + y * 5 + k) % 16 === 0) o.set(x, y, c.felt[1 - k]); if (sh) o.rect(0, 0, 16, 3, c.felt[2]).dither(0, 3, 16, 1, c.felt[2]); return o; };
    T.add(`${t}.felt`, felt(0, 0), felt(1, 0), felt(0, 1), felt(1, 1));
    // ---- walls: a cap with a face on the south side
    const wall = (m) => {
      const o = new Img(16, 16), f = m & S ? 16 : 10; o.rect(0, 0, 16, 16, c.cap[0]);
      if (t === 'meadow') { for (let y = 0; y < f; y += 5) { o.hl(0, 15, y + 4, c.cap[2]); for (let x = (y % 10 ? 4 : 0); x < 16; x += 8) o.vl(x + 3, y, y + 3, c.cap[2]); } }
      if (t === 'snack') for (let y = 0; y < f; y++) for (let x = 0; x < 16; x++) if ((x + y) % 8 < 3) o.set(x, y, '#ff8aa0');
      if (t === 'cove') { if ((m & (E | W)) && !(m & (N | S))) o.hl(0, 15, 4, c.cap[2]); else if (m & (N | S) && !(m & (E | W))) o.vl(7, 0, f - 1, c.cap[2]); else o.hl(2, 13, 5, c.cap[2]); o.set(2, 2, c.cap[2]).set(13, 2, c.cap[2]); }
      if (t === 'dino') { o.line(4, 0, 6, 5, c.cap[2]).line(6, 5, 2, 9, c.cap[2]).line(6, 5, 12, 7, c.cap[2]).set(10, 2, c.cap[2]); }
      if (!(m & S)) { o.rect(0, f, 16, 6, c.face[0]); if (t === 'meadow') { o.hl(0, 15, f + 2, c.face[1]); for (const x of [3, 11]) o.vl(x, f, f + 1, c.face[1]); for (const x of [7, 15]) o.vl(x, f + 3, f + 5, c.face[1]); } if (t === 'cove') for (const x of [0, 5, 10, 15]) o.vl(x, f, 15, c.face[1]); if (t === 'dino') o.vl(4, f, f + 3, c.face[1]).vl(11, f + 2, 15, c.face[1]).hl(4, 11, f + 3, c.face[1]); if (t === 'snack') for (let x = 0; x < 16; x += 4) o.rect(x, f, 2, 6, '#ffffff'); if (t === 'galaxy') o.rect(0, f, 16, 6, '#3a1a5c').hl(0, 15, f + 2, c.face[0]).hl(0, 15, f + 3, c.face[1]); o.hl(0, 15, 15, K); }
      const ed = t === 'galaxy' ? c.cap[1] : c.cap[1]; if (!(m & N)) o.hl(0, 15, 0, K).hl(0, 15, 1, ed); if (!(m & W)) o.vl(0, 0, 15, K).vl(1, m & N ? 0 : 1, f - 1, ed); if (!(m & E)) o.vl(15, 0, 15, K).vl(14, m & N ? 0 : 1, f - 1, t === 'galaxy' ? ed : c.cap[2]); if (!(m & S)) o.hl(m & W ? 0 : 1, m & E ? 15 : 14, f - 1, t === 'galaxy' ? ed : c.cap[2]);
      return o;
    };
    T.add(`${t}.wall`, ...M16.map(wall));
    // ---- slanted corners, solid towards q=NW e=NE z=SW c=SE
    const slant = (k) => { const o = new Img(16, 16), sol = (x, y) => (k === 'q' ? x + y <= 15 : k === 'e' ? 15 - x + y <= 15 : k === 'z' ? x + 15 - y <= 15 : 30 - x - y <= 15), up = k === 'q' || k === 'e'; for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { if (sol(x, y)) o.set(x, y, c.cap[0]); else if (up && sol(x, y - 5)) o.set(x, y, c.face[(x >> 1) % 2 ? 0 : 0]); }
      for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) if (sol(x, y)) { const ex = k === 'q' || k === 'z' ? x + 1 : x - 1; if (!sol(ex, y) || !sol(x, up ? y + 1 : y - 1)) o.set(x, y, up ? (t === 'galaxy' ? c.cap[1] : c.cap[2]) : c.cap[1]); else if ((x * 5 + y * 3) % 17 === 0) o.set(x, y, c.cap[2]); } else if (up && o.a(x, y) && !sol(x, y - 4)) o.set(x, y, K); return o; };
    T.add(`${t}.slant`, slant('q'), slant('e'), slant('z'), slant('c'));
    // ---- ledges: roll off the low side only. order: down, left, right, up
    const ledge = (d) => { const o = new Img(16, 16); if (d === 0) o.rect(0, 7, 16, 2, c.felt[1]).hl(0, 15, 8, '#ffffff').rect(0, 9, 16, 6, c.face[0]).hl(0, 15, 9, c.face[1]).hl(0, 15, 15, K).dither(0, 12, 16, 3, c.face[1]); if (d === 1) o.vl(6, 0, 15, '#ffffff').rect(2, 0, 4, 16, c.face[0]).vl(1, 0, 15, K).dither(2, 0, 2, 16, c.face[1]); if (d === 2) o.vl(9, 0, 15, '#ffffff').rect(10, 0, 4, 16, c.face[0]).vl(14, 0, 15, K).dither(12, 0, 2, 16, c.face[1]); if (d === 3) o.hl(0, 15, 6, '#ffffff').rect(0, 4, 16, 2, c.face[0]).hl(0, 15, 3, K); return o; };
    T.add(`${t}.ledge`, ledge(0), ledge(1), ledge(2), ledge(3));
    // ---- crate / block, tee mat, cup
    { const o = new Img(16, 16); o.rect(0, 0, 16, 16, K).rect(1, 1, 14, 9, c.cap[0]).hl(1, 14, 1, c.cap[1]).rect(1, 11, 14, 4, c.face[0]).hl(1, 14, 10, c.face[1]); if (t === 'cove') o.line(2, 2, 13, 9, c.cap[2]).line(13, 2, 2, 9, c.cap[2]); else if (t === 'galaxy') o.box(2, 2, 12, 7, c.cap[1]).rect(6, 4, 4, 3, '#d83fc0'); else if (t === 'snack') o.dither(2, 2, 12, 7, '#ff8aa0').rect(6, 3, 4, 4, '#e2443b'); else if (t === 'meadow') { o.rect(1, 1, 14, 9, '#5cb84a').dither(1, 1, 14, 9, '#8ed868').rect(4, 3, 2, 2, '#ff9ec2').rect(10, 5, 2, 2, '#ffe14d').rect(1, 11, 14, 4, '#b5733a'); } else o.hl(3, 8, 5, c.cap[2]).vl(8, 3, 7, c.cap[2]); T.add(`${t}.block`, o); }
    { const o = new Img(16, 16); o.rect(1, 1, 14, 14, K).rect(2, 2, 12, 12, '#3b4058').dither(2, 2, 12, 12, '#4a5170').box(3, 3, 10, 10, '#7d859c'); T.add(`${t}.tee`, o); }
    { const o = new Img(16, 16); o.oval(7.5, 8, 7, 6, c.felt[2]).oval(7.5, 8, 6, 5, '#f8f8f0').oval(7.5, 8.4, 5.2, 4.2, K).oval(7.5, 9.6, 4, 2.4, '#0c0d16'); T.add(`${t}.cup`, o); }
    // ---- region edging: hedge-like solid filler
    { const o = new Img(16, 16, c.rough[2]); const D = t === 'galaxy' ? '#0c0a1e' : c.rough[2]; o.rect(0, 0, 16, 16, D); for (const [x, y] of [[3, 3], [11, 3], [7, 8], [15, 8], [-1, 8], [3, 13], [11, 13]]) o.oval(x, y, 4.6, 4.2, c.rough[0]).oval(x - 1, y - 1, 2.4, 1.8, c.rough[1]); T.add(`${t}.hedge`, o); }
  }
  // ---- shared hazards, drawn over felt. 16 joins each
  const wat = (a, b, d) => (f) => (x, y) => { const q = (x + (y >> 2) * 5 + f * 4) % 16; return y % 4 === 1 && q < 4 ? b : y % 4 === 3 && (q + 8) % 16 < 3 ? d : a; };
  const w1 = wat('#3f8fe0', '#8fd0ff', '#2f74c4'), lv = (f) => (x, y) => { const v = Math.sin((x + f * 4) * 0.8) + Math.sin((y - f * 4) * 0.9 + x * 0.3); return v > 1.1 ? '#fff0a0' : v > 0.3 ? '#ffb02e' : v > -0.9 ? '#ff6a1f' : '#d8371f'; };
  M16.forEach((m) => T.add(`water${m}`, ...FR.map((f) => patch(m, w1(f), { edge: '#f0f8ff', edge2: '#2f74c4' }))));
  M16.forEach((m) => T.add(`lava${m}`, ...FR.map((f) => patch(m, lv(f), { edge: '#5a1a1a', edge2: '#8f2a1c' }))));
  T.add('sand', ...M16.map((m) => patch(m, (x, y) => ((x * 5 + y * 7) % 11 === 0 ? '#d2ae64' : (x + y * 3) % 13 === 0 ? '#fdf2c8' : '#f0d998'), { edge: '#b8934c', edge2: '#fdf2c8' })));
  T.add('ice', ...M16.map((m) => patch(m, (x, y) => ((x + y) % 11 < 2 && (x * 3 + y) % 7 < 4 ? '#ffffff' : '#bfeaf8'), { edge: '#7fc4e0', edge2: '#e8fbff' })));
  T.add('tar', ...M16.map((m) => patch(m, (x, y) => ((x === 5 && y === 5) || (x === 6 && y === 4) || (x === 11 && y === 10) ? '#8a8fb0' : '#2a2438'), { edge: '#120f1c', edge2: '#3c3450' })));
  T.add('ketchup', ...M16.map((m) => patch(m, (x, y) => ((x === 5 && y === 5) || (x === 6 && y === 4) || (x === 11 && y === 10) ? '#ffb0a0' : '#d8302a'), { edge: '#8f1a1c', edge2: '#ee5a48' })));
  T.add('pit', ...M16.map((m) => patch(m, (x, y) => (y < 4 && !(m & N) ? '#2a2a44' : '#0c0d18'), { edge: '#3f4262', r: 4, ins: 0 })));
  T.add('space', ...M16.map((m) => patch(m, (x, y) => { const h = (x * 31 + y * 57 + m * 11) % 97; return h === 0 ? '#ffffff' : h === 5 ? '#57e6ff' : h === 9 ? '#ff7ae0' : '#0a0820'; }, { edge: '#57e6ff', edge2: '#1a1440', r: 4, ins: 0 })));
  // ---- directional tiles, order: up, right, down, left. Drawn once pointing up and turned.
  const turn = (o, k) => { const q = new Img(16, 16); for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const c = o.get(x, y); if (!c[3]) continue; const [a, b] = [[x, y], [15 - y, x], [15 - x, 15 - y], [y, 15 - x]][k]; q.set(a, b, c); } return q; };
  const four = (n, fr, f) => { for (let k = 0; k < 4; k++) T.add(`${n}${k}`, ...Array.from({ length: fr }, (_, i) => turn(f(i), k))); };
  const al = (c, a) => { const q = hex(c).slice(); q[3] = a; return q; };
  four('slope', 4, (f) => { const o = new Img(16, 16); for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const v = (y - Math.abs(x - 7.5) * 0.7 + f * 4 + 32) % 16; o.set(x, y, v < 3 ? al('#ffffff', 120) : al('#101030', v < 9 ? 34 : 22)); } return o; });
  four('belt', 4, (f) => { const o = new Img(16, 16, '#4a5170'); o.vl(0, 0, 15, K).vl(15, 0, 15, K).vl(1, 0, 15, '#7d859c').vl(14, 0, 15, '#7d859c'); for (let y = 0; y < 16; y++) { if ((y + f * 2) % 8 === 0) o.hl(2, 13, y, '#363c54'); const v = (y + f * 4 + 16) % 16; for (let x = 3; x < 13; x++) if (Math.abs(v - 4 - Math.abs(x - 7.5)) < 1.3) o.set(x, y, '#ffd23f'); } return o; });
  four('boost', 4, (f) => { const o = new Img(16, 16); o.rect(1, 0, 14, 16, '#2a2d44').vl(0, 0, 15, '#ff8a3d').vl(15, 0, 15, '#ff8a3d'); for (let y = 0; y < 16; y++) for (let x = 2; x < 14; x++) { const v = (y + f * 2 - Math.abs(x - 7.5) + 24) % 8; if (v < 3) o.set(x, y, ['#fff0a0', '#ffd23f', '#ff8a3d'][Math.floor(v)]); } return o; });
  four('ramp', 1, () => { const o = new Img(16, 16); for (let y = 0; y < 16; y++) o.hl(0, 15, y, mix('#f6d08a', '#a8713a', y / 15)); o.hl(0, 15, 0, '#ffffff').hl(0, 15, 1, '#ffe9b8').hl(0, 15, 15, K).vl(0, 0, 15, K).vl(15, 0, 15, K); for (const y of [5, 9, 13]) o.hl(1, 14, y, '#8f5f2e'); o.line(7, 3, 4, 7, '#e2443b').line(8, 3, 11, 7, '#e2443b').line(7, 4, 4, 8, '#e2443b').line(8, 4, 11, 8, '#e2443b'); return o; });
  { const o = new Img(16, 16, '#c98a4a'); for (const y of [0, 5, 10, 15]) o.hl(0, 15, y, '#8a5a2b').hl(0, 15, y + 1, '#e0ab6a'); o.vl(5, 1, 4, '#8a5a2b').vl(11, 6, 9, '#8a5a2b').vl(3, 11, 14, '#8a5a2b').set(6, 3, '#5f3a1a').set(12, 8, '#5f3a1a'); T.add('plankH', o); const q = new Img(16, 16); for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) q.set(x, y, o.get(y, x)); T.add('plankV', q); }
  T.add('jelly', ...FR.map((f) => { const o = new Img(16, 16), s = [0, 1, 0, -1][f]; o.oval(7.5, 9, 7.3, 6 + s * 0.4, '#8f1a5a').oval(7.5, 8 - s * 0.5, 6.4, 5, '#e84aa0').oval(7.5, 7 - s * 0.5, 5, 3.4, '#ff8ac8').hl(4, 7, 5 - (s > 0 ? 1 : 0), '#ffffff'); return o; }));
  // ---- world water, shore drawn on the water side (mask = neighbour is water)
  const shore = { meadow: ['#3f8fe0', '#8fd0ff', '#2f74c4', '#dff4ff', '#5fae45'], snack: ['#8a5230', '#b87a4c', '#6b3c20', '#fff0dc', '#f2c98a'], dino: ['#ff6a1f', '#ffd23f', '#d8371f', '#8f2a1c', '#b07c40'], cove: ['#35b0d8', '#a8ecf8', '#2590bc', '#ffffff', '#d2b068'], galaxy: ['#7a2fd0', '#ff7ae0', '#5a1fa8', '#ffc0f0', '#2a1a5c'] };
  for (const [k, s] of Object.entries(shore)) M16.forEach((m) => T.add(`${k}.sea${m}`, ...FR.map((f) => { const g = wat(s[0], s[1], s[2])(f), o = new Img(16, 16); for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const d = Math.min(m & N ? 9 : y, m & S ? 9 : 15 - y, m & W ? 9 : x, m & E ? 9 : 15 - x), wob = ((x * 3 + y * 3 + f) % 5) < 2 ? 1 : 0; o.set(x, y, d < 1 ? s[4] : d < 2 + (f % 2 ? wob : 0) ? s[3] : g(x, y)); } return o; })));
  // ---- town and world bits
  { const o = new Img(16, 16, '#e8d8c0'); for (const y of [0, 8]) { o.hl(0, 15, y, '#c8b090'); for (const x of y ? [4, 12] : [0, 8]) o.vl(x, y, y + 7, '#c8b090'); } o.rect(1, 1, 2, 1, '#fff4e0').rect(9, 1, 2, 1, '#fff4e0').rect(5, 9, 2, 1, '#fff4e0').rect(13, 9, 2, 1, '#fff4e0'); T.add('brick', o); }
  T.add('town.path', ...M16.map((m) => patch(m, (x, y) => T.list[T.id('brick')].get(x, y), { edge: '#a08860', r: 4, ins: 0 })));
  // pencil fence: runs left-right, plus a post version
  { const o = new Img(16, 16); o.rect(0, 5, 16, 7, K).rect(0, 6, 16, 2, '#ffe14d').rect(0, 8, 16, 2, '#ffc52e').rect(0, 10, 16, 1, '#d99a1c').rect(0, 12, 16, 1, al('#101030', 70)); T.add('pencilM', o);
    const a = o.copy(); a.rect(0, 0, 5, 16, [0, 0, 0, 0]); for (let y = 0; y < 16; y++) for (let x = 0; x < 7; x++) a.clear(x, y); a.poly([[0, 8.5], [7, 5], [7, 12]], K).poly([[2, 8.5], [7, 6], [7, 11]], '#f2c99b').rect(0, 8, 3, 1, K); T.add('pencilL', a);
    const b = o.copy(); for (let y = 0; y < 16; y++) for (let x = 11; x < 16; x++) b.clear(x, y); b.rect(9, 5, 2, 7, '#c8ccd8').vl(9, 5, 11, K).rect(11, 5, 4, 7, K).rect(11, 6, 3, 5, '#ff8aa0'); T.add('pencilR', b); }
  { const o = new Img(16, 16); o.rect(6, 9, 4, 6, K).rect(7, 9, 2, 5, '#c98a5a').rect(1, 1, 14, 9, K).rect(2, 2, 12, 7, '#e0ab6a').hl(2, 13, 2, '#f6d08a').hl(4, 11, 4, '#8a5a2b').hl(4, 9, 6, '#8a5a2b'); T.add('sign', o); }
  { const o = new Img(16, 16); o.oval(7.5, 13, 6, 2, al('#101030', 70)); o.rect(3, 4, 10, 10, K).rect(4, 5, 8, 8, '#e2443b').rect(4, 5, 8, 2, '#ff8a7a').rect(4, 11, 8, 2, '#a3262e').rect(7, 3, 2, 11, '#ffd23f').rect(3, 8, 10, 1, '#ffd23f').oval(5.5, 3, 2, 1.6, K).oval(9.5, 3, 2, 1.6, K).set(5, 3, '#ffd23f').set(10, 3, '#ffd23f'); T.add('gift', o); }
  // rocks the size of a thumb
  for (const [n, a, b, d] of [['rock', '#a8adc0', '#d8dcea', '#6a7088'], ['rockd', '#c0905a', '#e0b880', '#805830'], ['rockg', '#5a4a9a', '#8a7ad8', '#352a66']]) { const o = new Img(16, 16); o.oval(7.5, 13, 6.6, 2.2, al('#101030', 70)).oval(7.5, 8.5, 6.8, 6, K).oval(7.5, 8.5, 5.8, 5, a).oval(6, 6.5, 3.4, 2.2, b).hl(4, 11, 12, d).hl(9, 12, 10, d); T.add(n, o); }
  // ---- cliffs (one-way hops in the wild): per theme, facing south
  for (const t of THEMES) { const c = TH[t], o = new Img(16, 16); o.rect(0, 0, 16, 6, c.g[0]).hl(0, 15, 5, c.g[2]).hl(0, 15, 6, K).rect(0, 7, 16, 7, t === 'galaxy' ? '#1a1438' : c.path[2]).dither(0, 10, 16, 4, mix(t === 'galaxy' ? '#1a1438' : c.path[2], K, 0.35)).hl(0, 15, 14, K).rect(0, 15, 16, 1, c.g[3]); T.add(`${t}.cliff`, o); }
  // ---- indoors
  { const o = new Img(16, 16, '#e8c890'); o.hl(0, 15, 7, '#c8a468').hl(0, 15, 15, '#c8a468').vl(5, 0, 7, '#c8a468').vl(12, 8, 15, '#c8a468'); T.add('in.floor', o); const c = new Img(16, 16, '#4aa3e0'); c.dither(0, 0, 16, 16, '#5fb3ea'); T.add('in.blue', c); const g = new Img(16, 16, '#42b264'); g.dither(0, 0, 16, 16, '#3aa65a'); T.add('in.green', g);
    const w = new Img(16, 16, '#f4ead8'); w.hl(0, 15, 12, '#c8b090').rect(0, 13, 16, 3, '#a8713a').hl(0, 15, 15, K); T.add('in.wall', w); const k = new Img(16, 16, '#0c0d16'); T.add('in.void', k); const v = new Img(16, 16, '#0c0d16'); v.rect(0, 12, 16, 4, '#d8c8a8').hl(0, 15, 12, '#f4ead8'); T.add('in.top', v);
    const m = new Img(16, 16, '#e8c890'); m.rect(1, 3, 14, 11, K).rect(2, 4, 12, 9, '#e2443b').box(3, 5, 10, 7, '#ff8a7a'); T.add('in.mat', m); const n = new Img(16, 16); n.rect(0, 0, 16, 16, '#c98a4a').rect(0, 0, 16, 5, '#e0ab6a').hl(0, 15, 5, '#8a5a2b').hl(0, 15, 15, K).hl(0, 15, 0, K); T.add('in.desk', n);
    const s = new Img(16, 16, '#8a5a2b'); s.box(0, 0, 16, 16, K).rect(1, 1, 14, 6, '#3a2418').rect(1, 8, 14, 7, '#3a2418'); ['#e2443b', '#ffd23f', '#4aa3e0', '#5cc45a'].forEach((q, i) => s.rect(2 + i * 3, 3, 2, 4, q).oval(3 + i * 3.4, 12, 1.6, 1.8, ['#f8f8f0', '#ff9ec2', '#ffd23f', '#7fe0d0'][i])); T.add('in.shelf', s);
    const p = new Img(16, 16); p.rect(5, 10, 6, 6, K).rect(6, 11, 4, 4, '#c2551a').oval(7.5, 6, 6, 5.6, K).oval(7.5, 6, 5, 4.6, '#3fa34d').oval(6, 4.5, 2.4, 1.8, '#8ed868'); T.add('in.plant', p); const b = new Img(16, 16); b.rect(1, 0, 14, 16, K).rect(2, 1, 12, 6, '#f8f8f0').rect(2, 7, 12, 8, '#e2443b').hl(2, 13, 7, '#ff8a7a'); T.add('in.bed', b);
    const l = new Img(16, 16); l.rect(1, 1, 14, 15, K).rect(2, 2, 12, 9, '#2a6aa8').dither(2, 2, 12, 9, '#4aa3e0').rect(4, 4, 5, 1, '#ffffff').rect(4, 6, 7, 1, '#ffffff').rect(2, 12, 12, 3, '#c8ccd8').rect(3, 13, 2, 1, '#e2443b').rect(6, 13, 2, 1, '#5cc45a'); T.add('in.pc', l); }
  return T;
}
