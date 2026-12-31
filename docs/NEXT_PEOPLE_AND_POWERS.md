# In progress: people, then special part powers

Nothing here is finished in the game yet. The user asked for: 45+ people and more outfits, smaller download, then **make the special part powers really work**, then the full city.

## Done
- 12 new outfits are built and imported in `assets/bodies`: salesman (check suit), doctor, holiday (flower shirt), sailor, gym, widow, glamour, sunny, tuxedo, knit, biker, workman. Nobody wears them yet and nobody has looked at them yet: take pictures first.
- 24 new faces are **defined** at the end of PEOPLE in `tools/parts/heads.py`, but **not built**: denise vince palm phil oops mike linda oliver henderson collective ruth pim clive magician baker widow twin sailor model clerk singer hippie heiress teen.

## Next steps for the people
1. Build the heads: `PYTHON=... tools/parts/build_people.sh WORK heads denise vince ...` (setup is in the script). Look at them from the front, side and back. Vince's eyes are shut on purpose.
2. Shrink the download: in the `.import` files of `assets/heads` and `assets/bodies`, set `compress/mode=2` (normal maps too) and `process/size_limit=512` for the normal and rough pictures. Check the faces still look right. Do not ship `assets/ui/title_logo_preview.png`.
3. Add body quirks to `CharacterRig.dress()`, read from data/people.json: `without` (sockets left empty), `wear` (another outfit's hand), `head_turn`, `heads` (second head), `arms` (extra pairs), `shell` (skeleton outside, from `assets/parts_light`), `carry` (handbag, cup), `size`.
4. Add the people below to data/people.json and data/talk.json (4-6 replies each, deadpan, each with an opinion and a problem). `World.place()` supports a different spot each day through `places`. Check with a physics query that nobody stands inside furniture.
5. Put the new outfits and heads on passers-by in `scripts/game/pedestrians.gd`. The Leaning Family: three people missing the same leg, hopping in step.

People, with what you can do with them:
- Kneeless Denise (noodle legs, limbo bet) · Blind Vince (casino, his ears on the opposite table, knows your cards) · Mister Palm (pianist without fingers, nobody tells him)
- Half-Price Phil (no left side, buys halves) · Doctor Oops (sews your worst part properly, once a day, for a part) · Two Mikes (one body, two heads, not speaking)
- Backwards Linda (head on backwards, by the car) · Outside Oliver (skeleton outside) · Mr. and Mrs. Henderson (one stomach, diner) · Big Collective (extra arms, arm wrestling: grip check)
- Forgetful Ruth (brain in a handbag) · The Foot (casino bouncer, a very large foot) · Old Pim (the voice in your bathroom, never seen) · Optimistic Clive (wheelbarrow with a blanket, nothing is ever shown)
- The Great Fandango (saws people in half, cannot do the second bit) · Bertrand Loaf (baker, bread cools fever) · Widow Sedge (goes to every funeral, chapel) · Pinch and Nick (pickpockets who rob each other)
- Bosun Shanks (harbour) · Vesper (nose model, charm) · Ms. Stamp (Lost Limb Office, which is itself lost; returns one of your original parts a day from `city` or Pawl's shop) · Contralto Dolores (Lungciano's former owner)
- Moss (wants the legs to unionise) · Lady Plenty (six arms, buys more) · Kev, 23 (wears an extra ear, it is the fashion)
- New talk effects needed: `mend`, `found`, `calm N`. For once-a-day things use the existing `today X` and `fresh X`.

## Special part powers
Now working: stats, accountant's eye, loaner heart. Plan: host half in `scripts/game/powers_host.gd`, what you see and feel in `scripts/game/powers.gd`, table powers in `flesh_poker.gd` and `poker_mind.gd`. Test each one. If a power changes, change its text in data/parts.json too. Powers first, drawback after the semicolon:
- gambler_eye: some cards are marked, you see those in other hands; weeps when you fold. lighthouse_eye: a real light from your view; the wardrobe no longer hides you. glass_eye: never blinks; that side of the screen is dark. accountant_eye: comments on big bets.
- judge_tongue: +25% on charm checks; cannot use untrue claims in the market. auctioneer_jaw: opponents misjudge your bet; now and then a nod swaps your cheapest bag part for a similar one. gold_teeth: opponents fold more; Tomas visits twice as often.
- pickpocket_hand: takes a small part from people you pass; sometimes drops one of yours. dealer_hand: peek at the next card once a game; opponents see it tap when your cards are bad. surgeon_hand: neat stitches; the needle sometimes drifts. wanted_hand: grip; suspicion never drops below 15.
- pianist_hand: cheating is less risky; bows after each hand, suspicion +2. boxer_arm and huge_foot: shove people and police when no gun is out; boxer flinches at a raid, foot turns slowly. grandma_arm: you reach twice as far; pinches cheeks. tattoo_arm: +15% with sailors; you have to explain the name.
- dancer_leg: fast; sways sideways. burglar_foot: silent, police lose you sooner; you sometimes wake up in the street. priest_ear: overhears confessions, some useful. boxer_ear: half the fever; hears bells. butcher_nose: fair price +25%; says the owner out loud, suspicion +2. drinker_nose: points to the diner; glows when you bluff.
- critic_stomach: half your tea luck lasts overnight; complains. divorced_kneecaps: a jump key, 35% up, otherwise sideways. smoker_lungs: hides a tell; coughs on good cards. baritone_lung: sing to stop everyone for a few seconds; sings in your sleep, suspicion +8. liver_hero: tea never fills your bladder; some mornings it is outside the casino.
- tiny_brain: cannot be read; sometimes no odds are shown. understudy_face: you get the head of whoever you spoke to last, and police ignore you at first; their debts come too. crooked_spine: nothing sneezes off; crooked view. leopard_buttocks: passers-by turn to look; pushes you through doors. famous_leg: autograph gift once a day; walks back out if you enter from the wrong side.

## Also noted
- A jump key and a key for "use my power" do not exist yet. Add them to the controls list and to the pause menu, which also still lacks the shotgun keys.
- Tests to run after each step are in the README. Windows zip: export preset "Windows", then zip `export/windows`.
