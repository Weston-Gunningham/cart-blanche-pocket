// Plays real matches by itself, eight times faster than life, five copies at once (COPIES=3 for a computer that is short of memory). Needs Godot.
// node tests/play.mjs            every hole of every course, against one rival (about 2 minutes)
// node tests/play.mjs full       one 18-hole match per course against all four rivals (about 4 minutes)
import { spawn } from 'node:child_process'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
const R = path.join(path.dirname(fileURLToPath(import.meta.url)), '..'), full = process.argv[2] === 'full', jobs = [];
for (let c = 0; c < 5; c++) if (full) jobs.push([`${c},0,17,0,1,2,3`, 18]); else for (let h = 0; h < 18; h += 6) jobs.push([`${c},${h},${h + 5},${(c + h / 6) % 4}`, 6]);
let bad = 0; const names = {};
const run = ([a, n]) => new Promise((done) => { const p = spawn('bash', ['g.sh', '--headless', '--path', 'project', '--', '--auto=' + a, '--for=' + (full ? 330 : 150)], { cwd: R }); let s = ''; p.stdout.on('data', (d) => (s += d)); p.stderr.on('data', (d) => (s += d));
  p.on('close', () => { const cards = s.split('\n').filter((l) => l.startsWith('CARD')), errs = s.split('\n').filter((l) => /SCRIPT ERROR|res:\/\/src/.test(l)), ok = cards.length === n && s.includes('DONE') && !errs.length; if (!ok) bad++; const last = cards.at(-1) || ''; for (const m of last.matchAll(/\["([^"]+)", \[[^\]]*\], (\d+)\]/g)) (names[m[1]] ||= []).push(+m[2]); console.log(ok ? 'ok  ' : 'FAIL', a, `${cards.length}/${n} holes`, [...last.matchAll(/\["([^"]+)", \[[^\]]*\], (\d+)\]/g)].map((m) => `${m[1]} ${m[2]}`).join(', '), errs[0] || ''); done(); }); });
await Promise.all(Array.from({ length: Number(process.env.COPIES) || 5 }, async () => { while (jobs.length) await run(jobs.shift()); }));
if (full) for (const k in names) console.log(k, 'averages', (names[k].reduce((a, b) => a + b, 0) / names[k].length).toFixed(0)); console.log(bad ? bad + ' failed' : 'All finished'); process.exit(bad ? 1 : 0);
