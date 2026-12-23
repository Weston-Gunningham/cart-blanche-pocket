# Status | 2026-12-22

Second version: free movement in every direction with an invisible thumb stick, and a picture that fills the phone. Live since 2026-12-22 at https://cart-blanche-pocket.onrender.com on the free Render plan, from the public repo Weston-Gunningham/cart-blanche-pocket.

Riding in friends' carts was added on 2026-12-22. It is built and committed here. Compare `git log origin/main` with `git log` to see whether it is live yet.

## Checked

| What | Result |
|---|---|
| `npm test` | 6 of 6 pass: files served safely, rooms, wrong codes, a fifth player, coming back after a drop, floods |
| All 90 holes | Reachable on foot, and finished by a simulated strong player in 7 of 7 tries each |
| Every hole in real matches | All 90 finished, one rival at a time, no errors |
| Full 18-hole matches against all four rivals | Five of five finished, no errors. Averages: Wobbles 64, Dents 48, The Duchess 38, Cupzilla 31 |
| Rival levels with full thinking time (first version; the golf itself has not changed) | Average shots per course: Wobbles 57, Dents 49, The Duchess 38, Cupzilla 30. Course pars add up to 38 to 43 |
| Two real copies online | Same scorecards after three holes, three runs out of three, with a host that sends nonsense and leaves partway |
| Riding in each other's carts (`npm run test:rides`) | 145 of 145 checks pass with four linked copies on an uneven connection: seat order, getting out, both climbing in at once, getting out in the air, taxi, zip, indoors, latecomers, nonsense, a driver whose phone dies, and drop-off at your ball in a round |
| How even a passenger's ride is | Within 1 to 4 pixels of a perfectly straight line, with messages up to 0.1 s late |
| Riding, in the browser at phone size | Two real copies through the server: the button, tapping a cart from across the grass, driving, getting out, both buttons in a round. A full cart with two pretend friends |
| Friend leaves, friend arrives late | The round goes on. The late one is told to wait for the next |
| In the browser, this version | First-time intro, menus, map, outfit screen, options, name keyboard, walking and driving, hopping a wall, going in by tapping a door, talking, being spotted, a wild ball, pulling back and letting go |
| In the browser, first version only | Hitting with keys, result screen, shop counter, parcels, taxi, golfer card, ball bag |
| Pretend fingers | Eight walking angles, a full circle in the cart, sliding along things in the way, tap to walk, tap a door, every button, pull back and let go |
| A pretend friend | Glides, faces the way they drive, and leaves cleanly |
| Opened by network address, as a phone on the same Wi-Fi would | Starts, plays sounds, opens an online room. Checked from this computer, not from a phone. Before this it refused to start |
| The live site | Opens as a new player, makes a room, an invite link brings in a second copy, both see each other walk, and a shot counts on both scoreboards. Two copies on one computer |
| Screens | Phone upright, phone sideways, desktop, and an iPhone notch and home bar made up for the test |
| Speed | About 8 to 11 ms a typical frame on this computer. The test browser itself only showed about 27 pictures a second, so smoothness on a phone is not proven |
| Sound | Effects play, and tunes start again when they end |

## Not checked

See [KNOWN-ISSUES](KNOWN-ISSUES.md). The main ones are a real phone, sound by ear, and people on different networks.
