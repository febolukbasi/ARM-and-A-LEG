# AN ARM AND A LEG

A first-person 3D game about gambling with body parts, for solo play or 2-6 friends online. Made in Godot 4.

**Status: early. There is no playable game yet, only animated heads you can talk to and a library of body parts.**

- [Brief](docs/BRIEF.md): what the game should be
- [Plan](docs/PLAN.md): timeline, architecture, performance, new ideas
- [Sewing, smuggling and black market](docs/BLACK_MARKET.md): added features
- [Reference images](docs/reference)

## Setup
1. Install Godot 4.8 (standard version). Blender is not needed.
2. In Godot choose Import, pick `project.godot`, wait for the first import, then press F5.

Right now F5 opens the **face viewer**: 12 heads that blink, follow your mouse and talk. Click one to make it speak; left/right arrows turn them.

Tests: `godot --headless --path . -s tests/run_tests.gd`

## Files
- `assets/heads`: 12 animated heads. `assets/parts_light`: 136 light body parts for the game.
- `assets/parts`: detailed originals (Godot ignores this folder). `tools/parts`: scripts that make them all.

## Decisions
- Rules run without visuals so they can be tested automatically.
- The host decides all bets, random results and part ownership.
- ENet networking first, kept replaceable.

## Progress
- [x] Brief, plan, .gitignore
- [x] Body parts with variants, light versions, heads that blink and talk
- [x] M0: Godot project and test runner
- [ ] M3: three animated characters (next)
