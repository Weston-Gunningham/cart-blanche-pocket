# Sports World | code map

It used to be called Cart Blanche Pocket. The folder, the repo, the web address and the save folder still are.

Godot 4.7 game in `project/`, plus Node tools that draw all its art and a small Node server.

| Path | What it does |
|---|---|
| `project/src/main.gd` | The running game: modes, camera, talking, duels, shop, doors, menus, online messages, scoreboard. The autopilot for tests is near the end |
| `project/src/golf/` | `hole.gd` reads holes and moves the ball. `hobj.gd` gimmicks. `nav.gd`, `brain.gd` how rivals find a line and how badly each level misses (`TIERS`) |
| `project/src/sport/` | The other five sports. `games.gd` the way in and out: menus, who plays, starting online, prizes. `sport.gd` what they share. `court.gd` tennis and pickleball, with `flight.gd` for the ball in the air. `volley.gd` builds on `court.gd`. `hoops.gd` HORSE. `bowl.gd` with `rack.gd` for the pins. `athlete.gd` one player. How good each level is: `LV` in `court.gd`, `hoops.gd`, `bowl.gd` |
| `project/src/match/` | Golf: `golfer.gd` one player, `round.gd` a game over some holes, `net.gd` the link to the server |
| `project/src/world/` | `world.gd` the map and where you can stand, `walker.gd` people and carts, moving in any direction, `scene.gd` everything drawn above the ground |
| `project/src/core/sfx.gd` | Music and effects. `knock` for anything that is hit (each time a little different, tells the tests), `duck` to make the music step back |
| `project/src/ui/` | Panels, menus, card, map, wild balls, and every line of dialogue in `words.gd` |
| `project/src/core/` | `controls.gd` the invisible thumb stick, taps, keys and the few floating buttons. Saving, sound, character and cart looks |
| `project/data/courses/*.txt` | The 90 golf holes, drawn as text. Letters are listed in `CODE` in `hole.gd` |
| `project/data/par/*.txt` | Written by `project/tests/bake.gd`. Never edit |
| `project/data/world.*`, `project/art/`, `project/audio/` | Written by `npm run art`. Never edit |
| `tools/` | The art, map and sound makers, and `build.mjs`. `impacts.mjs` makes the sound of every hit out of what is hit, `audio.mjs` the tunes and the rest. `world.mjs` lays out the map, `courts.mjs` draws the courts, `tiles.mjs`, `props.mjs`, `people.mjs`, `cart.mjs` the rest |
| `project/tests/` | Tests that run inside the game. `thumbs.gd` is the pretend player with a phone, `film.gd` measures what Godot's Movie Maker records |
| `build/web/` | The finished game, kept in git because the host has no Godot. Written by `build.mjs` |
| `server.mjs` | Serves `build/web` and passes messages between players in a room at `/ws` |

## Rules

- `hole.gd` must give the same roll for the same hole, shot and clock on every device. Online shots are replayed, not sent frame by frame. No randomness or real time in it.
- Moving obstacles read the shared clock only.
- The save folder is named in `project.godot` (`custom_user_dir_name`) and still has the old name. Never change it: everybody would lose their progress.
- In the other sports, whoever hits, shoots or bowls decides what happens and tells the others. The first player in the room who is present is in charge of points and computer players (`_chief`). Messages go through `tell`, which uses `k` and `m` for itself, so no message may have its own.
- Every three seconds each phone in a match says how far it is (`_pulse` in `sport.gd`). Whoever has fallen behind asks the one in charge and takes over the whole score. A phone that says nothing for 12 seconds is played by the computer until it is back. If two phones lost each other and both played on, `weight` decides whose match counts. A new sport needs `_key`, `_save`, `_load` and `_settle` for this.
- Tests set `Save.file = ""` before anything else, so they never read or write a real save.
- Trees and hedges are walk code 5: open on foot, closed to carts. Ask `world.woods`.
- No on-screen pad, no handheld frame, nothing locked to four directions. The owner turned that down.
- The world is drawn at full screen sharpness. Put moving things through `snug` in `scene.gd` so they glide.
- Everything in `_message` came from another phone. Check it with `num` and `Look.clean`.
- Riding along: a phone says whose cart its player is in (`c` and `ct` in the `s` message) and `_seats` in `main.gd` works out the rest. Nobody asks or hands out seats. If the driver is gone or on foot, the passenger gets out by themself.
- Anything that moves your own player somewhere else must take them out of a friend's cart first: `hop_out`, or `me.ride = ""` when they are put down elsewhere.
- Friends are shown a fifth of a second late (`heard` and `_trail` in `walker.gd`), so an uneven connection still looks even. A passenger's picture is locked to the driver, so any jerk there shakes the whole screen.
- No fresh circles, arcs or polygons in busy drawing. Use `disc`, `hoop` and `shade` in `scene.gd`, which keep small stamps. Fresh curves doubled the frame time.
- After changing a sport or a level: `npm run test:sports`, `npm run test:matches` and `npm run test:pair`, then look at it upright and sideways.
- A ball in a match is drawn with `ball(...)` and its landing place marked with `lands(...)`, both in `sport.gd`. They bring the shadow, the rim and the closing ring. Not on your own.
- Names and words over people go through `say` in `scene.gd`, never `draw_string`. `_names` finds them places where they cover neither each other, a ball, the score nor a button.
- Something is hit: `knock(sound, loudness, pitch, dB, seconds)`. Give dB only for the hits that matter: that is how far the music steps back.
- What a friend does arrives a moment late. A sound that a friend can still prevent waits for word (`_doubt` in `court.gd`), or phones hear different things.
- After changing how a sport looks or sounds: `npm run test:film`, also with `SIZE=1013x468`, and look at the stills in `shots/`.
- After changing the map: `npm run test:trees` and `npm run test:rides`.
- After changing a hole: `node tools/world.mjs`, then for that course `./g.sh --headless --path project -s res://tests/bake.gd -- <0-4>`, then `npm run test:play`, then look at it.
- After adding a script with a new `class_name`: `./g.sh --headless --path project --import`.
- A new version changes the holes for everyone, so friends must be on the same version.
- The game must start over plain http too, for phones on the same Wi-Fi. `build.mjs` patches the engine's audio for that and stops if the engine text has changed.
- Pushing `main` changes the live game. Commit a release build with it (`npm run build`), never a debug one.
- All art is original. No characters, names or tiles from other games.

## Debugging

`node tools/build.mjs debug`, open the game on localhost, then in the browser console `pocket("me.tile")` reads or calls anything in `main.gd`. `await import('/dev.js')` adds key and finger helpers. Run `npm run build` afterwards to go back to the small version.

GDScript trap: on one line, `if a: if b: x; return` puts the `return` inside the second `if`, an `else` on the next line belongs to that second `if` too, and a one-line `func(): a; b` takes everything after it.
