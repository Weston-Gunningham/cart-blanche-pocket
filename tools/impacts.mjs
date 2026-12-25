// What it sounds like when a ball meets something, worked out from how each material rings. Used by audio.mjs.
// A sound is a few layers. ring: tones that die away on their own [hz, how strong, how fast]. hiss: a burst of noise between two pitches. bits: many tiny clicks, for sand, cords and crumbs.
// Phone speakers give almost nothing below 400 Hz, so every material also has something to say above that, and all are set to the loudness they have on such a speaker.
let s = 1; const rnd = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 2147483648 - 1; }, some = (a, b) => a + ((rnd() + 1) / 2) * (b - a);
function filter(x, SR, kind, hz, q = 0.707) { // the usual two-pole low or high pass
  const w = (2 * Math.PI * Math.min(hz, SR * 0.47)) / SR, c = Math.cos(w), al = Math.sin(w) / (2 * q), a0 = 1 + al, k = kind === 'low' ? (1 - c) / 2 : (1 + c) / 2, b0 = k / a0, b1 = ((kind === 'low' ? 2 : -2) * k) / a0, a1 = (-2 * c) / a0, a2 = (1 - al) / a0, y = new Float32Array(x.length); let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let i = 0; i < x.length; i++) { const v = b0 * x[i] + b1 * x1 + b0 * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = x[i]; y2 = y1; y1 = v; y[i] = v; } return y;
}
export function phone(x, SR) { return filter(filter(x, SR, 'high', 420), SR, 'high', 300); } // roughly what is left on a phone
export function loud(x, SR) { const n = Math.round(SR * 0.05); let sum = 0, top = 0; for (let i = 0; i < x.length + n; i++) { sum += (x[i] || 0) ** 2 - (i >= n ? x[i - n] ** 2 : 0); top = Math.max(top, sum); } return 10 * Math.log10(top / n + 1e-12); } // the loudest twentieth of a second, in dB
const ring = (modes, { at = 0, v = 1, k = 1, soft = 0.0004, bend = 0 } = {}) => (a, SR) => { const o = Math.round(at * SR); for (const [f, amp, d] of modes) { let p = 0; for (let i = 0; o + i < a.length; i++) { const t = i / SR, e = Math.exp(-t * d); if (e < 0.0005) break; p += (f * k * (1 + bend * Math.exp(-t * 110))) / SR; if (f * k > SR * 0.46) break; a[o + i] += Math.sin(p * 6.28319) * amp * v * e * Math.min(1, t / soft); } } };
const hiss = (lo, hi, v, d, { at = 0, soft = 0.0003, wob = 0, hz = 0 } = {}) => (a, SR) => { const o = Math.round(at * SR), n = a.length - o; let x = new Float32Array(n); for (let i = 0; i < n; i++) x[i] = rnd(); x = filter(filter(x, SR, 'high', lo), SR, 'low', hi); let q = 0; for (const y of x) q += y * y; q = Math.sqrt(q / n) || 1; for (let i = 0; i < n; i++) { const t = i / SR; a[o + i] += (x[i] / q) * 0.33 * v * Math.exp(-t * d) * Math.min(1, t / soft) * (1 - wob * (0.5 + 0.5 * Math.sin(t * hz * 6.28319))); } };
const bits = (n, secs, lo, hi, v, { at = 0, len = 0.004 } = {}) => (a, SR) => { for (let k = 0; k < n; k++) { const u = (some(0, 1) ** 1.6) * secs, f = some(lo, hi), o = Math.round((at + u) * SR), amp = v * some(0.4, 1) * (1 - (u / secs) * 0.8); for (let i = 0; i < len * SR && o + i < a.length; i++) a[o + i] += Math.sin((i / SR) * f * 6.28319) * amp * Math.exp((-i / SR) * (3 / len)); } };
const MAPLE = [[1050, 0.6, 48], [1880, 0.42, 60], [2950, 0.26, 80], [540, 0.35, 45]]; // a bowling pin
const BALL = -15; // dB, the usual loudness on a phone speaker; quieter things say so
const SOUNDS = { // name: [seconds, loudness, ...layers]
  // golf: a steel putter, then five kinds of edge: planks, biscuit, a hollow jetty, rock, a space station
  putt: [0.12, BALL, ring([[1250, 0.55, 75], [2380, 0.42, 95], [3900, 0.25, 130], [640, 0.35, 60]]), hiss(2500, 9000, 0.35, 420)],
  wall0: [0.12, BALL, ring([[430, 0.6, 62], [890, 0.55, 80], [1500, 0.32, 110], [2350, 0.15, 140]]), hiss(800, 3500, 0.35, 300)],
  wall1: [0.12, BALL, ring([[760, 0.4, 150], [1700, 0.35, 180], [2900, 0.3, 210]]), hiss(1500, 7000, 0.55, 210), bits(16, 0.07, 3000, 8000, 0.3)],
  wall2: [0.2, BALL, ring([[262, 0.7, 30], [545, 0.6, 38], [980, 0.36, 55], [1650, 0.15, 80]]), hiss(400, 2000, 0.25, 220)],
  wall3: [0.09, BALL, ring([[1900, 0.4, 230], [3300, 0.42, 270], [5200, 0.28, 320], [300, 0.5, 130]]), hiss(1500, 7000, 0.6, 480)],
  wall4: [0.42, BALL, ring([[560, 0.3, 18], [1120, 0.45, 11], [1870, 0.36, 13], [2960, 0.3, 15], [4480, 0.18, 19]]), hiss(3000, 9000, 0.25, 400)],
  turf: [0.13, BALL - 5, ring([[150, 0.6, 50], [420, 0.25, 70]], { soft: 0.002 }), hiss(300, 1900, 0.8, 62, { soft: 0.002 })],
  cupin: [0.34, BALL, ...[0, 0.062, 0.112, 0.15, 0.178].map((t, i) => ring([[820, 0.5, 48], [1450, 0.36, 60], [2600, 0.2, 85], [410, 0.4, 36]], { at: t, v: 0.8 ** i, k: 1 + i * 0.025 })), hiss(1200, 5000, 0.3, 90)],
  lip: [0.16, BALL - 2, ring([[1350, 0.5, 80], [2500, 0.35, 100], [3700, 0.15, 130]]), ring([[1180, 0.4, 80], [2250, 0.25, 100]], { at: 0.055 })],
  // tennis: strings, felt on a hard court, the tape of the net
  strings: [0.17, BALL, ring([[410, 0.8, 38], [820, 0.55, 48], [1290, 0.4, 60], [1850, 0.24, 78], [2700, 0.12, 105], [172, 0.5, 45]], { bend: 0.22 }), hiss(1800, 6500, 0.4, 170)],
  court: [0.1, BALL - 4, ring([[240, 0.7, 70], [510, 0.5, 85], [880, 0.28, 115]], { soft: 0.001, bend: 0.2 }), hiss(900, 3300, 0.5, 210, { soft: 0.0008 })],
  tape: [0.24, BALL, ring([[130, 0.5, 30], [310, 0.4, 38]], { soft: 0.002 }), hiss(380, 2000, 0.8, 27, { soft: 0.002 }), bits(14, 0.12, 1200, 3600, 0.16)],
  // pickleball: a hard face, a hollow plastic ball
  paddle: [0.12, BALL, ring([[1180, 0.8, 56], [2080, 0.36, 80], [3150, 0.18, 110], [610, 0.3, 60]], { bend: 0.06 }), hiss(2500, 8500, 0.28, 480)],
  plastic: [0.07, BALL - 5, ring([[1720, 0.6, 115], [2650, 0.36, 140], [900, 0.35, 110], [4100, 0.15, 180]]), hiss(3000, 9000, 0.2, 520)],
  // volleyball: forearms, fingertips, an open hand, two pairs of hands, sand, a big loose net
  pass: [0.15, BALL - 2, ring([[210, 0.6, 46], [430, 0.55, 56], [760, 0.34, 76]], { soft: 0.0012, bend: 0.25 }), hiss(500, 2400, 0.7, 115, { soft: 0.0012 })],
  set: [0.12, BALL - 6, ring([[320, 0.4, 60], [690, 0.36, 80]], { soft: 0.003 }), hiss(1200, 4600, 0.55, 150, { soft: 0.003 })],
  spike: [0.26, BALL + 3, ring([[260, 0.9, 30], [560, 0.6, 42], [1050, 0.4, 55], [1700, 0.2, 75]], { bend: 0.35 }), hiss(900, 8000, 1.2, 85, { soft: 0.0001 }), hiss(400, 1600, 0.3, 24)],
  block: [0.2, BALL + 1, ring([[330, 0.7, 50], [700, 0.5, 64]], { bend: 0.2 }), hiss(700, 5500, 0.8, 130), ring([[290, 0.6, 50], [610, 0.4, 64]], { at: 0.014 }), hiss(700, 5500, 0.6, 120, { at: 0.014 })],
  sand: [0.26, BALL - 1, ring([[92, 0.7, 28], [190, 0.35, 36]], { soft: 0.004 }), hiss(260, 1500, 1, 30, { soft: 0.004 }), bits(60, 0.2, 2600, 7600, 0.13, { len: 0.002 })],
  scuff: [0.18, BALL - 9, hiss(600, 3200, 0.8, 34, { soft: 0.012 }), bits(26, 0.13, 2600, 7000, 0.12, { len: 0.002 })],
  mesh: [0.3, BALL - 1, hiss(380, 1700, 0.6, 22, { soft: 0.005 }), bits(34, 0.2, 1500, 6200, 0.3), ring([[118, 0.5, 26]], { soft: 0.003 })],
  // basketball: rubber on asphalt with the ping of the air inside, a steel ring, the board and its bolts, cords
  dribble: [0.2, BALL - 3, ring([[118, 0.9, 28], [236, 0.5, 36], [655, 0.42, 24], [1310, 0.18, 32], [1965, 0.08, 45]], { soft: 0.0008 }), hiss(700, 3200, 0.36, 240)],
  rim: [0.6, BALL + 1, ring([[438, 0.5, 9], [1012, 0.46, 7.5], [1655, 0.36, 9], [2570, 0.25, 12], [3730, 0.15, 16], [185, 0.5, 40]]), hiss(2000, 8500, 0.4, 280)],
  board: [0.24, BALL, ring([[142, 0.7, 24], [310, 0.6, 28], [690, 0.42, 32], [1240, 0.26, 36], [2050, 0.1, 50]], { soft: 0.0008 }), hiss(600, 2800, 0.5, 140), ring([[2400, 0.12, 80], [3300, 0.08, 95]], { at: 0.04 }), ring([[2250, 0.08, 80]], { at: 0.068 })],
  swish: [0.36, BALL + 1, hiss(1900, 8800, 1, 17, { soft: 0.03 }), hiss(2600, 9000, 0.7, 34, { at: 0.13, soft: 0.012 }), bits(18, 0.16, 1700, 5200, 0.12)],
  // bowling: a heavy ball on boards, the crash, single pins, the gutter, the machine
  laid: [0.2, BALL, ring([[96, 0.8, 22], [205, 0.6, 28], [455, 0.5, 36], [830, 0.26, 48]], { soft: 0.001 }), hiss(400, 2000, 0.45, 120)],
  roll: [1.9, BALL - 8, hiss(90, 420, 1, 0.55, { soft: 0.12, wob: 0.45, hz: 7.5 }), hiss(420, 1250, 0.42, 0.75, { soft: 0.12, wob: 0.6, hz: 7.5 }), bits(26, 1.7, 500, 1100, 0.14, { len: 0.012 })],
  crash: [0.62, BALL + 4, ring([[125, 0.9, 18], [272, 0.65, 24]]), hiss(700, 6500, 0.8, 55), ...Array.from({ length: 13 }, (_, i) => ring(MAPLE, { at: i < 3 ? i * 0.004 : (i - 2) * 0.029, v: 0.95 * 0.89 ** i, k: [1, 0.86, 1.15, 0.94, 1.22, 0.9, 1.06, 0.82, 1.17, 0.97, 1.1, 0.88, 1.03][i] }))],
  pin1: [0.13, BALL - 2, ring(MAPLE), hiss(2500, 8500, 0.3, 460)], pin2: [0.13, BALL - 2, ring(MAPLE, { k: 1.14 }), hiss(2800, 9000, 0.26, 460)], pin3: [0.15, BALL - 2, ring(MAPLE, { k: 0.87 }), hiss(2200, 8000, 0.3, 420)],
  gutter: [0.75, BALL, ring([[165, 0.8, 20], [350, 0.6, 24], [720, 0.34, 32]], { soft: 0.0015 }), hiss(260, 1000, 0.75, 5.5, { soft: 0.02, wob: 0.55, hz: 9 }), ring([[180, 0.4, 24], [390, 0.3, 28]], { at: 0.12 })],
  sweeper: [0.55, BALL - 10, hiss(300, 1300, 1, 2.2, { soft: 0.05, wob: 0.5, hz: 52 }), ring([[480, 0.5, 40], [1150, 0.3, 60]], { at: 0.4, v: 1.4 })],
  rack: [0.3, BALL - 8, ...Array.from({ length: 10 }, (_, i) => ring(MAPLE, { at: 0.004 + ((i * 7) % 10) * 0.0095, v: 0.5 + ((i * 3) % 5) * 0.1, k: 0.8 + ((i * 3) % 7) * 0.05 }))],
};
export function impacts(wav, SR) { // makes them all, returns what they are like
  const L = []; for (const [n, [secs, want, ...layers]] of Object.entries(SOUNDS)) {
    s = [...n].reduce((q, c) => (q * 31 + c.charCodeAt(0)) >>> 0, 7); let a = new Float32Array(Math.round(secs * SR)); for (const l of layers) l(a, SR);
    let g = 10 ** ((want - loud(phone(a, SR), SR)) / 20); for (let r = 0; r < 4; r++) { const b = a.map((v) => Math.tanh(v * g)); g *= 10 ** ((want - loud(phone(b, SR), SR)) / 20); } // set the loudness; peaks are rounded off, not cut
    a = a.map((v, i) => Math.tanh(v * g) * Math.min(1, (a.length - i) / (SR * 0.012))); wav(n, a); L.push([n, a]);
  } return L;
}
