// Exports the web version with the installed Godot and squeezes it. node tools/build.mjs [debug]
import { spawnSync } from 'node:child_process'; import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url'; import { squeeze } from './squeeze.mjs';
const R = path.join(path.dirname(fileURLToPath(import.meta.url)), '..'), O = path.join(R, 'build/web'), dbg = process.argv[2] === 'debug'; fs.mkdirSync(O, { recursive: true }); const t = Date.now();
const r = spawnSync('bash', ['g.sh', '--headless', '--path', 'project', dbg ? '--export-debug' : '--export-release', 'Web'], { cwd: R, encoding: 'utf8' }); const e = (r.stdout + r.stderr).split('\n').filter((l) => /SCRIPT ERROR|Parse Error|ERROR: (?!.*(leaked|in use))/.test(l)); if (e.length) console.log(e.join('\n')); if (r.status) { console.error('Export failed', r.status, r.stderr.slice(-900)); process.exit(1); }
for (const f of fs.readdirSync(path.join(R, 'web'))) fs.copyFileSync(path.join(R, 'web', f), path.join(O, f));
if (dbg) fs.copyFileSync(path.join(R, 'tools/dev.js'), path.join(O, 'dev.js')); else fs.rmSync(path.join(O, 'dev.js'), { force: true });
// Browsers keep audio worklets for https. Without one the engine would stop at start; let it play sound the plain way instead.
{ const p = path.join(O, 'index.js'); let s = fs.readFileSync(p, 'utf8'); const swap = (from, to) => { const n = s.match(new RegExp(from, 'g'))?.length; if (n !== 1) { console.error('Engine changed: expected one match for', from, 'and found', n || 0); process.exit(1); } s = s.replace(new RegExp(from), to); };
  swap('audioPositionWorkletPromise\\s*=\\s*ctx\\.audioWorklet\\.addModule\\(path\\)', () => 'audioPositionWorkletPromise=ctx.audioWorklet?ctx.audioWorklet.addModule(path):Promise.resolve()');
  swap('this\\._source\\.connect\\(this\\.getPositionWorklet\\(\\)\\)', () => '(GodotAudio.ctx.audioWorklet&&this._source.connect(this.getPositionWorklet()))'); fs.writeFileSync(p, s); }
fs.writeFileSync(path.join(O, 'build.json'), JSON.stringify({ debug: dbg }) + '\n');
const tot = squeeze(O, !dbg); console.log(`built in ${((Date.now() - t) / 1000).toFixed(0)}s${tot ? ', download ' + (tot / 1048576).toFixed(1) + ' MB' : ''}`);
