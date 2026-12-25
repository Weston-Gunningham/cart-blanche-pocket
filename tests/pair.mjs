// Two or three separate copies of the game, each with its own clock like a real phone, play the end of a match in every sport through the server. All must agree on the result, on where each ball lands, and must hear the same knocks at nearly the same moment.
// Needs `npm start` running and Godot: node tests/pair.mjs [phones] [sport ...]
import { spawn } from 'node:child_process'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
const R = path.join(path.dirname(fileURLToPath(import.meta.url)), '..'), args = process.argv.slice(2), n = Number(args.find((a) => /^[234]$/.test(a))) || 2, named = args.filter((a) => /^[a-z]+$/.test(a)), sports = named.length ? named : ['tennis', 'pickle', 'volley', 'hoops', 'bowl'];
const room = 'P' + Math.random().toString(36).slice(2, 5).toUpperCase().padEnd(3, 'X'), t0 = Date.now();
const run = (i) => new Promise((done) => {
  const p = spawn('bash', ['g.sh', '--headless', '--path', 'project', '-s', 'res://tests/pair.gd', '--', room, String(i), String(n), ...sports], { cwd: R }); let s = '';
  p.stdout.on('data', (d) => (s += d)); p.stderr.on('data', (d) => (s += d)); p.on('close', () => done(s.split('\n').map((l) => l.trim())));
});
const first = run(0); await new Promise((r) => setTimeout(r, 6000)); const out = await Promise.all([first, ...Array.from({ length: n - 1 }, (_, i) => run(i + 1))]); let bad = 0; // the first one has to open the room
const list = (l, tag) => (l.find((x) => x.startsWith(tag + ' ')) || '').slice(tag.length + 1).split(' ').filter(Boolean).map((x) => x.split('@'));
function same(s) { // what the first copy heard and saw, against each of the others
  const slow = Math.min(...out.map((l) => Number(list(l, 'SPEED ' + s)[0]?.[0] || 0))), late = [], A = list(out[0], 'KNOCKS ' + s), M = new Map(list(out[0], 'MARKS ' + s).map((m) => [m[0], m])); let lost = 0, which = [], both = 0, off = 0, other = 0;
  for (const l of out.slice(1)) {
    const B = list(l, 'KNOCKS ' + s); for (const [n, t] of A) { let k = -1; B.forEach((b, i) => { if (b[0] === n && Math.abs(b[1] - t) < 0.6 && (k < 0 || Math.abs(b[1] - t) < Math.abs(B[k][1] - t))) k = i; }); if (k < 0) { lost++; which.push(`${n} at ${(t - A[0][1]).toFixed(2)} s here`); } else late.push(Math.abs(B.splice(k, 1)[0][1] - t)); } lost += B.length; which.push(...B.map(([n, t]) => `${n} at ${(t - A[0]?.[1]).toFixed(2)} s there`));
    for (const m of list(l, 'MARKS ' + s)) { const a = M.get(m[0]); if (!a) continue; both++; off = Math.max(off, Math.hypot(a[1] - m[1], a[2] - m[2])); if (a[3] !== m[3]) other++; }
  }
  late.sort((a, b) => a - b); const mid = Math.round(1000 * (late[late.length >> 1] || 0)), ok = slow < 25 || (A.length > 3 && lost <= Math.max(2, (A.length * (n - 1)) / 20) && mid < 160 && off < 1.5 && !other);
  return [ok, `${A.length} knocks heard, ${lost} on one phone only${lost ? ' (' + which.slice(0, 6).join(', ') + ')' : ''}, ${mid} ms apart as a rule and ${Math.round(1000 * (late.at(-1) || 0))} at most${both ? `, ${both} landing marks at most ${off.toFixed(2)} px apart, ${other} times in here and out there` : ''}${slow < 25 ? `. Not judged, the computer is too busy: ${slow} frames/s` : ''}`];
}
if (process.env.LOG) for (const s of sports) for (const l of out) { const k = list(l, 'KNOCKS ' + s); console.log(k.map(([n, t]) => n + ' ' + (t - list(out[0], 'KNOCKS ' + s)[0][1]).toFixed(2)).join(', ')); }
for (const s of sports) {
  const ends = out.map((l) => l.find((x) => x.startsWith('END ' + s)) || 'nothing at all'), ok = ends.every((e) => e === ends[0] && !/never|nothing/.test(e)); if (!ok) bad++;
  console.log(ok ? 'ok  ' : 'BAD ', ok ? ends[0].slice(4) : s + '\n     ' + ends.join('\n     ')); for (const l of out) console.log('       ', (l.find((x) => x.startsWith('INFO ' + s)) || '').slice(5));
  const [fine, said] = same(s); if (!fine) bad++; console.log(fine ? '       ' : 'BAD    ', said);
}
const errs = [...new Set(out.flat().filter((l) => /SCRIPT ERROR|res:\/\/src/.test(l)))]; if (errs.length) { bad++; console.log(errs.slice(0, 8).join('\n')); }
console.log(bad ? bad + ' failed' : 'All right', `(${Math.round((Date.now() - t0) / 1000)} s)`); process.exit(bad ? 1 : 0);
