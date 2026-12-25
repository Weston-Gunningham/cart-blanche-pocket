# Sports World

A retro, top-down sports game made with Godot. You are a tiny person in a huge park with a town in the middle. Walk it on foot or hop in your cart, and play whatever you come across. It began as Cart Blanche Pocket, a 2D version of [Cart Blanche](https://github.com/Weston-Gunningham/cart-blanche). The folder, the repo and the web address still have that name.

| Sport | Where | How you play |
|---|---|---|
| Minigolf | Five courses of 18 holes all around the map | Walk up to your ball, pull back, let go |
| Tennis | Racket Gardens, north of town | One against one or doubles. First to three games |
| Pickleball | Racket Gardens | Small court, slow ball, and a kitchen you may not volley from. First to eleven |
| Beach volleyball | Sunny Sands, east | Two against two: pass, set, spike, block. First to eleven |
| HORSE | Hoop Street, west | Make a shot, and everyone else has to copy it or take a letter. Trick shots too |
| Bowling | Thunder Lanes, in town | Ten pins, five or ten frames, everyone on their own lane |

- Play the computer at four levels in every sport: Wobbles, Dents, The Duchess, Cupzilla.
- Play up to three friends online with a four-letter room code or an invite link, against each other or on one team.
- Ride in each other's carts online. Two in front, two on the roof.
- On foot you push straight through trees and hedges. A cart has to go around.
- 40 golfers around the park challenge you when they spot you. 16 more rivals wait by the courts and the lanes, one for each sport and level. Wild golf balls hide in the tall rough: 24 to collect. 100 parcels are hidden about.
- A shop, a clubhouse, houses, five course huts, a taxi map, and hats.

## Play it

https://cart-blanche-pocket.onrender.com on any phone or computer. After a quiet spell the free host sleeps, and the first visit then takes about a minute.

## Play it on this computer

```powershell
npm start
```

Open http://localhost:8791 on this computer. `localhost` never works from a phone. A phone on the same Wi-Fi needs this computer's network address instead, in the form `http://<address>:8791`, while the server is running. Find it with `ipconfig`, under IPv4. If `build/web` is missing, run `npm run build` first.

## Controls

The picture fills the whole screen. There is no pad: your thumb is the stick, wherever it lands.

| | Phone | Keyboard and mouse |
|---|---|---|
| Walk or drive, any direction | Slide your thumb anywhere, or tap where to go | Arrows or WASD, or drag the mouse |
| Talk, read, open, go in | Tap it. Up close, a button also says what it will do | Z, Enter or Space |
| Go to your ball | Tap it, or the To my ball button | Z, Enter or Space |
| Hop in or out of the cart | The round button | X or Shift |
| Ride in a friend's cart (online) | Walk up to it and tap Ride with, or tap the cart from anywhere | C or F |
| Get out of a friend's cart | The round button | X or Shift |
| Hit a golf ball | Pull back anywhere and let go | Same with a mouse. Or left and right to turn, Z to swing, Z again to hit |
| Peek at the cup | Hold a finger still | Hold up |
| Step away from the ball | The round button | X or Shift |
| Tennis, pickleball, volleyball | One thumb runs, the other flicks the way the ball should go, right as it reaches you | Arrows to run, Z to hit, holding an arrow to aim |
| HORSE | Walk to a spot, Shoot here, then pull back and let go in the green | Hold Space, let go in the green |
| Bowling | Slide sideways to step, pull back to aim and let go | Arrows to step, hold Space and let go. X changes the curve |
| Menu, map | The two small buttons at the top | Esc, M |

To hide the browser bars: on Android the first tap does it. On an iPhone, use Share, then Add to Home Screen, and open it from there.

## Change it

Needs Godot 4.7.2 with its web export templates, and Node 20 or newer. `g.sh` runs the installed Godot. Set `GODOT` if yours is somewhere else.

```powershell
npm run art
npm run build
```

`art` redraws every picture, sound and the map from code. `build` makes the web version (about 12 MB to download).

## Put a new version online

`npm run build`, check it, commit it with `build/web`, and push `main`. The host fetches it and restarts, which interrupts anyone playing. It refuses a test build. For notes only, put `[skip render]` in the commit message and nothing restarts.

## Check it

| Command | What it does | Takes |
|---|---|---|
| `npm test` | The server and online rooms | 1 second |
| `npm run test:sports` | Plays every other sport against all four levels with a pretend thumb and says how often it wins | 1 minute |
| `npm run test:matches` | Fifty whole matches between two, three or four linked copies on an uneven connection. Phones drop out, come back, sleep, stall, leave and talk nonsense | 15 to 25 minutes |
| `npm run test:pair` | Two separate copies, each with its own clock, play the end of a match in every sport. Compares results, landing places and the sounds each one hears. Add `-- 3` for three copies or the name of a sport. Needs `npm start` running | 5 minutes |
| `npm run test:film` | Records all six sports with Godot's Movie Maker at phone size and measures how well balls and names can be seen, whether landing marks are right, and whether sounds and the quieter music come at the right moment. Films land in `shots/`. `SIZE=1013x468` for a phone on its side, `COPIES=1` with little memory. Opens windows off screen, so it needs a computer with a display | 5 minutes |
| `npm run test:trees` | Sixty belts of trees all over the map: through on foot, never in a cart | 45 seconds |
| `npm run test:rides` | Four copies in one, getting in and out of each other's carts. Add `-- seats`, `-- trouble` or `-- golf` for one part | 1 minute, or 20 seconds a part |
| `node tests/friend.mjs <room> [how many]` | Pretend friends who climb into the room owner's cart, to look at a full one | A minute |
| `npm run test:play` | Plays every golf hole in real matches. With little memory free, set `COPIES` to 3 | About 2 minutes |
| `node tests/play.mjs full` | Full 18-hole matches against all four rivals | About 4 minutes |
| `./g.sh --headless --path project -s res://tests/tiers.gd -- <0-4>` | How many shots each rival level needs on one course | 25 seconds |
| `npm run test:online` | Two copies of the game playing golf, whose host misbehaves and leaves. Needs `npm start` running | 1 minute |

See [START-HERE](START-HERE.md) to continue work. The game is made with the Godot Engine, see [LICENSES](web/licenses.txt).
