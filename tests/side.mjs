// Runs the tests of the other sports side by side: node tests/side.mjs <sports|matches>. Needs Godot.
// Some of them only: node tests/side.mjs matches "tennis 2" "bowl 4 busy"
// Two at a time. COPIES=3 is quicker, if the computer has memory to spare.
import { spawn } from 'node:child_process'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
const R = path.join(path.dirname(fileURLToPath(import.meta.url)), '..'), LIMIT = 420_000;
const JOBS = {
  sports: ['tennis 0123 60', 'pickle 0123 60', 'volley 0123 60', 'tennis 02 60 2', 'hoops 0123 4', 'bowl 0123 4'], // sport, levels, how many points or matches, 2 for doubles
  matches: ['tennis 2', 'pickle 2', 'volley 2', 'hoops 2', 'bowl 2', 'tennis 4', 'tennis 2 drop', 'bowl 4 drop', 'hoops 3 drop', 'volley 4 host', 'pickle 2 host', 'hoops 2 host', 'bowl 3 host',
    'volley 3 gone', 'hoops 2 gone', 'pickle 3 gone', 'tennis 2 junk', 'volley 2 junk', 'hoops 2 junk', 'bowl 2 junk', 'pickle 4 junk',
    'tennis 2 sleep', 'pickle 2 sleep', 'volley 4 sleep', 'hoops 2 sleep', 'bowl 3 sleep', 'tennis 2 nap', 'hoops 3 nap', 'bowl 2 nap',
    'tennis 2 long', 'volley 3 long', 'hoops 2 long', 'bowl 3 long', 'pickle 2 stall', 'tennis 3 stall', 'hoops 2 stall', 'bowl 2 stall',
    'tennis 2 apart', 'volley 4 apart', 'hoops 3 apart', 'bowl 3 apart', 'pickle 2 late', 'hoops 2 late', 'bowl 3 late', 'tennis 3 away', 'bowl 2 away', 'hoops 3 away',
    'volley 2 busy', 'tennis 3 busy', 'bowl 4 busy'], // sport, phones, what goes wrong
};
const what = process.argv[2], jobs = process.argv.length > 3 && JOBS[what] ? process.argv.slice(3) : [...(JOBS[what] || [])]; let bad = 0; if (!jobs.length) { console.log('node tests/side.mjs <sports|matches>'); process.exit(1); }
const run = (job) => new Promise((done) => {
  const t0 = Date.now(), p = spawn('bash', ['g.sh', '--headless', '--path', 'project', '-s', `res://tests/${what}.gd`, '--', ...job.split(' ')], { cwd: R }); let s = '';
  p.stdout.on('data', (d) => (s += d)); p.stderr.on('data', (d) => (s += d)); const stop = setTimeout(() => p.kill(), LIMIT);
  p.on('close', (code) => {
    clearTimeout(stop); const lines = s.split('\n').map((l) => l.trim()), said = lines.filter((l) => / level \d|^MATCH|^HEARD/.test(l)), errs = [...new Set(lines.filter((l) => /^WRONG|SCRIPT ERROR|res:\/\/src/.test(l)))], ok = code === 0 && said.length > 0 && !errs.length; if (!ok) bad++;
    console.log(ok ? 'ok  ' : 'BAD ', job, `(${Math.round((Date.now() - t0) / 1000)} s)`, what === 'sports' ? '\n     ' + said.map((l) => l.replace(/, \{.*/, '')).join('\n     ') : said.filter((l) => /^HEARD/.test(l)).map((l) => '\n     ' + l).join('')); if (!ok) console.log('     ' + (errs.length ? errs.slice(0, 8).join('\n     ') : 'stopped early, code ' + code)); done();
  });
});
const n = Number(process.env.COPIES) || 2; await Promise.all(Array.from({ length: n }, async () => { while (jobs.length) await run(jobs.shift()); }));
console.log(bad ? bad + ' failed' : 'All right'); process.exit(bad ? 1 : 0);
