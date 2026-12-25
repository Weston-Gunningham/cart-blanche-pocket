import path from 'node:path'; import { fileURLToPath } from 'node:url'; import { Img } from './px.mjs'; import { peopleSheet, ballSheet } from './people.mjs'; import { cartSheet, rider } from './cart.mjs';
const d = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'project'), people = peopleSheet().save(d + '/art/people.png'), carts = cartSheet().save(d + '/art/carts.png'); cartSheet(true).save(d + '/art/carts2.png'); ballSheet().save(d + '/art/balls.png');
// app icon: a rider on felt, with a basketball, a golf ball and a tennis ball
const k = new Img(48, 48, '#42b264'); for (let y = 0; y < 48; y++) for (let x = 0; x < 48; x++) if ((y >> 3) % 2) k.set(x, y, '#3aa65a');
const ball = (cx, cy, r, c) => { for (let y = Math.floor(cy - r - 1); y <= cy + r + 1; y++) for (let x = Math.floor(cx - r - 1); x <= cx + r + 1; x++) { const u = (x + 0.5 - cx) / r, v = (y + 0.5 - cy) / r, q = Math.hypot(u, v); if (q * r < r + 1) k.set(x, y, q > 1 ? '#1a1c2c' : c(u, v)); } };
k.blit(rider(people, carts, 3, 0, { hat: 1 }, ['#e2443b', '#a3262e', '#ff8a7a']), 6, -3);
ball(8, 39, 6, (u, v) => (Math.abs(u) < 0.1 || Math.abs(v) < 0.1 || Math.abs(Math.abs(u) - 0.62 - v * v * 0.35) < 0.09 ? '#7a3a18' : u + v > 0.75 ? '#c05f24' : u + v < -0.7 ? '#f8b070' : '#e8883c'));
ball(41, 41, 4.6, (u, v) => (Math.abs(Math.hypot(u - 1.25, v) - 0.95) < 0.13 || Math.abs(Math.hypot(u + 1.25, v) - 0.95) < 0.13 ? '#f8fae4' : u + v > 0.8 ? '#a4bc2c' : '#cce040'));
ball(18.5, 43.5, 2.8, (u, v) => (u + v > 0.7 ? '#cfd4d8' : '#f8f8f0')); k.up(4).save(d + '/icon.png');
