// The relay and the file server, on a spare port. npm test
import { test, before, after } from 'node:test'; import assert from 'node:assert/strict'; import { spawn } from 'node:child_process'; import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url'; import WebSocket from 'ws';
const R = path.join(path.dirname(fileURLToPath(import.meta.url)), '..'), PORT = 8793, U = `http://localhost:${PORT}`; let srv;
before(async () => { srv = spawn(process.execPath, ['server.mjs'], { cwd: R, env: { ...process.env, PORT } }); await new Promise((ok, no) => { srv.stdout.once('data', ok); srv.once('exit', () => no(new Error('server stopped'))); }); });
after(() => srv.kill());
class Phone { // one player
  constructor(id) { this.id = id; this.got = []; this.wait = []; }
  open(room, make = false) { return new Promise((ok, no) => { this.ws = new WebSocket(`ws://localhost:${PORT}/ws`); this.ws.on('error', no); this.ws.on('open', () => this.ws.send(JSON.stringify({ t: 'hi', room, id: this.id, make }))); this.ws.on('message', (b) => { const m = JSON.parse(b); this.got.push(m); this.wait = this.wait.filter(([f, r]) => !(f(m) && (r(m), true))); }); this.next((m) => m.t === 'in' || m.t === 'no').then(ok, no); }); }
  next(f) { const h = this.got.find((m) => !m.seen && f(m)); if (h) { h.seen = 1; return Promise.resolve(h); } return new Promise((r, no) => { const t = setTimeout(() => no(new Error('nothing came')), 3000); this.wait.push([f, (m) => { m.seen = 1; clearTimeout(t); r(m); }]); }); }
  say(d, to) { this.ws.send(JSON.stringify({ t: 'm', d, to })); }
  close() { this.ws.close(); }
}
test('serves the game, squeezed when the browser allows it', async () => {
  assert.equal((await fetch(U + '/health')).status, 200); const r = await fetch(U + '/'); assert.equal(r.status, 200); assert.match(await r.text(), /Sports World/);
  assert.equal((await fetch(U + '/', { headers: { 'if-none-match': r.headers.get('etag') } })).status, 304);
  if (fs.existsSync(path.join(R, 'build/web/index.wasm.br'))) assert.equal((await fetch(U + '/index.wasm', { method: 'HEAD', headers: { 'accept-encoding': 'br' } })).headers.get('content-encoding'), 'br');
});
test('never leaves its own folder', async () => { for (const p of ['/../server.mjs', '/..%2fserver.mjs', '/%2e%2e/package.json', '/..%5cserver.mjs', '/nope']) assert.ok([400, 403, 404].includes((await fetch(U + p)).status), p); });
test('friends meet, talk, and hear who leaves', async () => {
  const a = new Phone('aaaaaa1'), b = new Phone('bbbbbb2'), c = new Phone('cccccc3'); assert.deepEqual((await a.open('TEST', true)).ids, ['aaaaaa1']);
  assert.deepEqual((await b.open('test')).ids, ['aaaaaa1', 'bbbbbb2']); assert.equal((await a.next((m) => m.t === 'join')).id, 'bbbbbb2'); await c.open('TEST');
  a.say({ k: 'e', e: '!' }); assert.deepEqual((await b.next((m) => m.t === 'm')).d, { k: 'e', e: '!' }); assert.equal((await c.next((m) => m.t === 'm')).f, 'aaaaaa1');
  b.say({ k: 'only' }, 'cccccc3'); await c.next((m) => m.t === 'm' && m.d.k === 'only'); assert.ok(!a.got.some((m) => m.t === 'm' && m.d.k === 'only'));
  b.close(); assert.equal((await a.next((m) => m.t === 'left')).id, 'bbbbbb2'); a.close(); c.close();
});
test('turns away wrong codes, bad ids, a fifth player and a second owner', async () => {
  const p = [1, 2, 3, 4, 5].map((n) => new Phone('player' + n)); assert.equal((await p[0].open('ZZZZ')).why, 'missing'); await p[0].open('FULL', true); for (const q of p.slice(1, 4)) assert.equal((await q.open('FULL')).t, 'in');
  assert.equal((await p[4].open('FULL')).why, 'full'); assert.equal((await p[4].open('FULL', true)).why, 'taken'); assert.equal((await new Phone('<b>').open('FULL')).why, 'bad'); for (const q of p) q.close();
});
test('a phone that drops can come back as itself', async () => {
  const a = new Phone('stayer1'), b = new Phone('dropper'); await a.open('BACK', true); await b.open('BACK'); b.ws.terminate(); await a.next((m) => m.t === 'left'); const r = await new Phone('dropper').open('BACK'); assert.deepEqual(r.ids, ['stayer1', 'dropper']); a.close();
});
test('nonsense and floods do not stop it', async () => {
  const a = new Phone('flooder'), b = new Phone('witness'); await a.open('NOIS', true); await b.open('NOIS'); a.ws.send('{not json'); a.ws.send('null'); a.ws.send('[]'); for (let i = 0; i < 400; i++) a.say({ k: 'x', i }); await new Promise((r) => setTimeout(r, 500));
  const n = b.got.filter((m) => m.t === 'm').length; assert.ok(n > 20 && n < 200, String(n)); assert.equal((await fetch(U + '/health')).status, 200); a.close(); b.close();
});
