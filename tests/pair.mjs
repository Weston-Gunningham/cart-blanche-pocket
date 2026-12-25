// Two or three separate copies of the game, each with its own clock like a real phone, play the end of a match in every sport through the server. All must agree on the result.
// Needs `npm start` running and Godot: node tests/pair.mjs [phones] [sport ...]
import { spawn } from 'node:child_process'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
const R = path.join(path.dirname(fileURLToPath(import.meta.url)), '..'), args = process.argv.slice(2), n = Number(args.find((a) => /^[234]$/.test(a))) || 2, named = args.filter((a) => /^[a-z]+$/.test(a)), sports = named.length ? named : ['tennis', 'pickle', 'volley', 'hoops', 'bowl'];
const room = 'P' + Math.random().toString(36).slice(2, 5).toUpperCase().padEnd(3, 'X'), t0 = Date.now();
const run = (i) => new Promise((done) => {
  const p = spawn('bash', ['g.sh', '--headless', '--path', 'project', '-s', 'res://tests/pair.gd', '--', room, String(i), String(n), ...sports], { cwd: R }); let s = '';
  p.stdout.on('data', (d) => (s += d)); p.stderr.on('data', (d) => (s += d)); p.on('close', () => done(s.split('\n').map((l) => l.trim())));
});
const first = run(0); await new Promise((r) => setTimeout(r, 6000)); const out = await Promise.all([first, ...Array.from({ length: n - 1 }, (_, i) => run(i + 1))]); let bad = 0; // the first one has to open the room
for (const s of sports) {
  const ends = out.map((l) => l.find((x) => x.startsWith('END ' + s)) || 'nothing at all'), ok = ends.every((e) => e === ends[0] && !/never|nothing/.test(e)); if (!ok) bad++;
  console.log(ok ? 'ok  ' : 'BAD ', ok ? ends[0].slice(4) : s + '\n     ' + ends.join('\n     ')); for (const l of out) console.log('       ', (l.find((x) => x.startsWith('INFO ' + s)) || '').slice(5));
}
const errs = [...new Set(out.flat().filter((l) => /SCRIPT ERROR|res:\/\/src/.test(l)))]; if (errs.length) { bad++; console.log(errs.slice(0, 8).join('\n')); }
console.log(bad ? bad + ' failed' : 'All right', `(${Math.round((Date.now() - t0) / 1000)} s)`); process.exit(bad ? 1 : 0);
