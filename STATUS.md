# Status | 2026-12-25

Fourth version: all six sports polished. Balls with a dark outline and a pale rim, shadows that follow the height, marks where a ball lands, names that keep out of each other's way, a sound of its own for every material, and music that steps back for the hits that matter.

**Live** at https://cart-blanche-pocket.onrender.com since 2026-12-25 (commit `8bce9ba`). Checked there: every file is the same as in `build/web`, the game starts without errors, and two connections in one room hear each other. No match was played on the live address.

## Checked in this version

Godot's Movie Maker filmed 20 seconds of every sport as a phone sees it (`npm run test:film`), before and after, and measured each picture.

| Upright, 468 x 1013 | Golf | Tennis | Pickleball | Volleyball | HORSE | Bowling |
|---|---|---|---|---|---|---|
| Edge of the ball against the ground, before | 3.96 | 3.08 | 2.42 | 5.52 | 3.80 | 5.15 |
| after | 4.00 | 4.15 | 4.45 | 9.26 | 4.70 | 6.43 |
| Looks with names on top of each other, before | 187 of 188 | 0 | 10 of 196 | 2 | 2 | 0 |
| after | 0 of 154 | 0 | 1 of 196, by 1 % | 0 | 0 | 0 |
| Looks with a name partly off the screen, after | 0 | 0 | 0 | 0 | 0 | 0 (57 before) |

The numbers for edges are contrast ratios: 1 is invisible, 3 is what signs and buttons should have. The golf ball was fine before and has hardly changed. Sideways (1013 x 468) gives nearly the same: edges 3.92 to 8.44, one look in pickleball and one in HORSE with names touching by 2 % or less.

| What | Result |
|---|---|
| Landing marks against where the ball lands | On the spot in every landing filmed. The ring closes within 33 ms |
| Sound against picture | Knocks are heard 0 to 12 ms after their frame as a rule. Quiet ones, like a dribble while walking, pins under the crash or rivals on other lanes, are too soft for the test to find |
| Music | Steps back 6.5 to 9 dB and is back within a second |
| The five other sports on an uneven connection (`npm run test:matches`) | 49 of 50 in one go. The other one, HORSE with a friend who comes back late, failed because the test looked at the friend's name too early. Test corrected, then 4 of 4 |
| Between separate programs through the real server (`npm run test:pair`) | Same result in all five. Knocks 1 to 37 ms apart as a rule, 434 at most. 4 of 158 were on one phone only, or too far apart to match. Landing marks at most 0.02 dots apart, never in here and out there |
| All 90 golf holes (`npm run test:play`) | All finished, after a fix. See below |
| Golf online, two real copies | Same scorecards after three holes |
| Rides, trees, server | 148 of 148, 60 of 60, 6 of 6 |
| Rivals (`npm run test:sports`) | Same order as in the table below. A smaller sample this time |
| Speed in the browser | As fast as the third version side by side on the same busy computer: walking 6 ms (7 before), tennis 7 to 8 (8), volleyball 8 (8), HORSE 7 (9), bowling 11 (11) |

Bug found by the golf test, older than this version: whoever stood on their ball's square, but at its far edge, got no reaction from "To my ball". Fixed: 5 of 126 places before, none after.

## Checked in the third version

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
