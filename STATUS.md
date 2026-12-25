# Status | 2026-12-25

Third version: the game is now called Sports World. New are tennis, pickleball, beach volleyball, HORSE and bowling, a map 1.7 times as big, slightly more realistic graphics, and trees you can walk through but not drive through.

**Live** at https://cart-blanche-pocket.onrender.com since 2026-12-25 (commit `b7ecc11`). Checked there: every file is the same as in the build, two players meet and talk in a room, and the title screen starts at phone size without errors.

## Checked in this version

| What | Result |
|---|---|
| `npm test` | 6 of 6 pass: files served safely, rooms, wrong codes, a fifth player, coming back after a drop, floods |
| Trees (`npm run test:trees`) | 60 belts of trees all over the map, up to 14 tiles deep: always through on foot, never in with a cart |
| Riding in each other's carts on the new map (`npm run test:rides`) | 148 of 148 checks pass |
| All 90 golf holes on the new map (`npm run test:play`) | All finished in real matches against one rival at a time, no errors |
| Golf online, two real copies through the server | Same scorecards after three holes, with a host that sends nonsense and leaves partway |
| The other five sports through the server | Whole matches with two to four copies, the same score on every one, also with a host who drops out and returns and a phone that sleeps |
| The other five sports between separate programs (`npm run test:pair`) | Two copies with clocks 6 and 12 seconds apart play the end of a match in each sport: the same result on both, twice |
| The other five sports on an uneven connection (`npm run test:matches`) | 50 of 50 matches end with the same winner and score on every phone in them. Phones lose the line and come back early or late, sleep, stall, leave for good, send nonsense, or are busy when invited |
| In the browser, with pretend fingers | Playing points in all five sports, menus, doubles, the bowling hall, the map, the player card, an old save after the new name, the cart at the trees and walking on through |
| Screens | Phone upright, phone sideways, desktop |
| Speed | At phone size in the browser, a frame takes as much work in every sport as walking through town, 4 to 7 ms on a computer that is not busy. The title screen takes as long as the live version's. Not measured on a phone |

## How hard the rivals are

Measured with a pretend thumb that plays decently (`npm run test:sports`). Share of points or matches it wins:

| Rival | Tennis | Pickleball | Volleyball | HORSE, matches | Bowling, matches |
|---|---|---|---|---|---|
| Wobbles | 87 % | 85 % | 85 % | 12 of 12 | 16 of 16 |
| Dents | 79 % | 73 % | 66 % | 12 of 12 | 13 of 16 |
| The Duchess | 49 % | 57 % | 43 % | 8 of 12 | 10 of 16 |
| Cupzilla | 36 % | 45 % | 36 % | 4 of 12 | 3 of 16 |

Golf has not changed. Average shots per course with full thinking time: Wobbles 57, Dents 49, The Duchess 38, Cupzilla 30. Course pars add up to 38 to 43.

## Checked in earlier versions, not again

| What | Result |
|---|---|
| Full 18-hole matches against all four rivals | Five of five finished, no errors |
| First-time intro, outfit screen, name keyboard, shop counter, parcels, taxi, ball bag, wild balls | Worked in the browser |
| Opened by network address, as a phone on the same Wi-Fi would | Starts, plays sounds, opens an online room. Checked from this computer, not from a phone |
| An iPhone notch and home bar made up for the test | Buttons keep clear of them |
| Sound | Effects play, and tunes start again when they end |

## Not checked

See [KNOWN-ISSUES](KNOWN-ISSUES.md). The main ones are a real phone, sound by ear, and people on different networks.
