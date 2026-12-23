# Cart Blanche Pocket | code map

Godot 4.7 game in `project/`, plus Node tools that draw all its art and a small Node server.

| Path | What it does |
|---|---|
| `project/src/main.gd` | The running game: modes, camera, talking, duels, shop, doors, menus, online messages, scoreboard. The autopilot for tests is near the end |
| `project/src/golf/` | `hole.gd` reads holes and moves the ball. `hobj.gd` gimmicks. `nav.gd`, `brain.gd` how rivals find a line and how badly each level misses (`TIERS`) |
| `project/src/match/` | `golfer.gd` one player, `round.gd` a game over some holes, `net.gd` the link to the server |
| `project/src/world/` | `world.gd` the map and where you can stand, `walker.gd` people and carts, moving in any direction, `scene.gd` everything drawn above the ground |
| `project/src/ui/` | Panels, menus, card, map, wild balls, and every line of dialogue in `words.gd` |
| `project/src/core/` | `controls.gd` the invisible thumb stick, taps, keys and the few floating buttons. Saving, sound, character and cart looks |
| `project/data/courses/*.txt` | The 90 holes, drawn as text. Letters are listed in `CODE` in `hole.gd` |
| `project/data/par/*.txt` | Written by `project/tests/bake.gd`. Never edit |
| `project/data/world.*`, `project/art/`, `project/audio/` | Written by `npm run art`. Never edit |
| `tools/` | The art, map and sound makers, and `build.mjs` |
| `build/web/` | The finished game, kept in git because the host has no Godot. Written by `build.mjs` |
| `server.mjs` | Serves `build/web` and passes messages between players in a room at `/ws` |

## Rules

- `hole.gd` must give the same roll for the same hole, shot and clock on every device. Online shots are replayed, not sent frame by frame. No randomness or real time in it.
- Moving obstacles read the shared clock only.
- No on-screen pad, no handheld frame, nothing locked to four directions. The owner turned that down.
- The world is drawn at full screen sharpness. Put moving things through `snug` in `scene.gd` so they glide.
- Everything in `_message` came from another phone. Check it with `num` and `Look.clean`.
- Riding along: a phone says whose cart its player is in (`c` and `ct` in the `s` message) and `_seats` in `main.gd` works out the rest. Nobody asks or hands out seats. If the driver is gone or on foot, the passenger gets out by themself.
- Anything that moves your own player somewhere else must take them out of a friend's cart first: `hop_out`, or `me.ride = ""` when they are put down elsewhere.
- Friends are shown a fifth of a second late (`heard` and `_trail` in `walker.gd`), so an uneven connection still looks even. A passenger's picture is locked to the driver, so any jerk there shakes the whole screen.
- No fresh circles, arcs or polygons in busy drawing. Use `disc`, `hoop` and `shade` in `scene.gd`, which keep small stamps. Fresh curves doubled the frame time.
- After changing a hole: `node tools/world.mjs`, then for that course `./g.sh --headless --path project -s res://tests/bake.gd -- <0-4>`, then `npm run test:play`, then look at it.
- After adding a script with a new `class_name`: `./g.sh --headless --path project --import`.
- A new version changes the holes for everyone, so friends must be on the same version.
- The game must start over plain http too, for phones on the same Wi-Fi. `build.mjs` patches the engine's audio for that and stops if the engine text has changed.
- Pushing `main` changes the live game. Commit a release build with it (`npm run build`), never a debug one.
- All art is original. No characters, names or tiles from other games.

## Debugging

`node tools/build.mjs debug`, open the game on localhost, then in the browser console `pocket("me.tile")` reads or calls anything in `main.gd`. `await import('/dev.js')` adds key and finger helpers. Run `npm run build` afterwards to go back to the small version.

GDScript trap: on one line, `if a: if b: x; return` puts the `return` inside the second `if`, an `else` on the next line belongs to that second `if` too, and a one-line `func(): a; b` takes everything after it.
