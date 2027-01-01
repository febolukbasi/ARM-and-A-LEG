class_name JobsHost
extends Node
## Work with a clock on it: courier, taxi, standing in a queue, repossessions. Host only. Players see "job" events.

const SPOTS: Array = [                                               # people who order things, and where the pavement is near them
	["rosa", Vector3(-6.7, 0.15, 4.2)], ["ferris", Vector3(-7.6, 0.15, -3.9)], ["linda", Vector3(25.4, 0.15, 4.4)], ["foot", Vector3(2.1, 0.15, 4.4)],
	["mikes", Vector3(14.6, 0.15, -4.3)], ["kev", Vector3(-17.4, 0.15, 4.5)], ["denise", Vector3(72, 0.02, -18)], ["oliver", Vector3(90, 0.02, -14)],
	["tibia", Vector3(10, 0.15, -56.8)], ["clive", Vector3(-10, 0.15, -56.6)], ["sedge", Vector3(64.2, 0.15, 13.4)]]
const ROAD: Array = [["outside the House", Vector3(0, 0, 2.2)], ["the laundry", Vector3(-21, 0, -2.2)], ["the eel shop", Vector3(29, 0, -2.2)], ["the night market", Vector3(-20, 0, -52.0)], ["Returns and Complaints", Vector3(8, 0, -52.0)], ["the courthouse", Vector3(27, 0, 2.2)]]
const ORGANS: Array[String] = ["kidney", "liver", "pair of lungs", "stomach"]
const COURSE: Array[Vector3] = [Vector3(26, 0, 2.2), Vector3(30, 0, -2.2), Vector3(0, 0, -2.2), Vector3(-26, 0, -2.2), Vector3(-26, 0, 2.2), Vector3(-3, 0, 2.2)]
const QUEUE := Vector3(6.9, 0.15, -5.0)
const FARES: Array[String] = ["I'm only going as far as I go. The rest of me's meeting us.", "Mind the cobbles, I'm held on by goodwill.", "Is the meter running? Because my leg is.", "I used to have a car. I used to have a lap."]
const TEMPT: Array[String] = ["A man in front sells places nearer the back. They're very popular.", "\"Is this the queue for the queue?\" Yes. It is.", "Somebody shouts \"FREE EARS!\" across the road. Don't move.", "The queue takes one step. It's a mistake. It steps back.", "The person behind you has started to lean. They've fallen asleep on you. They're warm."]

var story: StoryHost
var jobs: Dictionary = {}                                            # person -> {kind, left, at, step, hurt, word}


func _ready() -> void:
	Link.person_left.connect(func(p: String) -> void: jobs.erase(p))
	Link.from_host.connect(func(kind: String, e: Dictionary) -> void:
		if kind == "event" and e["type"] in ["bump", "crash"]:
			_rattle(story.car["driver"]))
	Link.from_person.connect(func(person: String, kind: String, _d: Dictionary) -> void:
		if kind == "crash":
			_rattle(person))


func begin(person: String, kind: String) -> void:
	var j := {"kind": kind, "step": 0, "hurt": 0, "word": 0.0}
	jobs[person] = j
	match kind:
		"courier", "repo":
			var far := SPOTS.filter(func(s: Array) -> bool: return (s[1] as Vector3).distance_to(story.where(person)) > 12.0)
			var to: Array = far.pick_random()
			j["at"] = to[1]
			j["name"] = World.person_name(to[0])
			j["what"] = ORGANS.pick_random()
			j["left"] = 20.0 + _way(story.where(person), to[1]) / 2.4
			j["full"] = j["left"]
			if kind == "repo":
				j["left"] = 240.0
				j["text"] = "REPOSSESSIONS: somebody at %s's door is four months late." % j["name"]
			else:
				j["text"] = "COURIER: one %s, still warm, for %s." % [j["what"], j["name"]]
				story.tell(person, "You sign for a %s in a lunchbox. It's warm. It hums.\nGet it to %s while it still feels like it." % [j["what"], j["name"]])
		"taxi":
			j["at"] = (ROAD.pick_random() as Array)[1]
			j["left"] = 240.0
			j["text"] = "TAXI: take the car to your fare."
			story.tell(person, "You're a taxi. The hat's in the glovebox, with the glove, with the hand.\nDrive the car to the pointing finger and stop.")
		"marathon":
			j["at"] = COURSE[0]
			j["left"] = 135.0
			j["text"] = "MARATHON: keep up with the legs."
			story.tell(person, "BANG! Somebody has shot the starter. They're off!\nFollow the finger. You're being overtaken by a foot.")
		"queue":
			j["at"] = QUEUE
			j["left"] = 90.0
			j["text"] = "QUEUE: take your place outside the Lost Limb Office."
	_tell(person)


static func _way(from: Vector3, to: Vector3) -> float:
	var d := from.distance_to(to)
	return d * 1.35 + (20.0 if absf(from.z - to.z) > 30.0 else 0.0)


func _tell(person: String) -> void:
	var j: Dictionary = jobs.get(person, {})
	Link.to_person(person, "event", {"type": "job", "text": j.get("text", ""), "left": j.get("left", 0.0), "at": j.get("at", Vector3.ZERO)})


func finish(person: String, words: String, pay: Array = []) -> void:
	jobs.erase(person)
	for k: String in pay:
		World.touch(World.ledger.create(k, ["roland", "rosa", "judge"].pick_random(), "bag:" + person))
	if words != "":
		story.tell(person, words + ("" if pay.is_empty() else "\nPaid: %s." % ", ".join(pay.map(func(k: String) -> String: return PartCatalog.part_name(k).to_lower()))))
	_tell(person)
	World.save_game()


