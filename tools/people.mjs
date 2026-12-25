// People, carts and balls. Colours that players can change are stored as "key" colours and swapped in the game.
import { Img, spr, mix, lite } from './px.mjs';
export const INK = '#1a1c2c', key = (k) => [k * 10, 1, 254, 255];
export const P = { K: INK, s: key(1), S: key(2), h: key(3), H: key(4), c: key(5), C: key(6), p: key(7), P: key(8), r: key(9), R: key(10), v: key(11), V: key(12), L: key(13), w: '#f8f8f0', W: '#c8ccd8', o: '#5b3a29', O: '#3a2418', y: '#ffd23f', Y: '#d99a1c', g: '#8a93a8', G: '#565f78', b: '#4aa3e0', e: '#e2443b', E: '#9c2430', n: key(14), t: '#7fe0d0', k: '#221d30' };
export const CW = 16, CH = 24;
const body = {
  down0: ['...KccccccccK...', '..KccccccccccK..', '..KsKccccccKsK..', '..KsKCccccCKsK..', '...KKCCCCCCKK...', '....KppppppK....', '....KppKKppK....', '....KPPKKPPK....', '....KooKKooK....', '....KKK..KKK....'],
  down1: ['...KccccccccK...', '..KccccccccccK..', '..KsKcccccccsK..', '..KKKCccccCCKK..', '....KCCCCCCK....', '....KppppppK....', '....KppKKooK....', '....KPPK.KKK....', '....KooK........', '....KKK.........'],
  up0: ['...KccccccccK...', '..KccccccccccK..', '..KsKccccccKsK..', '..KsKCccccCKsK..', '...KKCCCCCCKK...', '....KppppppK....', '....KppKKppK....', '....KPPKKPPK....', '....KOOKKOOK....', '....KKK..KKK....'],
  up1: ['...KccccccccK...', '..KccccccccccK..', '..KsKcccccccsK..', '..KKKCccccCCKK..', '....KCCCCCCK....', '....KppppppK....', '....KppKKOOK....', '....KPPK.KKK....', '....KOOK........', '....KKK.........'],
  side0: ['.....KccccK.....', '....KccccccK....', '....KccssccK....', '....KccssCCK....', '.....KCCCCK.....', '.....KppppK.....', '.....KppppK.....', '.....KPpPPK.....', '....KoooooK.....', '....KKKKKKK.....'],
  side1: ['.....KccccK.....', '....KccccccK....', '...KscccccccK...', '...KKccccCCsK...', '.....KCCCCKK....', '....KppppppK....', '...KpppKKppPK...', '..KooPK..KPooK..', '..KooK....KooK..', '...KK......KK...'],
  // hands together on the club
  puttD: ['...KccccccccK...', '..KccccccccccK..', '..KcCccccccCcK..', '...KCsscsssCK...', '....KCssssCK....', '....KppppppK....', '...KpppKKpppK...', '...KPPK..KPPK...', '...KooK..KooK...', '...KKK....KKK...'],
  puttU: ['...KccccccccK...', '..KccccccccccK..', '..KcCccccccCcK..', '...KCccccccCK...', '....KCCCCCCK....', '....KppppppK....', '...KpppKKpppK...', '...KPPK..KPPK...', '...KOOK..KOOK...', '...KKK....KKK...'],
  puttS: ['.....KccccK.....', '....KccccccK....', '...KccccccccK...', '..KssccccCCCK...', '..KssKCCCCKK....', '...KKppppppK....', '....KpppKppK....', '....KPPK.KPPK...', '...KoooK.KooK...', '...KKKK..KKKK...'],
};
const head = {
  down: ['.....KKKKKK.....', '...KKssssssKK...', '..KssssssssssK..', '..KssssssssssK..', '..KssssssssssK..', '..KsskssssksSK..', '..KsskssssksSK..', '..KSnssssssnSK..', '...KSssssssSK...', '....KKSSSSKK....'],
  up: ['.....KKKKKK.....', '...KKssssssKK...', '..KssssssssssK..', '..KssssssssssK..', '..KssssssssssK..', '..KssssssssssK..', '..KssssssssssK..', '..KSssssssssSK..', '...KSssssssSK...', '....KKSSSSKK....'],
  side: ['.....KKKKKK.....', '...KKssssssKK...', '..KsssssssssKK..', '..KssssssssssK..', '..KssssssssssK..', '..KskssssssssK..', '..KskssssssssK..', '..KsnsssssssSK..', '...KSssssssSK...', '....KKSSSSKK....'],
  blink: ['.....KKKKKK.....', '...KKssssssKK...', '..KssssssssssK..', '..KssssssssssK..', '..KssssssssssK..', '..KssssssssssK..', '..KskksssskksK..', '..KSnssssssnSK..', '...KSssssssSK...', '....KKSSSSKK....'],
};
// overlays start 4 rows above the head
const hair = {
  short: [
    ['', '', '', '', '.....KKKKKK.....', '...KKhhhhhhKK...', '..KhhhhhhhhhhK..', '..KhhHhhhhHhhK..', '..KhHssHssHhhK..', '..KHs......sHK..'],
    ['', '', '', '', '.....KKKKKK.....', '...KKhhhhhhKK...', '..KhhhhhhhhhhK..', '..KhhhhhhhhhhK..', '..KhhhhhhhhhhK..', '..KhhhhhhhhhhK..', '..KhhhhhhhhhhK..', '..KHhhhhhhhhHK..', '...KHHhHHhHHK...'],
    ['', '', '', '', '.....KKKKKK.....', '...KKhhhhhhKK...', '..KhhhhhhhhhKK..', '..KhhhhhhhhhhK..', '..KHsHhhhhhhhK..', '..K...sHhhhhhK..', '.......shhhhhK..', '........HhhhHK..', '.........HHHK...'],
  ],
  long: [
    ['', '', '', '', '.....KKKKKK.....', '...KKhhhhhhKK...', '..KhhhhhhhhhhK..', '..KhhhhHHhhhhK..', '.KhhHHs..sHHhhK.', '.KhHs......sHhK.', '.KhH........HhK.', '.KhH........HhK.', '.KhhK......KhhK.', '.KhhKK....KKhhK.', '.KHhK......KhHK.', '..KK........KK..'],
    ['', '', '', '', '.....KKKKKK.....', '...KKhhhhhhKK...', '..KhhhhhhhhhhK..', '..KhhhhhhhhhhK..', '.KhhhhhhhhhhhhK.', '.KhhhhhhhhhhhhK.', '.KhhhhhhhhhhhhK.', '.KhhhhhhhhhhhhK.', '.KhhhhhhhhhhhhK.', '.KhhHhhHHhhHhhK.', '.KHhHhhHHhhHhHK.', '..KKKHHKKHHKKK..'],
    ['', '', '', '', '.....KKKKKK.....', '...KKhhhhhhKK...', '..KhhhhhhhhhKK..', '..KhhhhhhhhhhK..', '..KHsHhhhhhhhhK.', '..K...HhhhhhhhK.', '.......hhhhhhhK.', '.......HhhhhhhK.', '........hhhhhhK.', '.......KHhhhhhK.', '........KHhhhHK.', '.........KKKKK..'],
  ],
  curly: [
    ['', '', '....KKKKKKKK....', '..KKhhhhhhhhKK..', '.KhhhHhhhhHhhhK.', '.KhhhhhhhhhhhhK.', 'KhhHhhhhhhhhHhhK', 'KhhhhHhhhhHhhhhK', 'KhhhH.s..s.HhhhK', '.KhH........HhK.', '.KhH........HhK.', '.KHhK......KhHK.', '..KKK......KKK..'],
    ['', '', '....KKKKKKKK....', '..KKhhhhhhhhKK..', '.KhhhHhhhhHhhhK.', '.KhhhhhhhhhhhhK.', 'KhhHhhhhhhhhHhhK', 'KhhhhHhhhhHhhhhK', 'KhhhhhhhhhhhhhhK', '.KhhhHhhhhHhhhK.', '.KhhhhhHHhhhhhK.', '.KHhHhhhhhhHhHK.', '..KKHHhHHhHHKK..', '....KKKKKKKK....'],
    ['', '', '....KKKKKKKK....', '..KKhhhhhhhhKK..', '.KhhhHhhhhHhhhK.', '.KhhhhhhhhhhhhK.', '.KhHhhhhhhhhHhhK', '..KhhHhhhHhhhhhK', '..Ks.HhhhhhhhhhK', '..K...hhhHhhhhK.', '......HhhhhhhhK.', '.......HhhHhhHK.', '........HHhHKK..', '..........KK....'],
  ],
  tail: [
    ['', '', '', '', '.....KKKKKK.....', '...KKhhhhhhKK...', '..KhhhhhhhhhhK..', '..KhhhhhhHhhhK..', '..KhhhHss.HhhK..', '..KHs......sHK..'],
    ['', '', '', '.....KKKKKK.....', '....KhhhhhhK....', '...KKHhhhhHKK...', '..KhhKHhhHKhhK..', '..KhhhKhhKhhhK..', '..KhhKhhhhKhhK..', '..KhhKhhhhKhhK..', '..KhhKhhhhKhhK..', '..KHhKhhhhKhHK..', '...KHHKhhKHHK...', '.......KK.......'],
    ['', '', '', '...........KKK..', '.....KKKKKKhhhK.', '...KKhhhhhHhhhhK', '..KhhhhhhhKHhhhK', '..KhhhhhhhhKhhhK', '..KHsHhhhhhKhhhK', '..K...sHhhhHKhhK', '.......shhhhKhHK', '........HhhHKKK.', '.........HHK....'],
  ],
  bun: [
    ['', '', '.....KKKKKK.....', '.....KhhhhK.....', '....KKHhhHKK....', '...KKhhhhhhKK...', '..KhhhhhhhhhhK..', '..KhhHhhhhHhhK..', '..KHs......sHK..', '..Ks........sK..'],
    ['', '', '.....KKKKKK.....', '.....KhhhhK.....', '....KKHhhHKK....', '...KKhhhhhhKK...', '..KhhhhhhhhhhK..', '..KhhhhhhhhhhK..', '..KhhhhhhhhhhK..', '..KhhhhhhhhhhK..', '..KHhhhhhhhhHK..', '..KSHHhHHhHHSK..'],
    ['', '', '.......KKKKKK...', '.......KhhhhK...', '.....KKKHhhHK...', '...KKhhhhhhKK...', '..KhhhhhhhhhKK..', '..KhhhhhhhhhhK..', '..KHsHhhhhhhhK..', '..K....HhhhhhK..', '........HhhhHK..', '.........HHHS...'],
  ],
};
const hat = {
  cap: [
    ['', '', '', '.....KKKKKK.....', '...KKrrrrrrKK...', '..KrrrrwwrrrrK..', '..KrrrrwwrrrrK..', '..KRRRRRRRRRRK..', '.KrrrrrrrrrrrrK.', '..KKKKKKKKKKKK..'],
    ['', '', '', '.....KKKKKK.....', '...KKrrrrrrKK...', '..KrrrrrrrrrrK..', '..KrrrrrrrrrrK..', '..KrrrrrrrrrrK..', '..KRRRRRRRRRRK..', '..KKKKKKKKKKKK..'],
    ['', '', '', '.....KKKKKK.....', '...KKrrrrrrKK...', '..KrwrrrrrrrrK..', '..KrrrrrrrrrrK..', '.KKRRRRRRRRRRK..', 'KrrrrrrrKKKKKK..', '.KKKKKKK........'],
  ],
  visor: [
    ['', '', '', '', '', '', '..KKKKKKKKKKKK..', '..KwwwwwwwwwwK..', '.KrrrrrrrrrrrrK.', '..KKKKKKKKKKKK..'],
    ['', '', '', '', '', '', '..KKKKKKKKKKKK..', '..KwwwwwwwwwwK..', '..KKKKKKKKKKKK..'],
    ['', '', '', '', '', '', '..KKKKKKKKKKKK..', '.KKwwwwwwwwwwK..', 'KrrrrrrKKKKKKK..', '.KKKKKK.........'],
  ],
  bucket: [
    ['', '', '', '....KKKKKKKK....', '...KrrrrrrrrK...', '...KrrrrrrrrK...', '..KrrrrrrrrrrK..', '..KRRRRRRRRRRK..', '.KrrrrrrrrrrrrK.', '.KKKKKKKKKKKKKK.'],
    ['', '', '', '....KKKKKKKK....', '...KrrrrrrrrK...', '...KrrrrrrrrK...', '..KrrrrrrrrrrK..', '..KRRRRRRRRRRK..', '.KrrrrrrrrrrrrK.', '.KKKKKKKKKKKKKK.'],
    ['', '', '', '....KKKKKKKK....', '...KrrrrrrrrK...', '...KrrrrrrrrK...', '..KrrrrrrrrrrK..', '..KRRRRRRRRRRK..', '.KrrrrrrrrrrrrK.', '.KKKKKKKKKKKKKK.'],
  ],
  beanie: [ // propeller
    ['....KKKK.KKKK...', '...KyyyyKeeeeK..', '....KKKKKKKKK...', '.....KKKKKK.....', '...KKrrwwrrKK...', '..KrrrwwwwrrrK..', '..KrrrwwwwrrrK..', '..KRRRRRRRRRRK..', '..KKKKKKKKKKKK..'],
    ['...KKKK.KKKK....', '..KeeeeKyyyyK...', '...KKKKKKKKK....', '.....KKKKKK.....', '...KKrrwwrrKK...', '..KrrrwwwwrrrK..', '..KrrrwwwwrrrK..', '..KRRRRRRRRRRK..', '..KKKKKKKKKKKK..'],
    ['....KKKK.KKKK...', '...KyyyyKeeeeK..', '....KKKKKKKKK...', '.....KKKKKK.....', '...KKrrwwrrKK...', '..KrrrwwwwrrrK..', '..KrrrwwwwrrrK..', '..KRRRRRRRRRRK..', '..KKKKKKKKKKKK..'],
  ],
  cowboy: [
    ['', '', '....KKKKKKKK....', '...KrrrRRrrrK...', '...KrrrrrrrrK...', '...KrrrrrrrrK...', '...KRRyyyyRRK...', 'KKKrrrrrrrrrrKKK', 'KrrrrrrrrrrrrrrK', '.KKKKKKKKKKKKKK.'],
    ['', '', '....KKKKKKKK....', '...KrrrRRrrrK...', '...KrrrrrrrrK...', '...KrrrrrrrrK...', '...KRRRRRRRRK...', 'KKKrrrrrrrrrrKKK', 'KrrrrrrrrrrrrrrK', '.KKKKKKKKKKKKKK.'],
    ['', '', '....KKKKKKKK....', '...KrrrrrrrrK...', '...KrrrrrrrrK...', '...KrrrrrrrrK...', '...KRRRRRRRRK...', 'KKKrrrrrrrrrrKKK', 'KrrrrrrrrrrrrrrK', '.KKKKKKKKKKKKKK.'],
  ],
  crown: [
    ['', '...K..KK..K.....', '..KyKKyyKKyK....'.replace(/^\.\./, '...'), '...KyyyyyyyyK...', '...KyeyybyyeK...', '...KYYYYYYYYK...', '...KKKKKKKKKK...'],
    ['', '...K..KK..K.....', '...KyKKyyKKyK...', '...KyyyyyyyyK...', '...KyyyyyyyyK...', '...KYYYYYYYYK...', '...KKKKKKKKKK...'],
    ['', '...K..KK..K.....', '...KyKKyyKKyK...', '...KyyyyyyyyK...', '...KyyeyybyyK...', '...KYYYYYYYYK...', '...KKKKKKKKKK...'],
  ],
  dino: [ // costume hood
    ['.....KK..KK.....', '....KyyKKyyK....', '...KKyyyyyyKK...', '..KrrKKyyKKrrK..', '..KrwwrrrrwwrK..', '..KrwKrrrrKwrK..', '..KrrrrrrrrrrK..', '..KRwRwRRwRwRK..', '..KrK......KrK..', '..KrK......KrK..', '..KrK......KrK..', '..KrK......KrK..', '...KKK....KKK...', '....KKrrrrKK....'],
    ['.....KK..KK.....', '....KyyKKyyK....', '...KKyyyyyyKK...', '..KrrryyyyrrrK..', '..KrrryyyyrrrK..', '..KrrrryyrrrrK..', '..KrrryyyyrrrK..', '..KrrryyyyrrrK..', '..KrrrryyrrrrK..', '..KrrryyyyrrrK..', '..KrrryyyyrrrK..', '..KRrrryyrrrRK..', '...KRRryyrRRK...', '....KKKKKKKK....'],
    ['.......KKK.KKK..', '......KyyyKyyyK.', '...KKKKyyyyyyyK.', '..KrrrrrrrrryyK.', '..KrwwrrrrrrryyK', '..KrKwrrrrrrryyK', '.KrrrrrrrrrrrKK.', '.KRwRwRrrrrrryyK', '..KK...KrrrrryyK', '..K.....KrrrrKK.', '........KrrrryyK', '........KRrrryK.', '.........KRRRK..'],
  ],
  party: [
    ['......KKK.......', '.....KyyyK......', '......KKKK......', '.....KrrrrK.....', '....KrwwrrrK....', '....KrrrrwwK....', '...KwwrrrrrrK...', '...KrrrwwrrrK...', '...KKKKKKKKKK...'],
    ['......KKK.......', '.....KyyyK......', '......KKKK......', '.....KrrrrK.....', '....KrwwrrrK....', '....KrrrrwwK....', '...KwwrrrrrrK...', '...KrrrwwrrrK...', '...KKKKKKKKKK...'],
    ['......KKK.......', '.....KyyyK......', '......KKKK......', '.....KrrrrK.....', '....KrwwrrrK....', '....KrrrrwwK....', '...KwwrrrrrrK...', '...KrrrwwrrrK...', '...KKKKKKKKKK...'],
  ],
};
Object.assign(body, {
  // both arms up: a shot at the ring, a block, a cheer. These start beside the head, ten rows higher
  upD: ['.KK..........KK.', 'KssK........KssK', 'KssK........KssK', 'KsSK........KSsK', '.KsK........KsK.', '.KsK........KsK.', '.KsK........KsK.', '.KccK......KccK.', '.KcccK....KcccK.', '..KcccKKKKcccK..', '..KccccccccccK..', '...KccccccccK...', '...KCccccccCK...', '...KCCccccCCK...', '....KCCCCCCK....', '....KppppppK....', '....KppKKppK....', '....KPPKKPPK....', '....KooKKooK....', '....KKK..KKK....'],
  upU: ['.KK..........KK.', 'KssK........KssK', 'KssK........KssK', 'KsSK........KSsK', '.KsK........KsK.', '.KsK........KsK.', '.KsK........KsK.', '.KccK......KccK.', '.KcccK....KcccK.', '..KcccKKKKcccK..', '..KccccccccccK..', '...KccccccccK...', '...KCccccccCK...', '...KCCccccCCK...', '....KCCCCCCK....', '....KppppppK....', '....KppKKppK....', '....KPPKKPPK....', '....KOOKKOOK....', '....KKK..KKK....'],
  upS: ['.KK.............', 'KssK............', 'KssK............', 'KsSK............', '.KsK............', '.KsK............', '.KssK...........', '.KKcsK..........', '..KKccK.........', '....KccKcccK....', '....KcccccccK...', '....KccccccK....', '....KccccCCK....', '.....KcCCCK.....', '.....KCCCCK.....', '.....KppppK.....', '.....KppppK.....', '.....KPpPPK.....', '....KoooooK.....', '....KKKKKKK.....'],
  // the right arm out, for a racket or a ball
  armD: ['.KKKccccccccK...', 'KscccccccccccK..', 'KssccccccccKcK..', '.KKKKCccccCKsK..', '....KCCCCCCKK...', '....KppppppK....', '...KpppKKpppK...', '...KPPK..KPPK...', '...KooK..KooK...', '...KKK....KKK...'],
  armU: ['...KccccccccKKK.', '..KcccccccccccsK', '..KcKccccccccssK', '..KsKCccccCKKKK.', '...KKCCCCCCK....', '....KppppppK....', '...KpppKKpppK...', '...KPPK..KPPK...', '...KOOK..KOOK...', '...KKK....KKK...'],
});
// Light from the top left, and outlines in a deep shade of what they surround. A key colour keeps its number in red and says its shade in green: 1 plain, 2 light, 3 dark, 4 outline.
export function tone(o, { light = true, line = 0.66 } = {}) {
  const q = o.copy(), ink = (c) => c[3] === 255 && c[0] === 26 && c[1] === 28 && c[2] === 44, isKey = (c) => c[3] > 0 && c[2] === 254 && c[1] === 1, solid = (c) => c[3] === 255 && !ink(c);
  for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) { const c = q.get(x, y); if (!c[3]) continue;
    if (isKey(c)) { if (!light) continue; const g = (a, b) => !solid(q.get(x + a, y + b)), l = (g(-1, 0) ? 1 : 0) + (g(0, -1) ? 1 : 0), d = (g(1, 0) ? 1 : 0) + (g(0, 1) ? 1 : 0); if (l > d) o.set(x, y, [c[0], 2, 254, 255]); else if (d > l) o.set(x, y, [c[0], 3, 254, 255]); continue; }
    if (!ink(c)) continue; let best = null, bw = 0; const W8 = [[0, 1, 5], [1, 0, 4], [-1, 0, 4], [0, -1, 3], [1, 1, 2], [-1, 1, 2], [1, -1, 1], [-1, -1, 1]], v = {}; for (const [a, b, w] of W8) { const n = q.get(x + a, y + b); if (!solid(n)) continue; const k = n.join(); v[k] = (v[k] || 0) + w; if (v[k] > bw) { bw = v[k]; best = n; } }
    if (best) o.set(x, y, isKey(best) ? [best[0], 4, 254, 255] : mix(best, '#161426', line)); }
  return o;
}
// The four shades of a colour, the same sums as in look.gd
export const shades = (c) => [c, lite(c, 0.17), lite(c, -0.12), mix(c, '#161426', 0.66)];
export const paintKey = (o, k, c) => { shades(c).forEach((x, i) => o.swap([k * 10, i + 1, 254, 255], x)); return o; };
export const BODY = Object.keys(body), HEAD = Object.keys(head), HAIR = ['none', ...Object.keys(hair)], HAT = ['none', ...Object.keys(hat)];
export function peopleSheet() {
  const rows = 2 + HAIR.length + HAT.length, S = new Img(CW * BODY.length, CH * rows), put = (r, c, m, y) => { const q = new Img(CW, CH); q.blit(spr(m, P), 0, y); S.blit(tone(q), c * CW, r * CH); };
  BODY.forEach((k, i) => put(0, i, body[k], 24 - body[k].length)); HEAD.forEach((k, i) => put(1, i, head[k], 4));
  Object.values(hair).forEach((v, j) => v.forEach((m, i) => put(3 + j, i, m, 0))); Object.values(hat).forEach((v, j) => v.forEach((m, i) => put(3 + HAIR.length + j, i, m, 0)));
  return S;
}
// Preview the way the game puts a person together.
export function person(S, { dir = 0, frame = 0, hair = 1, hat = 0, skin = ['#f2c29b', '#d1926b'], hc = ['#5a3521', '#3b2014'], sh = ['#e2443b', '#a3262e'], pa = ['#3b5dc9', '#29366f'], ha = ['#3b5dc9', '#29366f'], bodyIx = null }) {
  const o = new Img(CW, CH), bi = bodyIx ?? dir * 2 + (frame ? 1 : 0), dy = frame ? 1 : 0, at = (r, c, y) => o.blit(S, 0, y, { sx: c * CW, sy: r * CH, w: CW, h: CH });
  at(0, bi, 0); at(1, dir, dy); if (hair && !(hat === 7)) at(2 + hair, dir, dy); if (hat) at(2 + HAIR.length + hat, dir, dy);
  [skin[0], skin[1], hc[0], hc[1], sh[0], sh[1], pa[0], pa[1], ha[0], ha[1]].forEach((c, i) => paintKey(o, i + 1, c)); return paintKey(o, 14, '#f0a08a');
}
// Balls: 12x12, four roll frames across, one row per design. dex order is the collection order.
const D = (n, a, b, pat, hint) => ({ n, a, b, pat, hint });
export const BALLS = [
  D('Plain Jane', '#f8f8f0', '#c8ccd8', 'dimple', 'Comes with the park.'), D('Lemon Drop', '#ffe14d', '#d99a1c', 'dimple', 'Meadow rough'), D('Beach Ball', '#f8f8f0', '#e2443b', 'wedge', 'Shore rough'), D('Eight Ball', '#2a2d44', '#f8f8f0', 'eight', 'Town'), D('Ladybug', '#e2443b', '#2a2d44', 'spots', 'Meadow rough'), D('Melon', '#5cc45a', '#1f6b3a', 'stripe', 'Snack rough'),
  D('Jawbreaker', '#ff9ec2', '#6fd3ff', 'swirl', 'Snack rough'), D('Meatball', '#a3562e', '#6b3218', 'spots', 'Snack rough'), D('Sprinkle', '#fbe3c8', '#e2443b', 'sprink', 'Snack rough'), D('Pearl', '#e8e6ff', '#b8a8e8', 'shine', 'Shore rough'), D('Puffer', '#ffc857', '#8a5a2b', 'spike', 'Shore rough'), D('Cannonball', '#565f78', '#2a2d44', 'shine', 'Shore rough'),
  D('Dino Egg', '#cfe8b0', '#5a9c4a', 'spots', 'Dig rough'), D('Molten', '#ff7a2f', '#a3262e', 'crack', 'Dig rough'), D('Fossil', '#e6d6b0', '#a08a5a', 'swirl', 'Dig rough'), D('Amber', '#ffb347', '#c96a14', 'shine', 'Dig rough'), D('Moonrock', '#b8bdd0', '#7d859c', 'spots', 'Galaxy rough'), D('Neon', '#57ffb0', '#1fae7a', 'shine', 'Galaxy rough'),
  D('Disco', '#c8ccd8', '#9b5de5', 'grid', 'Galaxy rough'), D('Black Hole', '#1c1533', '#b14cff', 'ring', 'Galaxy rough'), D('Planet', '#e8b06a', '#a3562e', 'stripe', 'Galaxy rough'), D('Eyeball', '#f8f8f0', '#4aa3e0', 'eye', 'Rare, anywhere'), D('Golden', '#ffd23f', '#fff6b0', 'shine', 'Rare, anywhere'), D('Rainbow', '#e2443b', '#4aa3e0', 'rain', 'Win all five courses'),
];
export function ballSheet() {
  const S = new Img(48, 12 * BALLS.length);
  BALLS.forEach((B, r) => { for (let f = 0; f < 4; f++) {
    const o = new Img(12, 12); o.oval(5.5, 5.5, 6, 6, (x, y) => (y > 8 ? [255, 251, 234, 70] : '#fffbea')).oval(5.5, 5.5, 5.2, 5.2, P.K);
    o.oval(5.5, 5.5, 4.4, 4.4, (x, y) => {
      const X = x - 5.5, Y = y - 5.5, a = f * Math.PI / 4, u = X * Math.cos(a) + Y * Math.sin(a), v = -X * Math.sin(a) + Y * Math.cos(a), R = Math.hypot(X, Y), s = f * 2;
      switch (B.pat) {
        case 'dimple': return ((x + s) % 4 === 1 && y % 4 === 2) || ((x + s) % 4 === 3 && y % 4 === 0) ? B.b : B.a;
        case 'wedge': { const k = Math.floor(((Math.atan2(v, u) + Math.PI) / (Math.PI * 2)) * 6); return R < 1.3 ? '#ffd23f' : [B.a, B.b, B.a, '#4aa3e0', B.a, '#ffd23f'][k % 6]; }
        case 'eight': { const cx = [0, -3, 9, 3][f]; return Math.hypot(X - cx, Y) < 2.3 ? (Math.hypot(X - cx, Y) < 1 ? B.a : B.b) : B.a; }
        case 'spots': return [[1, 2], [5, 1], [3, 6], [7, 5], [6, 9]].some(([p, q]) => { const px = (p + s) % 10 + 0.5; return Math.abs(x - px) < 1.2 && Math.abs(y - q - 0.5) < 1.2; }) ? B.b : B.a;
        case 'stripe': return (y + (((x + s) >> 1) % 2)) % 3 === 0 ? B.b : B.a;
        case 'swirl': return Math.sin(R * 1.7 + Math.atan2(Y, X) * 2 + f * 1.57) > 0.2 ? B.b : B.a;
        case 'sprink': return ((x + s) * 7 + y * 5) % 11 === 0 ? ['#e2443b', '#4aa3e0', '#5cc45a'][(x + y) % 3] : ((x + s) * 3 + y * 7) % 13 === 0 ? '#9b5de5' : B.a;
        case 'spike': return (x + s + y * 3) % 5 === 0 ? B.b : y > 6 ? '#fff2c8' : B.a;
        case 'crack': return Math.abs(v - Math.round(Math.sin(u * 1.6) * 1.4)) < 0.8 || Math.abs(u) < 0.6 ? '#ffe14d' : B.a;
        case 'grid': return (x + s) % 3 === 0 || y % 3 === 0 ? B.b : (x + y + f) % 4 === 0 ? '#ffffff' : B.a;
        case 'ring': return R > 2.6 && R < 3.9 ? (Math.floor(Math.atan2(Y, X) * 2 + f) % 2 ? '#ff7ae0' : B.b) : B.a;
        case 'eye': { const cx = [0, -2.6, 9, 2.6][f]; const q = Math.hypot(X - cx, Y); return q < 1.2 ? P.K : q < 2.6 ? B.b : B.a; }
        case 'rain': return ['#e2443b', '#ff8a3d', '#ffd23f', '#5cc45a', '#4aa3e0', '#9b5de5'][(x + y + f * 2) % 6];
        default: return R > 3.3 && X + Y > 1 ? B.b : B.a;
      }
    });
    if (B.pat === 'shine') { o.set(3, 3, '#ffffff').set(4, 3, '#ffffff').set(3, 4, '#ffffff'); const q = [[7, 7], [5, 8], [8, 5], [7, 4]][f]; o.set(q[0], q[1], B.b); }
    if (B.pat !== 'eight' && B.pat !== 'ring') o.set(3, 3, '#ffffff'); o.set(8, 8, B.pat === 'dimple' ? B.b : o.get(8, 8));
    S.blit(o, f * 12, r * 12);
  } });
  return S;
}
