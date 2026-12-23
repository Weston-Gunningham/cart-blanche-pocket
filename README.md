# Cart Blanche Pocket

A retro, top-down version of [Cart Blanche](../CartBlanche/README.md), made with Godot. You are a tiny person in a huge minigolf park. Walk it on foot or hop in your cart. Walk up to your ball and you take your stance.

- Five courses of 18 holes, all standing in one park: Windmill Meadows, Snack Attack, Shipwreck Shores, Dino Dig, Glow Galaxy.
- Play the computer at four levels: Wobbles, Dents, The Duchess, Cupzilla. Or all of them, or nobody.
- Play up to three friends online with a four-letter room code or an invite link.
- 40 golfers around the park challenge you when they spot you. Wild golf balls hide in the tall rough: 24 to collect. 70 parcels are hidden about.
- A shop, a clubhouse, houses, five course huts, a taxi map, and hats.

## Play it on this computer

```powershell
npm start
```

Open http://localhost:8791. A phone on the same Wi-Fi can use this computer's network address with port 8791, if the firewall allows it. If `build/web` is missing, run `npm run build` first.

## Controls

| | Phone | Keyboard |
|---|---|---|
| Walk or drive | The pad, or tap where to go | Arrows or WASD |
| Talk, read, open, go to your ball | A | Z, Enter or Space |
| Hop in or out of the cart | B | X or Shift |
| Hit | Pull back anywhere and let go. Or turn with left and right, A to swing, A again to hit | Same, with a mouse or keys |
| Peek at the cup | Hold up | Hold up |
| Menu, map | The two small buttons | Esc, M |

## Change it

Needs Godot 4.7.2 with its web export templates, and Node 20 or newer. `g.sh` runs the installed Godot. Set `GODOT` if yours is somewhere else.

```powershell
npm run art
npm run build
```

`art` redraws every picture, sound and the park map from code. `build` makes the web version (about 10 MB to download).

## Check it

| Command | What it does | Takes |
|---|---|---|
| `npm test` | The server and online rooms | 1 second |
| `npm run test:play` | Plays every hole in real matches | About 2 minutes |
| `node tests/play.mjs full` | Full 18-hole matches against all four rivals | About 4 minutes |
| `./g.sh --headless --path project -s res://tests/tiers.gd -- <0-4>` | How many shots each rival level needs on one course | 25 seconds |
| `npm run test:online` | Two copies of the game whose host misbehaves and leaves. Needs `npm start` running | 1 minute |

See [START-HERE](START-HERE.md) to continue work.
