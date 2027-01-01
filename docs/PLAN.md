# Build plan

Status: BUILDING. The owner said to start everything, one step at a time.
`BRIEF.md` is the authority. Ideas marked NEW are suggestions the owner can veto.
Technical choices are proposals, not yet tested.

## Starting a session cheaply
1. Read this file and the README progress section. Read only the BRIEF sections the current milestone needs.
2. Do the next unticked milestone, one at a time. Test, commit, push, tick it here.
3. Before usage runs out, write "next step" at the bottom of this file.

## Timeline
Hours are rough agent working time, not calendar time. Usage limits will spread them out.

Updated with all owner-approved ideas from `BLACK_MARKET.md` (BM). The hours below are the original guess (41 in total); progress so far suggests 12-20 in total.

**Build order chosen by the owner (overrides the table's numbering):**
1. **Characters first:** M0, then M3: three characters with looks AND animation (idle, walk, talk, one injured walk each). Stop for owner approval.
2. **Prototype:** M1 and M2, using those characters.
3. **World, vibe and feel:** M4, plus a first pass of M8: lighting, fog, rain, sound, streets, a few enterable buildings. Stop for owner approval.
4. **Nitty-gritty:** everything else: M5a onwards, in table order.

| # | Milestone | Done when | Hours |
|---|---|---|---|
| [x] M0 | Godot install, project, test runner, art guide, SPOILERS.md, import the leg models and logo | Empty project runs, tests pass headless | 0.5 |
| [x] M1 | Body system, 6 parts, sewing (BM 1) | Any part can be removed, attached or sewn anywhere; all missing-part combinations pass | 1.5 |
| [x] M2 | Flesh Poker with 2 networked players | Two instances finish a match, bet parts, survive a disconnect | 1 |
| [x] M3 | Three good-looking characters: changed reference man, Raw Barry, Two-Finger Tony | Checked from all sides in bright and dark light; owner approves | 1.5 |
| [x] M4 | Title screen with logo, wake-up, one street, casino, apartment, seamless interiors (BM 6) | Playable from title to first bet, no teleports | 2 |
| [x] M5a | Slice, part 1: car, tea, NPCs, 3 quests, raid, theft | Works solo and co-op | 2 |
| [x] M5b | Slice, part 2: trial, smuggling job, frying, market stall, "Break a Leg" (BM 2-5, 7) | Full loop: steal, improve, cook or sell | 1.5 |
| [x] M5c | Slice, part 3: shotgun, Skin Laundry, Fever Night, second gambling game | Works solo and co-op | 2 |
| [ ] M6 | Windows export; owner playtest | Owner confirms FPS and feel | 0.5 |
| [ ] M7 | Parts to 50+, people to 45+, incl. Clive, Desmond, Nigel, Captain Grounded | Mostly data, little new code | 3.5 |
| [ ] M8 | City districts, day/night, weather, animals, 10-12 enterable buildings | Streams at target FPS | 4 |
| [ ] M9 | Remaining gambling games | Displayed odds match simulated odds | 3 |
| [ ] M10a | 30+ quests, jobs, city events, Sneeze Season, Speed Dating, Magician, Bring Your Own Bones | No dead ends in automated runs | 4 |
| [ ] M10b | Full cooking, dark market, contracts, "The Secret Ingredient", the five approved schemes (BM 9) | Every contract has 3 working routes | 3.5 |
| [ ] M11a | Collectors, police, Face Swapper, Alibi Arm | Wanted level follows faces and prints correctly | 2 |
| [ ] M11b | Court with 10+ cases, incl. Clive's case and "52"; Tug of Warden | Every case can be finished with any body | 2.5 |
| [ ] M11c | "Final Boarding Call": plane, crash, baggage carousel | All four choices work, solo and co-op | 1.5 |
| [ ] M12 | Main story, final opponent, 6+ endings | Every ending reachable in tests | 2 |
| [ ] M13 | Side modes, settings, controller, polish | Full regression, solo and co-op | 3 |

Content rule for everything: 16+, funnier than gory, grounded in Marrow's logic (BM 11).

Owner checkpoints: after M3 (do they look and move right?), M2 (is it fun?), the world pass (is the vibe right?), M6 (does it run well?).
Do not mass-produce characters before M3 is approved.

## Architecture
- **PartDef** (Resource): id, slot, stats, abilities, drawbacks, voice lines, mesh, material.
- **PartInstance** (saved data): unique id, def id, original owner, current holder, condition, memories, grudges.
- **Body**: sockets holding PartInstance ids. Any part fits any socket; a mismatch applies a penalty table, not special code.
- **Capabilities**: gameplay asks `body.can("two_hands")`, never "has left hand?". This stops missing-part bugs from multiplying.
- **PartLedger** (host only): each part has exactly one holder. Every move is a transaction, so parts cannot be duplicated or lost.
- **Effects**: small reusable blocks (stat change, trigger, spawn, say) combined in data to make new parts.
- **GameTable**: shared base for gambling: bets, turns, cheats, tells, disconnects. Each game adds only its rules.
- **Rules without visuals**: betting, trials and quests run headless, so thousands of games can be simulated quickly.
- **Events and memory**: one event log feeds NPC gossip, evidence, eye replays and quest triggers.
- **NetTransport**: interface with ENet first; Steam or a relay can replace it later.

## Performance (target: 60 FPS, 1080p, mid-range PC)
- NPCs in three tiers: full body and AI nearby, simple animation mid-range, data only when far away. Set hard caps.
- Physics only on active loose parts; they sleep, then become static props. Pool and cap them.
- Blood as pooled decals with a maximum count and fade-out. Slipperiness uses a coarse grid, not decals.
- Shared skin shader with per-person parameters, so variety does not need unique textures.
- MultiMesh for repeated props, visibility ranges for LOD, occlusion culling, about 10-12 enterable interiors, streamed in place with no teleport.
- Baked or static lighting where possible; few shadow-casting lights; volumetric fog tied to the graphics preset.
- Warm up shaders during loading to avoid stutter.
- Sync part ids and states over the network, not meshes. Loose gore is cosmetic and local unless it matters.
- Measure at every milestone. Software rendering here cannot prove real FPS; the owner's PC must.

## Saving usage
- Content goes in compact data files, written in batches after the system works.
- One validator checks all data for missing fields, bad references and unreachable quests.
- One command runs all tests and prints failures only.
- Render one contact sheet of characters instead of many separate screenshots.
- Finish and prove one example of each system before making more.

## Title screen (owner's decision)
- Glossy PINK balloon letters (owner tried purple, chose pink), upright, not tilted. ONLY the L is a body part: the long leg (`leg_full`), with the sock and stitches. Blood only on the leg.
- Layout chosen: stepped, like the sketch (`assets/ui/title_logo.png`). It can sit left or right on the start screen, with the menu in the free space.
- The .blend is not in git (47 MB); `tools/logo/render_logo.py` rebuilds it.
- NEW: leave the menu idle and the leg hops off, then returns wearing a different shoe.
- NEW: the menu cursor is a detached hand that points, and gets annoyed if you hover too long.

## Made early (before M0)
- 33 part models in `assets/parts` (29 parts + 4 legs), overview in `assets/parts/all_parts_preview.png`. All original and procedural.
- Rebuild: `python tools/parts/build_parts.py assets/parts [name ...]`; legs: `severed_leg.py`, `leg_variants.py`. Preview: `render_sheet.py`. New part = one function in `organs.py` or `limbs.py`.
- Tested: all 33 import in Godot 4.8 headless with vertex colours, and Godot generates LODs automatically. NOT tested: how they look in Godot's renderer, FPS.
- 12 different heads in `assets/parts/heads` (preview: `heads_preview.png`), all from one generator, `tools/parts/heads.py`. New person = one entry in `PEOPLE`: skull and jaw shape, eyes, lids, nose, mouth, age, skin, hair style, beard, make-up, glasses, scars.
  Possible matches: granny = Grandma Elbows, boss = Mama Femur, nervous = Nigel, giggler = Desmond, gary = Gary. Confirmed by the owner.
  Heads are 260k-550k triangles because every hair clump is modelled: fine for close-ups, needs a light version (hair cards) for gameplay.
- 104 more part variants (skin tones, sizes, clean cuts, eye colours, 4/3/6-finger hands, Tony's and Mister Palm's hands, noses, ears, teeth, clothes) in `tools/parts/variants.py`. Only their light versions are in git; detailed ones are rebuilt with `build_parts.py`.
- Light versions of all parts (1200-2500 triangles, baked textures): `assets/parts_light`, made by `lighten.py`.
- Animated heads (17k-21k triangles, face shapes blink_l, blink_r, jaw_open, mouth_wide, mouth_round, brows_up, separate eyes): `assets/heads`, made by `rig_head.py`, driven by `scripts/face_rig.gd`. Talking is driven by letters, not by sound yet.
- To do: an even lighter head (about 4k) for crowds; the hair on light heads is chunky up close. No finger skeletons yet, no sockets.
- Seen in Godot only with software OpenGL, not Forward+. Real FPS untested.
- `head` is a test of the face style, not one of the three approved characters. `leg_barefoot` toes still blend together; `foot` has the better toes.

## Character direction
- Changed reference man: keep the heavy brow, deadpan stare and crooked nose. Change jaw, head shape, hairline, age, build and clothes; one ear sits lower and is clearly not his.
- Build faces from separate shape controls (skull, brow, nose, jaw, eyes, sag), with a check that rejects faces too similar to existing ones.

## NEW ideas
Parts
- Hiccuping diaphragm: launches you slightly at random, can be timed into a double jump.
- Accountant's thumb: shows exact odds, but audits you aloud.
- Widow's ring finger: charms strangers, drags you to one grave each Sunday.
- Second-hand stomach: only accepts its previous owner's favourite food.
- Referee's lungs: a whistle stops any fight for three seconds, including yours.

People
- Nine-to-Five Neil: rents his body out by day and only meets it at weekends.
- Aunt Receipt: keeps proof of purchase for every part she has and demands refunds.
- The Understudy: practises being you, in case.

Places
- Returns Desk: queues of people returning parts "worn once".
- Lost property bar: every drink is served by whichever arms turned up.

Gambling
- Organ Jenga: remove pieces from a patient who is telling you about his holiday.
- Pass the Pulse: one heartbeat between everyone at the table; do not be holding it when it stops.

Quests and events
- Your landlord evicts your legs only. They find a nicer flat and invite you round.
- A man reports himself stolen. The police find most of him in your fridge.
- Daylight Saving: everyone must hand in one hour, or one knuckle.
- Census Day: officials cannot agree how many people you are.

Co-op
- Shared nervous system: hit one player, the other feels it.
- Joint custody of a car: each player owns specific controls and can bet them.

Running jokes, each escalating at most three times: the band's missing member, the soup of the day, Gary.

## Risks
| Risk | Plan |
|---|---|
| Scope is enormous | Slice first; every milestone stays playable |
| Characters look bad | Owner approval at M3; replaceable meshes |
| Seams between mismatched parts | Standard socket rings, with stitches or cuffs hiding joins |
| Multiplayer bugs | Host ledger, two-instance test from M2 onward |
| Missing parts break quests | Capability checks; every quest has a route needing only a head |
| Humour gets repetitive | Track used jokes by type in data |

## Decisions for the owner later (none block M0-M6)
- Online play: Steam or a relay service. Either may involve accounts or costs.
- Which NEW ideas to drop.
- PC specs, for performance targets.

## Working mode (owner's decision)
The owner gave full permission to make executive decisions and said to continue the game until told otherwise. Do not stop at the owner checkpoints; send pictures there and carry on. Limits that still apply: no accounts, no spending, no publishing, no pull requests unless asked.

## Realism rule (owner's decision)
Everyone in Marrow is a crooked **human**. No fantasy or monster features: no cat eyes, elf ears, fangs, forked tongues, undead or green skin, no impossible organ colours. The weirdness comes from what people do with body parts. Unusual but real is fine (six fingers, one slightly pointy ear, gold teeth).

## Next step
M5c (teeth shotgun, Skin Laundry, Fever Night, second gambling game), then M6 Windows export. Also give the special parts in data/parts.json their real powers. (M1-M3 work; the owner said not to stop at checkpoints.)
Still open from M0: art guide and SPOILERS.md.

## Resume here (signs, rooms and bigger city pass)
- Done: signs, room interiors, paper-style panels, night sky, mirror, Marrow Square with market, chapel and harbour, four new people to talk to. `tests/test_square.gd` walks to all of it.
- Online: `tests/run_town_net.sh GODOT 2` and `... 6` both pass (one person drops out mid-hand with 6). The earlier failure was the default 5 second network timeout while the town loads. Table seats 6, car carries 6 (two on the roof). Still not tried between real computers.
- Known gaps: FPS and Forward+ look untested.
- M5c is done (`scripts/game/night_host.gd`, `scripts/core/dentist.gd`). Fever 100 starts a 150 second Fever Night for everyone.
- M6 Windows export works (packed game tested on Linux only). The build is 470 MB, mostly head models and textures: shrink it when adding people.
- **In progress: people, then special part powers. Read `docs/NEXT_PEOPLE_AND_POWERS.md` first**, then continue with the full city, gambling, quests and jobs, crime and court, ending and polish.
- Owner decision (31 Dec): online play stays at 2-6 players.

### Stages 1 and 2 (31 Dec, late evening)
- **People done:** 57 people, 47 of them talk. 24 new faces, 13 new outfits, body quirks (second head, six arms, backwards head, skeleton outside, one giant foot). Passers-by are now 26 different people, including the Leaning Family. `tests/test_places.gd` checks nobody stands inside anything.
- **Special part powers done:** all special parts now do what their label says. Host half `scripts/game/powers_host.gd`, what you see `scripts/game/powers.gd`, card powers in `flesh_poker.gd` and `poker_mind.gd`. `tests/test_powers.gd` wears them one by one. New keys: Space jump, Q sing, left mouse punch or kick (with the right part).
- Face and clothing textures are compressed now, for a smaller download.

### Stage 3, the full city (31 Dec, 23:40)
- **Done:** hat shop, Gutter Spa, butcher and Lost Limb Office to walk into (`shops.gd`); Vein Alley through the block; the Meat Train as a real ride with lifts (`railway.gd`); rain, fog, dry and a hail of teeth, plus day and night (`weather.gd`); dog, cat and pigeons (`animals.gd`); brighter harbour; the car reaches the square. `tests/test_city.gd` does all of it on foot.
- **Owner rule:** shops are entered by walking in with W, never by teleport or loading, and you can look in and out live. Shop windows are real holes with see-through glass, rooms behind windows are drawn from the street, and rain keeps falling outside while you are in. `test_city.gd` fails if the player ever jumps more than half a metre in a frame. Every new shop must follow this (`TownBuilder.room(..., window)`).
- All seven shops across the front street are rooms now (1 Jan): `Shops._across()` makes the shell, `Ways.ACROSS` holds where they stand. Only the police building is still a front.

### Voices (asked by the owner, 1 Jan; scheduled after the six shops)
- **Everyone gets a voice**, the important characters the most care. Write the best lines for being heard: short, deadpan, one joke each. Add spoken barks (greeting, leaving, winning, losing, bumped into, sees a missing part) for people who only have dialogue now.
- Way in: `kokoro-onnx` (PyPI) with its model and voice files from the project's GitHub release `model-files-v1.0` (325 MB, reachable from the cloud session; huggingface.co is blocked). Keep the model out of the repo. Check and record its licence and the licences of the voices before shipping any audio.
- A tool such as `tools/voices/make_voices.py`: reads `talk.json`, `people.json`, `street_talk.json` and the later quest files, speaks only lines without a recording (file name from a hash of person and text), so it can be rerun after every stage. Output small OGG files.
- One voice per person: a blend of base voices plus speed, pitch and an effect that fits the body (Lungciano deep and breathy, Two Mikes two voices, The Foot very low, Old Pim echoing from the bathroom, somebody without a tongue mumbling). Never imitate a real person.
- In game: positional sound from the mouth, jaw driven by loudness, subtitles stay, a voice volume slider, a new line cuts off the old one. Other players hear it too.
- Size now: 49 talkers, 374 dialogue lines, about 5,700 words, roughly 40 minutes of speech.
- Sound cannot be listened to in the cloud session. Check length, loudness and silence automatically, turn samples back into text if a tool allows it, and send the owner samples to judge.
- First sample made on 1 Jan (`tools/voices/sample.py`, filmed with `tools/voices/film.gd`): ten people, waiting for the owner's verdict. Kokoro model and voices are Apache 2.0, kokoro-onnx is MIT, so the audio may ship. Avoid ffmpeg's `vibrato` filter, it made one voice silent; `shake()` does it safely.


## What's next (kept up to date during the night of 1 Jan)
Done tonight: six more shops, seven more gambling games, and stage 5: 38 quests, 8 paid jobs, the diner storyline, the market's moods and loyalty card, and a calendar of 7 city events.
- New quests are plain text in `data/stories/*.txt`; the format is explained at the top of `scripts/core/story_book.gd`. `tests/test_story.gd -- stories` checks that every line can be reached and every quest can be finished.
- Stage 6 is done as well: ten trials with evidence to find, a police station you can enter, Monsieur Visage the face swapper, the Collectors and the Dentists, an informer deal, and the plane.
- Stage 7 is done: last night's story, the stairs, the Other You, six endings (see SPOILERS.md), a settings screen, five side modes ("The Marrow Games" noticeboard), and friends can talk, gesture, climb on, throw, give and take.
- The playtest is done: every automatic test, online with 2, 3 and 6 copies, and pictures of every area. Fixed: guests could not play the side games, a bin in Doctor Oops's doorway, shop floors flickering with the pavement.
- Added after that, from the brief: quick repairs anywhere (staples, tape, gum, fork), throwing an eye, sending a hand, swinging on your insides, slippery spills, the radio, the fridge and a jar at home, wallpaper, small daily comforts, a pet hand (`antics.gd`, `home_host.gd`, `data/stories/hand.txt`), heads on the bonnet, friends shouting in court, stacks of three.
- Drawing work (simple renderer, standing still): about 2,000 draw calls and under 1.1 million triangles in the busiest street view. Small objects are not drawn from far away (`_hide_small_things_far_away`). Real frame rates still need a PC.
- A spare arm in the bag can be swung with the left mouse button.
- Still missing from the brief: voice chat and room codes (need a relay or Steam, so an account: owner decides). The vent is in Vein Alley (`_hand_club` in shops.gd).
- Voices (1,171 lines, over 90 minutes) and the Windows version v3 are done (1 Jan, 12:20). Next: whatever the owner finds while playing on a real PC.
- Voices: `tools/voices/references.py` (Bark invents speakers) then `tools/voices/act.py` (Chatterbox Turbo acts, Whisper picks the clearest take); needs `HF_HUB_DISABLE_XET=1`, `setuptools<81`. Sample 2 goes to the owner; voice everybody only after a yes.
- Voices for everybody (from 09:30 on 1 Jan; the owner said "continue" after hearing about sample 2): `tools/voices/script.py` decides who says what, `tools/voices/record.py WORK_DIR [SPEAKER ...]` records `assets/voices/WHO_HASH.ogg` and can be stopped and restarted; the game finds a line by the hash of its text (`Sounds.voice`), so a changed line needs recording again. Check: `tests/test_voices.gd`.
- Measured in the simple renderer, 720p (1 Jan): busiest street view 1,770 draws, 784,000 triangles, 1.1 GB video memory; square 210 draws; casino 540. Real FPS still unknown.
- Added 1 Jan after checking the brief again: Delphine (nose for Marrowdust), Reg (one kidney, three owners), free samples at the Wet Market: `data/stories/desperate.txt`. Anybody who is operated on in a story must be on the `World.ensure` list in `story_host.gd`, or they have no body to cut.
- New look for every screen (1 Jan, the owner disliked the old one): start screen with the live table behind it, `BodyChart` (your body laid out, click to bet), part pictures in `assets/ui/parts` (made by `tools/parts/bake_icons.gd`, rerun it for a new kind of part), one pink main button per screen, no boxes in boxes, Esc closes the top screen (`GameHud.way_out`). Shared pieces are static functions in `game_hud.gd`: use those for anything new.
- The journal scrolls, puts the main story first and has a lead for day one. Co-op saves can be carried on by the host (`Link.recall`).
- Windows version v4 (1 Jan, 15:30) has all of this; v3 is out of date. Next: what the owner finds in the one playtest.
- **First playtest done (v4): the owner's feedback is in `docs/FEEDBACK_1.md`. Do not act on it until they say so.**
