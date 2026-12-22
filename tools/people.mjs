// People, carts and balls. Colours that players can change are stored as "key" colours and swapped in the game.
import { Img, spr } from './px.mjs';
export const INK = '#1a1c2c', key = (k) => [k * 10, 1, 254, 255];
export const P = { K: INK, s: key(1), S: key(2), h: key(3), H: key(4), c: key(5), C: key(6), p: key(7), P: key(8), r: key(9), R: key(10), v: key(11), V: key(12), L: key(13), w: '#f8f8f0', W: '#c8ccd8', o: '#5b3a29', O: '#3a2418', y: '#ffd23f', Y: '#d99a1c', g: '#8a93a8', G: '#565f78', b: '#4aa3e0', e: '#e2443b', E: '#9c2430', n: key(14), t: '#7fe0d0' };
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
  down: ['.....KKKKKK.....', '...KKssssssKK...', '..KssssssssssK..', '..KssssssssssK..', '..KssssssssssK..', '..KssKssssKssK..', '..KssKssssKssK..', '..KSnssssssnSK..', '...KSssssssSK...', '....KKSSSSKK....'],
  up: ['.....KKKKKK.....', '...KKssssssKK...', '..KssssssssssK..', '..KssssssssssK..', '..KssssssssssK..', '..KssssssssssK..', '..KssssssssssK..', '..KSssssssssSK..', '...KSssssssSK...', '....KKSSSSKK....'],
  side: ['.....KKKKKK.....', '...KKssssssKK...', '..KsssssssssKK..', '..KssssssssssK..', '..KssssssssssK..', '..KsKssssssssK..', '..KsKssssssssK..', '..KsnsssssssSK..', '...KSssssssSK...', '....KKSSSSKK....'],
  blink: ['.....KKKKKK.....', '...KKssssssKK...', '..KssssssssssK..', '..KssssssssssK..', '..KssssssssssK..', '..KssssssssssK..', '..KsKKssssKKsK..', '..KSnssssssnSK..', '...KSssssssSK...', '....KKSSSSKK....'],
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
    ['', '', '', '', '.....KKKKKK.....', '...KKhhhhhhKK...', '..KhhhhhhhhhKK..', '..KhhhhhhhhhhK..', '..KHsHhhhhhhhhK.', '..K...HhhhhhhhK.', '.......hhhhhhhK.', '.......Hhhhhhh K', '........hhhhhhK.', '.......KHhhhhhK.', '........KHhhhHK.', '.........KKKKK..'],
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
export const BODY = Object.keys(body), HEAD = Object.keys(head), HAIR = ['none', ...Object.keys(hair)], HAT = ['none', ...Object.keys(hat)];
export function peopleSheet() {
  const rows = 2 + HAIR.length + HAT.length, S = new Img(CW * 9, CH * rows), put = (r, c, m, y) => S.blit(spr(m, P), c * CW, r * CH + y);
  BODY.forEach((k, i) => put(0, i, body[k], 14)); HEAD.forEach((k, i) => put(1, i, head[k], 4));
  Object.values(hair).forEach((v, j) => v.forEach((m, i) => put(3 + j, i, m, 0))); Object.values(hat).forEach((v, j) => v.forEach((m, i) => put(3 + HAIR.length + j, i, m, 0)));
  return S;
}
// Preview the way the game puts a person together.
export function person(S, { dir = 0, frame = 0, hair = 1, hat = 0, skin = ['#f2c29b', '#d1926b'], hc = ['#5a3521', '#3b2014'], sh = ['#e2443b', '#a3262e'], pa = ['#3b5dc9', '#29366f'], ha = ['#3b5dc9', '#29366f'], bodyIx = null }) {
  const o = new Img(CW, CH), bi = bodyIx ?? dir * 2 + (frame ? 1 : 0), dy = frame ? 1 : 0, at = (r, c, y) => o.blit(S, 0, y, { sx: c * CW, sy: r * CH, w: CW, h: CH });
  at(0, bi, 0); at(1, dir, dy); if (hair && !(hat === 7)) at(2 + hair, dir, dy); if (hat) at(2 + HAIR.length + hat, dir, dy);
  [skin[0], skin[1], hc[0], hc[1], sh[0], sh[1], pa[0], pa[1], ha[0], ha[1]].forEach((c, i) => o.swap(key(i + 1), c)); return o;
}
// ---- carts: 32x40 cells. Row 0 is drawn behind the rider, row 1 in front. Columns: down, down2, up, up2, side, side2.
export const KW = 32, KH = 40;
export function cartSheet() {
  const S = new Img(KW * 6, KH * 2);
  const wheel = (o, x, y, f) => { o.oval(x, y, 4.4, 4.4, P.K).oval(x, y, 3, 3, '#3b4058').oval(x, y, 1.6, 1.6, P.W); o.set(x + (f ? 1 : -1), y + (f ? -1 : 1), P.G); };
  const roof = (o, x, w, y) => { o.rect(x + 1, y, w - 2, 5, P.K).rect(x, y + 1, w, 3, P.K).rect(x + 1, y + 1, w - 2, 2, P.w).rect(x + 1, y + 3, w - 2, 1, P.v); o.hl(x + 3, x + w - 5, y + 1, '#ffffff'); };
  for (const f of [0, 1]) {
    const b = f; // body bounces one pixel, wheels stay down
    { // facing down
      const A = new Img(KW, KH), B = new Img(KW, KH);
      A.rect(5, 8 + b, 22, 18, P.K).rect(7, 8 + b, 18, 17, '#8fd3e8').dither(7, 8 + b, 18, 17, '#b8ecf4').rect(8, 19 + b, 16, 7, '#4a3f5c');
      roof(B, 3, 26, 2 + b); B.vl(5, 7 + b, 26, P.K).vl(26, 7 + b, 26, P.K).vl(6, 7 + b, 25, P.W).vl(25, 7 + b, 25, P.W);
      for (const x of [4, 22]) B.rect(x, 31, 6, 9, P.K).rect(x + 1, 32, 4, 7, '#3b4058').hl(x + 1, x + 4, 34 + f, P.G).hl(x + 1, x + 4, 37 + f - 1, P.G);
      B.rect(4, 26 + b, 24, 10, P.K).rect(5, 25 + b, 22, 10, P.K).rect(6, 26 + b, 20, 8, P.v).rect(6, 26 + b, 20, 2, P.L).rect(6, 32 + b, 20, 2, P.V);
      B.rect(7, 28 + b, 4, 4, P.K).rect(8, 29 + b, 2, 2, P.y).rect(21, 28 + b, 4, 4, P.K).rect(22, 29 + b, 2, 2, P.y); B.rect(13, 29 + b, 6, 3, P.K).hl(14, 17, 30 + b, P.W); B.rect(5, 34 + b, 22, 2, P.W).box(4, 34 + b, 24, 3, P.K);
      S.blit(A, KW * f, 0).blit(B, KW * f, KH);
    }
    { // facing up
      const A = new Img(KW, KH), B = new Img(KW, KH);
      A.rect(5, 8 + b, 22, 18, P.K).rect(7, 8 + b, 18, 17, '#8fd3e8').dither(7, 8 + b, 18, 17, '#b8ecf4');
      for (const x of [4, 22]) B.rect(x, 31, 6, 9, P.K).rect(x + 1, 32, 4, 7, '#3b4058').hl(x + 1, x + 4, 34 + f, P.G).hl(x + 1, x + 4, 36 + f, P.G);
      roof(B, 3, 26, 2 + b); B.vl(5, 7 + b, 26, P.K).vl(26, 7 + b, 26, P.K).vl(6, 7 + b, 25, P.W).vl(25, 7 + b, 25, P.W);
      B.rect(6, 21 + b, 20, 5, P.K).rect(7, 22 + b, 18, 3, '#f0e2c0').hl(7, 24, 24 + b, '#c9b48a');
      B.rect(4, 26 + b, 24, 10, P.K).rect(5, 25 + b, 22, 10, P.K).rect(6, 26 + b, 20, 8, P.v).rect(6, 26 + b, 20, 1, P.L).rect(6, 32 + b, 20, 2, P.V).rect(6, 28 + b, 3, 3, P.e).rect(23, 28 + b, 3, 3, P.e);
      B.rect(11, 22 + b, 9, 15, P.K).rect(12, 25 + b, 7, 11, '#a86a42').rect(12, 25 + b, 2, 11, '#c98a5a').hl(12, 18, 28 + b, '#5b3a29').hl(12, 18, 33 + b, '#5b3a29'); B.line(13, 23 + b, 12, 16 + b, P.G).line(15, 23 + b, 15, 14 + b, P.G).line(17, 23 + b, 19, 17 + b, P.G); B.rect(10, 15 + b, 3, 3, P.K).set(11, 16 + b, P.W).rect(14, 12 + b, 4, 3, P.K).hl(15, 16, 13 + b, P.W).rect(18, 15 + b, 4, 3, P.K).hl(19, 20, 16 + b, P.e);
      S.blit(A, KW * (2 + f), 0).blit(B, KW * (2 + f), KH);
    }
    { // facing left
      const A = new Img(KW, KH), B = new Img(KW, KH);
      A.line(24, 26, 28, 12 + b, P.G).line(26, 26, 30, 15 + b, P.G).rect(26, 9 + b, 4, 4, P.K).rect(27, 10 + b, 2, 2, P.W); A.rect(23, 17 + b, 4, 12, P.K).rect(24, 18 + b, 2, 10, '#f0e2c0');
      B.rect(12, 28 + b, 16, 3, P.K); wheel(B, 8, 35, f); wheel(B, 24, 35, f);
      B.poly([[1, 28 + b], [4, 25 + b], [11, 24 + b], [12, 31 + b], [18, 31 + b], [19, 27 + b], [30, 27 + b], [31, 34 + b], [29, 34 + b], [27, 31 + b], [21, 31 + b], [19, 35 + b], [13, 35 + b], [11, 31 + b], [5, 31 + b], [3, 34 + b], [1, 34 + b]], P.K);
      B.poly([[2, 29 + b], [5, 26 + b], [10, 25 + b], [11, 30 + b], [5, 30 + b], [3, 33 + b], [2, 33 + b]], P.v).hl(5, 9, 26 + b, P.L).hl(3, 6, 29 + b, P.V).rect(13, 32 + b, 6, 2, P.V).rect(20, 28 + b, 10, 3, P.v).hl(20, 29, 28 + b, P.L).rect(28, 30 + b, 2, 3, P.V).rect(1, 28 + b, 2, 2, P.y);
      wheel(B, 8, 35, f); wheel(B, 24, 35, f);
      B.line(9, 25 + b, 11, 19 + b, P.K).rect(10, 18 + b, 3, 2, P.K); // steering wheel
      roof(B, 3, 27, 2 + b); B.line(6, 7 + b, 4, 25 + b, P.K).line(7, 7 + b, 5, 25 + b, P.W).vl(27, 7 + b, 18 + b, P.K).vl(26, 7 + b, 17 + b, P.W);
      S.blit(A, KW * (4 + f), 0).blit(B, KW * (4 + f), KH);
    }
  }
  return S;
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
    const o = new Img(12, 12); o.oval(5.5, 5.5, 5.4, 5.4, P.K);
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
export function rider(S, K, d, f, q) {
  const o = new Img(KW, KH + 2), at = (r) => o.blit(K, 0, 2, { sx: (d * 2 + f) * KW, sy: r * KH, w: KW, h: KH }); at(0); o.blit(person(S, { ...q, dir: d, frame: 0 }), 8, [6, 6, 5][d] + f + 2 - 1, { h: [18, 18, 20][d] }); at(1);
  [q.pt[0], q.pt[1], q.pt[2]].forEach((c, i) => o.swap(key(11 + i), c)); return o;
}
