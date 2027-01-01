# AN ARM AND A LEG

A first-person 3D game about gambling with body parts, for solo play or 2-6 friends online. Made in Godot 4.

**Status: playable from the first hand to six endings.** You wake up at a casino table without your heart. Gamble, work, steal, stand trial and find out what happened last night, alone or online. Not yet tried on a real Windows PC.

- [Brief](docs/BRIEF.md): what the game should be
- [Plan](docs/PLAN.md): timeline, architecture, performance, new ideas
- [Sewing, smuggling and black market](docs/BLACK_MARKET.md): added features
- [Reference images](docs/reference)

Story secrets are in `docs/SPOILERS.md`; the look is described in `docs/ART_GUIDE.md`. Licences of everything are in `assets/LICENSES.md`. Fonts in `assets/fonts` are open-licensed, with each licence next to its font. Sign pictures are our own, made by `tools/signs/make_signs.py`.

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
| Q | sing, if your lungs do that; the radio, in the car |
| B, d-pad down | your bag, and quick repairs with staples, tape, gum or a fork |
| V, d-pad up | throw an eye and look about from where it lands |
| F, right stick click | send a hand ahead to fetch things, or into the vent in Vein Alley |
| C, left shoulder | swing on your own insides |
| W/S, A/D, Shift, E in the car | pedals, steering, brake, get out |
| Left mouse, right trigger | shoot (once you have taken the shotgun in your flat) |
| R, controller Y | load the shotgun with teeth |
| J, controller Back | journal |
| 1 to 6 | wave, point, be rude, bow, clap, laugh |
| T, d-pad left | type to your friends |
| G, d-pad right | get down from a friend, or throw the one you carry |
| Y / N | answer a friend who wants a part |
| Esc | pause, settings, save and leave |

At the table everything is done with the mouse; **Rules** explains the game. The mirror in your flat (the building on the same side as the House, green door) is where you take parts off and sew others on.

## Playing with friends
Pick **Play with friends** on the start screen. One person hosts (a saved game can be carried on, everybody gets their own body back), the others type that person's address and pick **Join them**. UDP port 24500 must be open on the host's router, or use a VPN such as Tailscale or ZeroTier. Room codes would need a relay or Steam (later decision).
Use **E** on a friend to climb on them, pick up their head, or give and take parts. Taking only works from a bag, never from a body, and the host sets it: not allowed, ask first (usual) or chaos.
The **Marrow Games** noticeboard beside the House starts a side mode for everybody: limb hunt, wheelchair derby, three-legged getaway, competitive surgery, capture the kidney. Alone, you play against locals.
In a friend's trial, walk into the court room and pick a side: lawyer, prosecutor, juror, or somebody who shouts from the gallery.
If somebody drops out they can rejoin, and their parts are kept.

## Tests
Run each with `godot --headless --path . -s FILE`: `tests/check_scripts.gd` (loads everything), `tests/test_core.gd` (rules, 700 poker games), `tests/run_tests.gd` (models, every missing-part combination), `tests/test_town.gd` (the town). With `--fixed-fps 60` added: `tests/test_story.gd` (every conversation, quests, raids, the trial, a diner shift, the market, the car, Fever, side modes, crime, every ending; add `-- NAME` for one section), `tests/test_square.gd` and `tests/test_city.gd` (walk to every place), and `tests/test_trial.gd` (4,500 simulated trials) and `tests/test_dentist.gd` (are the shown odds true).
Network: `tests/run_net_test.sh GODOT` (3 players, one drops mid-bet) and `tests/run_town_net.sh GODOT 6` (any number from 2 to 6).
Pictures: `tests/play_shots.gd`, `tests/town_shots.gd`.

## Please test on your own PC
- Frame rate in the street and at the table (cannot be measured here: no graphics card).
- The Forward+ look: fog, reflections in puddles, glow. Only the simpler renderer was seen here.
- The voices: who sounds wrong? (`tools/voices/record.py` records one person again.)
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
- [x] M7-M8: 45+ people with conversations, special part powers, the city (shops you walk into, train, weather, animals)
- [x] M9: seven more gambling games
- [x] M10: 46 quests, jobs, dark market, the diner storyline, city events
- [x] M11: eleven trials, police station, the Collectors, the Face Swapper, the plane
- [x] M12: main story, six endings, settings, five side modes, playing together
- [x] Voices for everybody (made by computer; the owner has yet to judge them)
- [x] Complete Windows version (v3, 1 Jan, sent to the owner; the packed game passes its tests on Linux)
- [ ] Fixes from playing it on a real PC

Known gaps: see "What's next" at the end of `docs/PLAN.md`.
