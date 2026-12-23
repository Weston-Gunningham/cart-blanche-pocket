// Pretend friends who join a room and climb into the owner's cart, for looking at a full cart. Needs `npm start` running.
// node tests/friend.mjs <room> [how many] [seconds]
import WebSocket from 'ws';
const [room = 'TEST', many = '1', secs = '60'] = process.argv.slice(2), L = [{ s: 0, h: 4, hc: 2, sh: 4, hat: 6, hatc: 3 }, { s: 2, h: 3, hc: 3, sh: 7, hat: 5, hatc: 5 }, { s: 3, h: 2, hc: 1, sh: 1, hat: 0, hatc: 0 }], N = ['Cleo', 'Dex', 'Bo'];
for (let i = 0; i < Math.min(3, +many); i++) {
  const ws = new WebSocket('ws://localhost:8791/ws'), say = (d) => ws.send(JSON.stringify({ t: 'm', d })), here = () => { say({ k: 'me', n: N[i], l: L[i] }); say({ k: 's', x: 0, y: 0, r: 0, c: ids[0], ct: i + 1 }); }; let ids = [];
  ws.on('open', () => ws.send(JSON.stringify({ t: 'hi', room, id: 'pretend' + i + i })));
  ws.on('message', (b) => { const m = JSON.parse(b); if (m.t === 'no') { console.log('No:', m.why); process.exit(1); } if (m.t === 'in') { ids = m.ids; here(); console.log(N[i], 'is in'); } if (m.t === 'join') { ids.push(m.id); here(); } if (m.t === 'left') ids = ids.filter((x) => x !== m.id); });
}
setTimeout(() => process.exit(0), +secs * 1000);