func _rattle(person: String) -> void:
	if jobs.has(person) and jobs[person]["kind"] == "taxi" and jobs[person]["step"] == 1:
		jobs[person]["hurt"] = int(jobs[person]["hurt"]) + 1
		Link.to_person(person, "event", {"type": "subtitle", "text": "Your fare: \"%s\"" % ["That was my good ear. It's gone under the seat.", "I had teeth when I got in.", "Don't stop. That was only the foot.", "I'm down to my fare. I'm down to my FACE."][mini(int(jobs[person]["hurt"]) - 1, 3)]})


func _process(delta: float) -> void:
	for person: String in jobs.keys():
		var j: Dictionary = jobs[person]
		var here := story.where(person)
		var near := Vector2(here.x - j["at"].x, here.z - j["at"].z).length()
		if not story._open.has(person):
			j["left"] = float(j["left"]) - delta
		match j["kind"]:
			"courier":
				if near < 2.6:
					var fresh := float(j["left"]) / float(j["full"])
					finish(person, "%s signs for the %s. %s" % [j["name"], j["what"], "It's still humming. They hum along." if fresh > 0.35 else "It's stopped humming, but it knows the tune."], ["plain_kidney", "plain_ear"] if fresh > 0.35 else ["plain_ear"])
				elif j["left"] <= 0.0:
					finish(person, "The lunchbox is empty. The %s got bored, and walked. It's there already. It's had a cup of tea, and your wages." % j["what"])
			"repo":
				if near < 2.6 and j["step"] == 0:
					j["step"] = 1
					World.flags["repo_n"] = randi_range(1, 3)
					story.start_talk(person, "repo")
				elif j["step"] == 1 and not story._open.has(person):
					finish(person, "")
				elif j["left"] <= 0.0:
					finish(person, "They've moved. They've moved the door as well.")
			"taxi":
				var driving: bool = story.car["driver"] == person
				if j["left"] <= 0.0:
					finish(person, "Your fare has walked. What's left of them was quicker on foot.")
				elif driving and near < 5.5:
					if j["step"] == 0:
						var to := ROAD.filter(func(r: Array) -> bool: return (r[1] as Vector3).distance_to(j["at"]) > 14.0).pick_random() as Array
						j["step"] = 1
						j["at"] = to[1]
						j["left"] = 150.0
						j["text"] = "TAXI: one fare, more or less, to %s. Gently." % to[0]
						Link.to_person(person, "event", {"type": "subtitle", "text": "Your fare gets in, in two trips. \"%s, please. And please.\"" % (to[0] as String).capitalize()})
						_tell(person)
					else:
						var hurt := int(j["hurt"])
						finish(person, ["\"Not a toe out of place,\" says your fare, and counts them, and tips.", "\"Most of me's here,\" says your fare. \"I'll send for the ear.\"", "You hand your fare out through the window, in order of size. There's no tip. There's hardly a fare."][clampi(hurt, 0, 2)], [["gold_teeth", "plain_arm"], ["plain_arm"], ["plain_foot"]][clampi(hurt, 0, 2)])
						continue
				if j["step"] == 1:
					j["word"] = float(j["word"]) + delta
					if j["word"] > 9.0:
						j["word"] = 0.0
						Link.to_person(person, "event", {"type": "subtitle", "text": "Your fare: \"%s\"" % FARES.pick_random()})
			"marathon":
				if j["left"] <= 0.0:
					finish(person, "Everyone's gone home. A leg waited for you. It was very encouraging. It didn't have to be.")
					story.set_flag("marathon", 9)
				elif story.car["driver"] == person:
					finish(person, "You're disqualified for having a car. Two of the legs had one as well, but they weren't caught.")
					story.set_flag("marathon", 9)
				elif near < 4.0:
					j["step"] = int(j["step"]) + 1
					if j["step"] >= COURSE.size():
						finish(person, "You finish! You come fourth, behind three left legs. They're one person's. He's furious. He only had two." if j["left"] < 50.0 else "You WIN! The legs carry you round on their shoulders. They find some shoulders.", ["plain_leg", "plain_lungs"] if j["left"] < 50.0 else ["dancer_leg", "plain_lungs"])
						story.set_flag("marathon", 9)
					else:
						j["at"] = COURSE[int(j["step"])]
						_tell(person)
						Link.to_person(person, "event", {"type": "subtitle", "text": ["A leg with no owner stops to stretch. It looks at you. It winks, with its knee.", "Somebody hands you water. They've handed you the hand as well.", "You overtake a pair of feet. They were married. They're not speaking."].pick_random()})
			"queue":
				if j["step"] == 0 and near < 1.4:
					j["step"] = 1
					j["left"] = 40.0
					j["text"] = "QUEUE: stay exactly where you are."
					_tell(person)
				elif j["step"] == 1:
					j["word"] = float(j["word"]) + delta
					if near > 1.9:
						finish(person, "You lost your place. Eleven people moved up. One of them cheered, and was asked to leave.")
					elif j["left"] <= 0.0:
						finish(person, "NEXT! You're at the front. A man with no legs is carried in past you like a king. He tips.", ["plain_foot", "plain_kneecaps"])
					elif j["word"] > 8.0:
						j["word"] = 0.0
						Link.to_person(person, "event", {"type": "subtitle", "text": TEMPT.pick_random()})
				elif j["left"] <= 0.0:
					finish(person, "The queue's shut. There's another one starting, for people who missed it.")
