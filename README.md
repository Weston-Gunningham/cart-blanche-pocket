# Cart Blanche Pocket

A retro, top-down version of [Cart Blanche](https://github.com/Weston-Gunningham/cart-blanche), made with Godot. You are a tiny person in a huge minigolf park. Walk it on foot or hop in your cart. Walk up to your ball and you take your stance.

- Five courses of 18 holes, all standing in one park: Windmill Meadows, Snack Attack, Shipwreck Shores, Dino Dig, Glow Galaxy.
- Play the computer at four levels: Wobbles, Dents, The Duchess, Cupzilla. Or all of them, or nobody.
- Play up to three friends online with a four-letter room code or an invite link.
- Ride in each other's carts online. Two in front, two on the roof.
- 40 golfers around the park challenge you when they spot you. Wild golf balls hide in the tall rough: 24 to collect. 70 parcels are hidden about.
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
| Hit | Pull back anywhere and let go | Same with a mouse. Or left and right to turn, Z to swing, Z again to hit |
| Peek at the cup | Hold a finger still | Hold up |
| Step away from the ball | The round button | X or Shift |
| Menu, map | The two small buttons at the top | Esc, M |

To hide the browser bars: on Android the first tap does it. On an iPhone, use Share, then Add to Home Screen, and open it from there.

## Change it

Needs Godot 4.7.2 with its web export templates, and Node 20 or newer. `g.sh` runs the installed Godot. Set `GODOT` if yours is somewhere else.

```powershell
npm run art
npm run build
```

`art` redraws every picture, sound and the park map from code. `build` makes the web version (about 10 MB to download).

## Put a new version online

`npm run build`, check it, commit it with `build/web`, and push `main`. The host fetches it and restarts, which interrupts anyone playing. It refuses a test build. For notes only, put `[skip render]` in the commit message and nothing restarts.

## Check it

| Command | What it does | Takes |
|---|---|---|
| `npm test` | The server and online rooms | 1 second |
| `npm run test:rides` | Four copies in one, getting in and out of each other's carts. Add `-- seats`, `-- trouble` or `-- golf` for one part | 1 minute, or 20 seconds a part |
| `node tests/friend.mjs <room> [how many]` | Pretend friends who climb into the room owner's cart, to look at a full one | A minute |
| `npm run test:play` | Plays every hole in real matches | About 2 minutes |
| `node tests/play.mjs full` | Full 18-hole matches against all four rivals | About 4 minutes |
| `./g.sh --headless --path project -s res://tests/tiers.gd -- <0-4>` | How many shots each rival level needs on one course | 25 seconds |
| `npm run test:online` | Two copies of the game whose host misbehaves and leaves. Needs `npm start` running | 1 minute |

See [START-HERE](START-HERE.md) to continue work. The game is made with the Godot Engine, see [LICENSES](web/licenses.txt).
