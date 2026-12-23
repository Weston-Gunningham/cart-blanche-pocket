import path from 'node:path'; import { fileURLToPath } from 'node:url'; import { Img } from './px.mjs'; import { peopleSheet, ballSheet } from './people.mjs'; import { cartSheet, rider } from './cart.mjs';
const d = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'project'), people = peopleSheet().save(d + '/art/people.png'), carts = cartSheet().save(d + '/art/carts.png'); cartSheet(true).save(d + '/art/carts2.png'); ballSheet().save(d + '/art/balls.png');
// app icon: a rider on felt
const k = new Img(48, 48, '#42b264'); for (let y = 0; y < 48; y++) for (let x = 0; x < 48; x++) if ((y >> 3) % 2) k.set(x, y, '#3aa65a');
k.oval(7, 40, 5.5, 5.5, '#1a1c2c').oval(7, 40, 4.4, 4.4, '#f8f8f0').blit(rider(people, carts, 3, 0, { hat: 1 }, ['#e2443b', '#a3262e', '#ff8a7a']).swap([140, 1, 254, 255], '#e0906a'), 6, -1); k.up(4).save(d + '/icon.png');
