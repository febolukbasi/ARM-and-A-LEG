# AN ARM AND A LEG

A first-person 3D game about gambling with body parts, for solo play or 2-6 friends online. Made in Godot 4.

**Status: early but playable.** You wake up at the casino table, play Flesh Poker with your own body parts, then walk or drive around one block with a casino, your apartment, a diner and a courthouse, help people, work, sell parts, stand trial, and avoid the police. Works alone or online.

- [Brief](docs/BRIEF.md): what the game should be
- [Plan](docs/PLAN.md): timeline, architecture, performance, new ideas
- [Sewing, smuggling and black market](docs/BLACK_MARKET.md): added features
- [Reference images](docs/reference)

Newest: four more shops with real see-through windows, Vein Alley, a train you can ride, weather, daylight and animals. Picture: `docs/city.jpg`. Before that: painted signs and proper lettering, fuller rooms, a working mirror, and Marrow Square (Wet Market, chapel, harbour) through the arch at the east end. Picture: `docs/square.jpg`. Fonts in `assets/fonts` are open-licensed, with each licence next to its font. Sign pictures are our own, made by `tools/signs/make_signs.py`.

## Setup
1. Install Godot 4.8 (standard version). Blender is not needed.
2. In Godot choose Import, pick `project.godot`, wait for the first import, then press F5.

## Controls
| | |
|---|---|
| WASD or arrows, left stick | move (hop, crawl or roll, depending on what you have left) |
| Mouse, right stick | look |
| E, controller A | use, talk, pick up |
| Shift | hurry |
| Space | jump |
| Left mouse | shoot, or punch and kick with the right part |
| Q | sing, if your lungs do that |
| W/S, A/D, Shift, E in the car | pedals, steering, brake, get out |
| Left mouse, right trigger | shoot (once you have taken the shotgun in your flat) |
| R, controller Y | load the shotgun with teeth |
| J, controller Back | journal |
| Esc | pause, volume, save and leave |

At the table everything is done with the mouse; **Rules** explains the game. The mirror in your flat (the building on the same side as the House, green door) is where you take parts off and sew others on.

## Playing with friends
One person picks **Host for friends**, the others type that person's address and pick **Join a friend**. UDP port 24500 must be open on the host's router, or use a VPN such as Tailscale or ZeroTier. Room codes would need a relay or Steam (later decision).
If somebody drops out they can rejoin, and their parts are kept.

## Tests
Run each with `godot --headless --path . -s FILE`: `tests/check_scripts.gd` (loads everything), `tests/test_core.gd` (rules, 700 poker games), `tests/run_tests.gd` (models, every missing-part combination), `tests/test_town.gd` (the town). With `--fixed-fps 60` added: `tests/test_story.gd` (every conversation, quests, raids, the trial, a diner shift, the market, two laps in the car, the Fever features), `tests/test_square.gd` and `tests/test_city.gd` (walk to every place), and `tests/test_trial.gd` (4,500 simulated trials) and `tests/test_dentist.gd` (are the shown odds true).
Network: `tests/run_net_test.sh GODOT` (3 players, one drops mid-bet) and `tests/run_town_net.sh GODOT 6` (any number from 2 to 6).
Pictures: `tests/play_shots.gd`, `tests/town_shots.gd`.

## Please test on your own PC
- Frame rate in the street and at the table (cannot be measured here: no graphics card).
- The Forward+ look: fog, reflections in puddles, glow. Only the simpler renderer was seen here.
- Mouse feel, sound levels, a controller, and playing between two real computers.

## Files
- `scripts/core`: rules without graphics. `scripts/net/link.gd`: the only networking file. `scripts/game`: what you see. `data`: parts, people, lines.
- `assets/heads`: 15 animated heads. `assets/bodies`: jointed bodies. `assets/parts_light`: 136 light body parts for the game.
- `assets/parts`: detailed originals (Godot ignores this folder). `tools/parts`: scripts that make them all.

## Decisions
- Rules run without visuals so they can be tested automatically.
- The host decides all bets, random results and part ownership.
- ENet networking first, kept replaceable.

## Progress
- [x] Brief, plan, .gitignore
- [x] Body parts with variants, light versions, heads that blink and talk
- [x] M0: Godot project and test runner
- [x] M1: body system, 52 kinds of part, sewing
- [x] M2: Flesh Poker, alone or online
- [x] M3: Lenny, Tony and Barry, with walks for every injury
- [x] M4: menu, wake-up, street, casino, apartment, tea, sleep, sneezing
- [x] M5a: car, 5 small quests, conversations, police raid, undercover officer, theft, pickpocket, pawnshop
- [x] M5b: courtroom and first trial, a shift (and smuggling) at Soup of the Day, cooking, night market, "Break a leg"
- [x] M5c: signs, fuller rooms, Marrow Square; teeth shotgun, Skin Laundry, Fever and Fever Night, the Russian Dentist; online for 2-6
- [x] M6: Windows version (preset "Windows" in `export_presets.cfg`; needs the Godot 4.8 export templates; never yet started on a real Windows PC)
- [ ] M7: 45+ people, more outfits, working part powers (started: 12 outfits built, see `docs/NEXT_PEOPLE_AND_POWERS.md`)

Known gaps: buildings other than the House, the flats, the diner, the court and the chapel are fronts only. Most special part powers in `data/parts.json` are descriptions; working so far: stats, accountant's eye (exact odds), luck, and hearing/seeing/moving losses. The bandits only shake hands.
