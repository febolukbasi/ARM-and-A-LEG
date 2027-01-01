extends Node3D
## The first street of Marrow with the House and your flat. You start at the casino table, as one does.

const TABLE_AT := Vector3(0, 0.15, 12.4)
const TABLE_UP := Vector3(0, 4.4, 32.4)
const MIRROR := Vector3(11.292, 1.50, 11.0)
const BED := Vector3(17.2, 0.2, 11.2)
## Shops with a real shop window: you can look in from the street and out from the counter.
const WINDOWS: Array[String] = ["police", "diner", "hats", "spa", "butcher", "lost", "teeth_lamps", "laundry", "moi", "pawl", "oops", "eels"]
const INTRO: Array[String] = ["Tick.", "Tick. That isn't your heart.", "Your heart is in a jar, on a shelf, behind a man called Tony. You bet it last night. You don't remember last night.", "The House has lent you another one. It's due back in thirty days.", "Tony is shuffling. He'd like to know if you're in."]

var walker: Walker
var table: Node3D
var friends: Friends
var antics: Antics
var host: TownHost
var people: Pedestrians
var _others: Dictionary = {}
var _on_ground: Dictionary = {}
var _singer: Node3D
var _band: Array[AudioStreamPlayer3D] = []
var _rain: CPUParticles3D
var _rain_sound: AudioStreamPlayer
var _inside := ""
var _doors: Array[Dictionary] = []
var _prompt: Label
var _subtitle: Label
var _day: Label
var _note: Label
var _black: ColorRect
var _pause: Control
var _screen: Control
var _bag: BagScreen
var story: StoryHost
var actors: Actors
var car: Car
var _talk: TalkScreen
var _speaker: CharacterRig                                             # who you are talking to
var _locals: Locals
var _trade: TradeScreen
var _papers: Control                                                  # court, kitchen or market: one at a time
var _stall: Node3D
var _district: District
var _mirror: SubViewport
var _mirror_eye: Camera3D
var _rooms: Array[Node3D] = []
var _tag: TextureRect
const KEYS: Array = [["W A S D", "walk"], ["Shift", "hurry"], ["Space", "jump"], ["E", "use, talk, pick up"], ["J", "journal: what you're in the middle of"], ["B", "your bag, and quick repairs"], ["Left mouse", "punch, kick or shoot"], ["R", "load the shotgun"], ["Q", "sing (some lungs only), or the car radio"], ["V", "throw an eye and look through it"], ["F", "send a hand ahead"], ["C", "swing on your insides"], ["1 to 6", "with friends: wave, point, rude, bow, clap, laugh"], ["T", "with friends: say something"], ["G", "with friends: let go, or throw"], ["Esc", "this"]]
var night: NightHost
var _fever: FeverView
var powers: Powers
var railway: Railway
var weather: Weather
var _gun: ToothGun
var _gun_on_wall: Node3D
var _mouth: Node3D
var _snap := 0.0
var _badge: Label
var _stall_day := -1
var _journal: PanelContainer
var _journal_text: Label
var _todo: Label
var _quests: Dictionary = {}
var _things: Things
var _seat := ""
var _hiding := false
var _cards: Array[String] = []
var _hit: Dictionary = {}
var _beacon := OmniLight3D.new()
var _car_send := 0.0
var _dark: Tween
var _time := 0.0
var _intro := -1
var _low_pass := AudioEffectLowPassFilter.new()
var _panner := AudioEffectPanner.new()


func _ready() -> void:
	TownBuilder.environment(self)
	TownBuilder.street(self)
	_singer = TownBuilder.casino(self)
	TownBuilder.flat(self)
	_district = District.new()
	add_child(_district)
	Shops.build(self, _district)
	_make_mirror()
	_make_doors()
	_make_screen()
	people = Pedestrians.new()
	people.spoke.connect(func(who: String, line: String) -> void:
		subtitle("%s: \"%s\"" % [who, line])
		if Powers.mine("famous_leg"):
			Link.to_host("power", {"do": "autograph"}))
	add_child(people)
	Link.from_host.connect(_on_host)
	Link.streamed.connect(_on_stream)
	Link.roster_changed.connect(_check_roster)
	Link.ended.connect(_ended)
	World.changed.connect(_show_ground)
	if Link.is_host():
		host = TownHost.new()
		add_child(host)
		World.ensure(Link.me)
	walker = Walker.new()
	add_child(walker)
	walker.looking_at.connect(func(text: String) -> void: _prompt.text = text)
	table = Node3D.new()
	table.set_script(load("res://scripts/game/table.gd"))
	table.set("embedded", true)
	table.position = TABLE_AT
	table.rotation.y = PI
	add_child(table)
	table.connect("talk_to", func(who: String) -> void: Link.to_host("talk", {"who": who}))
	_quests = World.quests
	_things = Things.new()
	_things.screen = _screen
	add_child(_things)
	actors = Actors.new()
	add_child(actors)
	actors.use.connect(func(who: String) -> void: Link.to_host("grab", {"what": who.trim_prefix("@").get_slice("#", 0)}))
	_locals = Locals.new()
	add_child(_locals)
	_locals.talk_to.connect(func(who: String) -> void: Link.to_host("talk", {"who": who}))
	_make_car()
	if host != null:
		story = StoryHost.new()
		story.town = host
		story.poker = table.get_node("Host")
		host.story = story
		story.poker.set("story", story)
		add_child(story)
		night = NightHost.new()
		night.town = host
		night.story = story
		story.night = night
		add_child(night)
		var hidden_hand := PowersHost.new()
		hidden_hand.town = host
		hidden_hand.story = story
		hidden_hand.streets = self
		story.powers = hidden_hand
		add_child(hidden_hand)
		story.games = GamesHost.new()
		story.games.story = story
		add_child(story.games)
		story.jobs = JobsHost.new()
		story.jobs.story = story
		add_child(story.jobs)
		story.home = HomeHost.new()
		story.home.story = story
		add_child(story.home)
		story.modes = ModesHost.new()
		story.modes.story = story
		add_child(story.modes)
		var together := FriendsHost.new()
		together.story = story
		add_child(together)
		story.city = CityHost.new()
		story.city.story = story
		add_child(story.city)
	Link.to_host("look")
	World.changed.connect(_show_story)
	_beacon.position = Vector3(0, 3.2, 3.6)
	_beacon.omni_range = 16.0
	_beacon.visible = false
	add_child(_beacon)
	table.connect("stood_up", _stood_up)
	_make_uses()
	_make_night_things()
	friends = Friends.new()
	friends.town = self
	friends.walker = walker
	friends.screen = _screen
	add_child(friends)
	_hide_small_things_far_away()
	antics = Antics.new()
	antics.town = self
	antics.walker = walker
	add_child(antics)
	powers = Powers.new()
	powers.town = self
	powers.walker = walker
	add_child(powers)
	_make_rain()
	railway = Railway.new()
	railway.town = self
	railway.walker = walker
	add_child(railway)
	weather = Weather.new()
	weather.town = self
	weather.walker = walker
	weather.rain = _rain
	weather.rain_sound = _rain_sound
	var we := find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment
	weather.environment = we.environment
	weather.sky = we.environment.sky.sky_material
	weather.moon = find_children("*", "DirectionalLight3D", true, false)[0]
	add_child(weather)
	var zoo := Animals.new()
	zoo.town = self
	zoo.walker = walker
	add_child(zoo)
	_make_shop_uses()
	_make_band()
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, _low_pass)
		AudioServer.add_bus_effect(0, _panner)
	Sounds.atmosphere(false)
	if World.hands_played == 0 and Link.is_host():
		walker.global_position = TABLE_AT + Vector3(0.9, 0.05, -2.0)
		_sit()
		_show_cards(INTRO)
	else:
		walker.global_position = BED if Link.is_host() else Vector3(randf_range(-2, 2), 0.2, 4.4)
		walker.rotation.y = 0.0 if Link.is_host() else PI
		_grab_mouse()
	World.changed.connect(_hearing)
	_hearing()
	_show_day()


func _exit_tree() -> void:
	while AudioServer.get_bus_effect_count(0) > 0:
		AudioServer.remove_bus_effect(0, 0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _grab_mouse() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ---------------------------------------------------------------- things you can do

func _make_uses() -> void:
	Usable.make(table, Vector3(0, 0.7, 1.2), Vector3(0.9, 1.3, 0.7), "Sit down for Flesh Poker", _sit)
	for i in 4:
		Usable.make(self, Vector3(-1.9 - i * 0.85, 1.1, 16.1), Vector3(0.7, 1.4, 0.5), "Shake the bandit's hand", func() -> void:
			Sounds.play("thud", 1.6, -8)
			subtitle(["The arm gives you a firm, professional handshake. You feel you have lost something.", "The arm waves you on. It's on its break.", "Three kidneys! The arm applauds, as best it can.", "It won't let go. It's lonely. You wait."].pick_random()))
	Usable.make(self, _singer.position, Vector3(0.8, 1.0, 0.8), "Applaud Lungciano", func() -> void:
		subtitle("Lungciano: \"%s\"" % ["Grazie. I am nothing but breath.", "You are too kind. I have no hands to clap back.", "The horn section is at the dentist."].pick_random()))
	Usable.make(self, Vector3(5.0, 1.2, 14.6), Vector3(0.6, 2.0, 1.4), "Hide in the wardrobe", func() -> void: Link.to_host("hide", {"on": true}))
	Usable.make(self, Vector3(-19, 1.3, -5.65), Vector3(0.6, 0.7, 0.4), "Turn the washing line's crank", func() -> void: Link.to_host("grab", {"what": "skin"}))
	Usable.make(self, Vector3(12.6, 0.6, -58.0), Vector3(1.2, 1.0, 1.0), "Look in the crate marked RETURNS", func() -> void: Link.to_host("grab", {"what": "crate"}))
	var flat := Vector3(15.5, 0.15, 10.0)
	Usable.make(self, flat + Vector3(-0.8, 1.05, 3.45), Vector3(0.9, 0.5, 0.7), "Make a cup of tea", func() -> void:
		Sounds.play("kettle", 1.0, -6)
		Link.to_host("tea"))
	Usable.make(self, flat + Vector3(-1.7, 1.05, 3.45), Vector3(0.6, 0.5, 0.7), "Cook something from your bag", func() -> void:
		if _papers == null:
			var k := KitchenScreen.new()
			k.home = true
			_open_papers(k)
			k.closed.connect(_close_papers)
			_place_papers())
	Usable.make(self, flat + Vector3(3.55, 0.4, 2.4), Vector3(1.2, 0.5, 1.5), "Sleep until tomorrow", func() -> void: Link.to_host("sleep"))
	Usable.make(self, flat + Vector3(-4.15, 1.35, 1.0), Vector3(0.4, 1.5, 0.9), "Operate on yourself in the mirror", _open_mirror)
	Usable.make(self, flat + Vector3(2.0, 1.2, -3.6), Vector3(1.2, 2.3, 0.4), "Use the bathroom (a stranger is in there)", func() -> void: Link.to_host("toilet"))
	Usable.make(self, flat + Vector3(2.85, 1.35, -3.62), Vector3(0.4, 0.5, 0.4), "Talk through the bathroom wall", func() -> void: Link.to_host("talk", {"who": "pim"}))
	_barrow(Vector3(-8.7, 0.15, -57.7))
	Usable.make(self, flat + Vector3(-2.2, 0.9, 3.4), Vector3(0.8, 1.8, 0.9), "Look in the fridge", func() -> void: antics.fridge())
	Usable.make(self, flat + Vector3(-0.4, 1.9, 3.75), Vector3(2.3, 0.45, 0.5), "Listen to the jars", func() -> void: antics.jars())


## The gun over the radiator, the one in your hand, and the mouth in the corner of the casino.
func _make_shop_uses() -> void:
	for i in range(1, Shops.HATS.size()):
		var p := Shops.HAT_ROOM + Vector3(-3.2 + (i - 1) * 1.25, 1.42, -0.5 - ((i - 1) % 2) * 0.7)
		Usable.make(self, p, Vector3(0.5, 0.6, 0.5), "Try on the " + Shops.HAT_WORDS[i], func() -> void: Link.to_host("power", {"do": "hat", "n": i}))
	Usable.make(self, Shops.SPA + Vector3(-1.4, 0.7, 1.6), Vector3(3.0, 0.7, 3.0), "Get in the bath", func() -> void:
		Link.to_host("power", {"do": "soak"}))
	Usable.make(self, Shops.BUTCHER + Vector3(0.75, 1.25, 1.7), Vector3(0.6, 0.7, 0.6), "Put three small parts on the scales", func() -> void: Link.to_host("power", {"do": "weigh"}))
	Usable.make(self, Vector3(7.1, 1.2, -8.0), Vector3(0.6, 1.3, 0.6), "Take a number", func() -> void:
		Sounds.play("card", 1.2, -6)
		subtitle(["It licks your thumb and gives you number 9,114.", "Number 407. You're next. You've been next since Thursday.", "The ticket says: YOU ARE HERE. It doesn't say why."].pick_random()))
	for look: Array in Shops.LOOKS:
		Usable.make(self, look[0], look[1], look[2], func() -> void:
			Sounds.play(look[3], 1.1, -10)
			subtitle((look[4] as Array).pick_random()))
	Usable.make(self, Vector3(23.1, 0.8, -27.5), Vector3(0.4, 1.2, 0.8), "Knock, and ask for the Rat Opera", func() -> void:
		Sounds.play("thud", 1.5, -8)
		subtitle(["A slot opens. An eye looks out. \"Password?\" You don't know it. \"Correct,\" says the eye.", "\"We're full,\" says the door. It's a very small door. It opens.", "\"Is it raining?\" asks the eye. You tell it. \"Thought so.\" It lets you look."].pick_random())
		Link.to_host("game", {"game": "rats"}))


func _make_night_things() -> void:
	_gun_on_wall = Node3D.new()
	add_child(_gun_on_wall)
	_gun_on_wall.position = NightHost.GUN
	_gun_on_wall.rotation = Vector3(0.06, 0, 0)
	ToothGun.model(_gun_on_wall)
	for z: float in [-0.45, 0.15]:
		BackRoom.box(self, Vector3(0.09, 0.03, 0.03), NightHost.GUN + Vector3(0.03, -0.055, z), Dressing.mat("bone"))
	Usable.make(_gun_on_wall, Vector3(-0.05, 0, -0.2), Vector3(0.4, 0.5, 1.3), "Take Grandfather's shotgun", func() -> void: Link.to_host("gun"))
	_gun = ToothGun.new()
	_gun.town = self
	_gun.visible = false
	walker.camera.add_child(_gun)
	var at := NightHost.MOUTH
	TownBuilder.solid(self, Vector3(0.8, 0.9, 0.7), at + Vector3(0, 0.45, 0), Dressing.mat("dark"))
	BackRoom.box(self, Vector3(0.9, 0.05, 0.8), at + Vector3(0, 0.92, 0), Dressing.mat("gold"))
	_mouth = Node3D.new()
	add_child(_mouth)
	_mouth.position = at + Vector3(0, 0.95, 0)
	_mouth.rotation.y = PI * 0.72
	TownBuilder._model(_mouth, "teeth", Vector3(0, 0.30, 0), 0.72)
	BackRoom.bulb(self, at + Vector3(0.3, 2.2, -0.5), Color(0.75, 0.95, 1.0), 2.2, 3.5)
	Usable.make(self, at + Vector3(0, 1.1, 0), Vector3(1.0, 1.1, 0.9), "Put something in the Russian Dentist", func() -> void:
		if _papers == null:
			var d := DentistScreen.new()
			_open_papers(d)
			d.closed.connect(_close_papers)
			_place_papers())


## Clive's wheelbarrow. There is a blanket over it, and it stays there.
func _barrow(at: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	n.rotation.y = 0.25
	BackRoom.box(n, Vector3(0.62, 0.05, 0.95), Vector3(0, 0.42, 0), Dressing.mat("green"))
	for x: float in [-0.31, 0.31]:
		BackRoom.box(n, Vector3(0.04, 0.24, 0.95), Vector3(x, 0.53, 0), Dressing.mat("green"))
		BackRoom.box(n, Vector3(0.04, 0.04, 0.75), Vector3(x * 0.9, 0.45, 0.72), Dressing.mat("wood"))
		BackRoom.box(n, Vector3(0.04, 0.42, 0.04), Vector3(x * 0.9, 0.21, 0.40), Dressing.mat("dark"))
	var wheel := BackRoom.tube(n, 0.20, 0.20, 0.07, Vector3(0, 0.20, -0.55), Dressing.mat("dark"), 20)
	wheel.rotation.z = PI / 2
	var blanket := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.5
	dome.height = 1.0
	dome.material = Dressing.mat("red")
	blanket.mesh = dome
	blanket.scale = Vector3(0.74, 0.52, 1.06)
	blanket.position = Vector3(0, 0.58, 0)
	n.add_child(blanket)
	Usable.make(n, Vector3(0, 0.7, 0), Vector3(0.9, 0.9, 1.2), "Look under the blanket", func() -> void:
		subtitle(["Clive: \"Ah-ah. It's resting.\"", "Clive slaps your hand away. Something under the blanket sighs.", "Clive: \"You'd need a permit. I need a permit.\""].pick_random()))


func _sit() -> void:
	walker.frozen = true
	walker.velocity = Vector3.ZERO
	walker.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_prompt.text = ""
	table.call("sit")
	_fever.position.y = 40                                                 # clear of the body chart
	Sounds.atmosphere(true)


func _stood_up() -> void:
	_fever.position.y = 158
	walker.frozen = false
	walker.visible = true
	walker.camera.current = true
	walker.global_position = table.position + Vector3(0, 0.05, -2.1)
	walker.rotation.y = 0.0
	Sounds.atmosphere(false)
	_grab_mouse()


func _open_mirror(outside := false) -> void:
	if _bag != null:
		return
	walker.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_bag = BagScreen.new()
	_bag.outside = outside
	_screen.add_child(_bag)
	_bag.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_bag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bag.grow_vertical = Control.GROW_DIRECTION_BOTH
	_bag.closed.connect(func() -> void:
		_bag.queue_free()
		_bag = null
		walker.frozen = false
		_grab_mouse())


func _unhandled_input(event: InputEvent) -> void:
	if _hiding and event.is_action_pressed("use"):
		Link.to_host("hide", {"on": false})
	elif _seat != "" and event.is_action_pressed("use"):
		Link.to_host("car", {"do": "out"})
	elif event.is_action_pressed("fire") and _armed():
		shoot()
	elif event.is_action_pressed("fire") and not walker.frozen and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		powers.strike(_gun.target())
	elif event.is_action_pressed("power") and not walker.frozen:
		if Powers.mine("baritone_lung"):
			Link.to_host("power", {"do": "sing"})
	elif event.is_action_pressed("load") and _armed():
		Link.to_host("load")
	elif event.is_action_pressed("journal") and _intro < 0:
		_journal.visible = not _journal.visible
		if _journal.visible and not walker.frozen:                              # the wheel turns the page, so the mouse has to be free
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif not _journal.visible and not walker.frozen:
			_grab_mouse()
	elif _intro >= 0 and (event.is_action_pressed("use") or event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.is_pressed())):
		next_intro()
	elif event.is_action_pressed("ui_cancel") and _journal.visible:
		_journal.hide()
		if not walker.frozen:
			_grab_mouse()
	elif event.is_action_pressed("ui_cancel") and not _pause.visible and _leave_screen():
		pass
	elif event.is_action_pressed("ui_cancel") and _bag == null and _talk == null and _trade == null and _papers == null and _intro < 0:
		toggle_pause()
	elif event.is_action_pressed("ui_cancel") and _papers is CourtScreen and not (_papers as CourtScreen).mine:
		_close_papers()


func _armed() -> bool:
	return _gun.visible and not walker.frozen and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE or (_gun.visible and not walker.frozen and DisplayServer.get_name() == "headless")


func shoot() -> void:
	Link.to_host("shoot", {"what": _gun.target()})


## Everyone who could be shot at, by the names the host uses.
func everybody() -> Array:
	var out: Array = _others.keys() + actors.names()
	for i in people.count():
		out.append("ped%d" % i)
	return out


func place_of(who: String) -> Vector3:
	if _others.has(who):
		return (_others[who]["rig"] as Node3D).global_position
	return people.place(who.trim_prefix("ped").to_int()) if who.begins_with("ped") else actors.place(who)


## Escape presses the way out of whatever is open, the newest first.
func _leave_screen() -> bool:
	var ways := get_tree().get_nodes_in_group("way_out")
	ways.reverse()
	for b: Button in ways:
		if b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit()
			return true
	return false


func next_intro() -> void:
	_intro += 1
	if _intro >= _cards.size():
		_intro = -1
		_note.text = ""
		if not table.get("sitting") and _talk == null and _seat == "":
			walker.frozen = false
		_lift(2.0)
		return
	_note.text = _cards[_intro]
	Sounds.play("loaner_heart")


func toggle_pause() -> void:
	_pause.visible = not _pause.visible
	if not table.get("sitting"):
		walker.frozen = _pause.visible or _seat != "" or _hiding
		if _pause.visible:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			_grab_mouse()


# ---------------------------------------------------------------- people, papers and the car

func _lift(seconds: float) -> void:
	if _dark != null:
		_dark.kill()
	_dark = create_tween()
	_dark.tween_property(_black, "color:a", 0.0, seconds)


func _show_cards(lines: Array) -> void:
	if _dark != null:
		_dark.kill()
	_cards.assign(lines)
	_intro = 0
	_black.color.a = 1.0
	_note.text = _cards[0]
	walker.frozen = true
	Sounds.play("loaner_heart")


func _quiet_please() -> void:
	if is_instance_valid(_speaker) and _speaker.face != null:
		_speaker.face.shut_up()
	Sounds.hush(_speaker if is_instance_valid(_speaker) else null)
	_speaker = null


func _show_talk(data: Dictionary) -> void:
	_quiet_please()
	if data.is_empty():
		if _talk != null:
			_talk.queue_free()
			_talk = null
			if _trade == null and _papers == null and _intro < 0:
				walker.frozen = _seat != ""
				_grab_mouse()
		return
	if _talk == null:
		powers.talking_to(data["who"])
		_talk = TalkScreen.new()
		_screen.add_child(_talk)
		_talk.picked.connect(func(i: int) -> void: Link.to_host("talk", {"pick": i}))
		_talk.mashed.connect(func(won: bool) -> void: Link.to_host("talk", {"mash": won}))
	walker.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var who: String = data["who"]
	_speaker = _locals.rigs.get(who)
	if _speaker == null or not _speaker.visible:
		_speaker = actors.rig(who)
	var seconds := Sounds.voice(who, data["text"], _speaker)
	if _speaker != null:
		_speaker.say(data["text"], seconds)
	_talk.show_line("Your buttocks" if who == "seat" else World.person_name(who), data["text"], data["options"], float(data.get("time", 0.0)), data.get("mash", []))
	_talk.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 40)
	_talk.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _open_papers(what: Control) -> void:
	if _papers != null:
		_papers.queue_free()
	_papers = what
	_screen.add_child(what)
	walker.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _place_papers(low := false) -> void:
	_papers.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM if low else Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE, 24)
	_papers.grow_vertical = Control.GROW_DIRECTION_BEGIN if low else Control.GROW_DIRECTION_BOTH
	_papers.grow_horizontal = Control.GROW_DIRECTION_BOTH


func _close_papers() -> void:
	if _papers != null:
		_papers.queue_free()
	_papers = null
	walker.frozen = _seat != "" or _hiding or _intro >= 0
	_grab_mouse()


func _move_stall() -> void:
	if _stall_day == World.day:
		return
	_stall_day = World.day
	if _stall != null:
		_stall.queue_free()
	_stall = Node3D.new()
	add_child(_stall)
	var at := World.place("nigel")
	TownBuilder.market(_stall, Vector3(at[0], at[1], at[2]), at[3])


func _open_trade() -> void:
	if _trade != null:
		return
	walker.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_tag.hide()
	_todo.hide()
	_trade = TradeScreen.new()
	_screen.add_child(_trade)
	_trade.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_trade.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_trade.grow_vertical = Control.GROW_DIRECTION_BOTH
	_trade.closed.connect(func() -> void:
		_trade.queue_free()
		_trade = null
		_todo.show()
		_show_day()
		walker.frozen = false
		_grab_mouse())


func _show_players(on: bool) -> void:
	var rigs: Dictionary = table.get("rigs")
	for who: String in rigs:
		if World.people.has(who):
			(rigs[who] as Node3D).visible = on


func _badge_shells() -> void:
	var n := World.flag("shells_" + Link.me)
	if n != _gun.shells:
		_gun.shells = n


func _show_story() -> void:
	if table != null:
		if not table.get("sitting"):
			table.position = TABLE_UP if World.flag("final") == 1 else TABLE_AT
		var shut := get_node("stairs_shut") as Node3D
		if shut.visible == (World.flag("up") == 1):
			shut.visible = not shut.visible
			for c: CollisionShape3D in shut.find_children("*", "CollisionShape3D", true, false):
				c.disabled = not shut.visible
	if _gun != null:
		_gun.visible = World.flag("gun_" + Link.me) == 1
		_gun_on_wall.visible = not _gun.visible
		if _gun.visible:
			_badge_shells()
	var open := ""
	var done: PackedStringArray = []
	var short: PackedStringArray = []
	var order := _quests.keys().filter(func(id: String) -> bool: return id != "night")
	order.push_front("night")                                              # the main story always comes first
	for id: String in order:
		var stage := str(World.flag(id))
		if not (_quests[id]["stages"] as Dictionary).has(stage):
			continue
		if stage == "9":
			done.append("%s. %s" % [_quests[id]["title"], _quests[id]["stages"][stage]])
		else:
			short.append(_quests[id]["title"])
			open += "%s\n%s\n\n" % [str(_quests[id]["title"]).to_upper(), _quests[id]["stages"][stage]]
	if World.flag("night") == 0:
		short.insert(0, "Day one  [J]")
		open = "DAY ONE\nYour heart is in a jar behind the cashier's bars, and nobody will say why you bet it. Win a few things. Have a walk. You live two doors down from the House: there's a kettle, a mirror for sewing things back on, and a bed. Sleep on it. People remember more in the morning.\n\n" + open
	_journal_text.text = open + ("" if done.is_empty() else "OVER AND DONE WITH\n" + "\n".join(done))
	var law := "" if World.heat < 15 else ("The police are curious." if World.heat < 35 else ("The police are taking notes." if World.heat < 50 else "The police are putting their boots on."))
	_todo.text = "" if table != null and table.get("sitting") else (law + "\n" + "\n".join(short.slice(0, 4)) + ("\n%d more in the journal  [J]" % (short.size() - 4) if short.size() > 4 else "")).strip_edges()
	if World.flag("line") == 1:
		var skins := get_tree().get_nodes_in_group("washing")
		if not skins.is_empty():
			(skins[0] as Node3D).visible = false


func _make_car() -> void:
	car = Car.new()
	add_child(car)
	car.position = Vector3(22, 0.05, 2.3)
	car.rotation.y = -PI / 2
	car.to_at = car.position
	car.to_turn = car.rotation.y
	Usable.make(car, Vector3(0, 0.9, 0), Vector3(1.9, 1.3, 4.3), "Get in the car", func() -> void: Link.to_host("car", {"do": "in"}))
	car.crashed.connect(func(force: float) -> void: Link.to_host("crash", {"force": force}))


## seats: who drives and who sits beside them.
func _take_seat(seats: Array) -> void:
	var mine := seats.find(Link.me)
	var now: String = Car.SEATS.keys()[mine] if mine >= 0 else ""
	car.running(seats[0] != "")
	if seats[1] == "":
		car.helper = 0.0
	if now == _seat:
		return
	_seat = now
	car.sit(now)
	walker.riding = now != ""
	walker.frozen = now != ""
	walker.visible = now == ""
	(walker.get_child(0) as CollisionShape3D).disabled = now != ""
	if now == "":
		car.speed = 0.0
		walker.velocity = Vector3.ZERO
		walker.camera.current = true
		walker.rotation.y = car.rotation.y + PI
		for side: Vector3 in [Vector3(1.45, 0.25, 0), Vector3(-1.45, 0.25, 0), Vector3(0, 0.25, -2.7), Vector3(0, 0.25, 2.7)]:
			walker.global_position = car.to_global(side)
			if not walker.test_move(walker.global_transform, Vector3(0, 0.01, 0)):
				break
	else:
		_prompt.text = ""
		note("W and S: pedals.  A and D: steer.  Shift: brake.  E: get out." if now == "driver" else ("If your driver has no legs, W and S are yours." if now == "passenger" else ("You are on the roof. Hold on to something. Ideally the car." if now.begins_with("roof") else "The back seat. Your job is opinions.")))


func _ride(delta: float) -> void:
	car.running(car.riding or absf(car.speed) > 0.1)
	if _seat == "":
		return
	walker.global_position = car.global_position
	_car_send += delta
	if _car_send > 0.05:
		_car_send = 0.0
		var pedal := -Input.get_axis("forward", "back")
		if _seat == "passenger" and Link.is_host():
			car.helper = pedal
		Link.stream([car.global_position, car.rotation.y, car.speed, 2 + Car.SEATS.keys().find(_seat), car.steer if _seat == "driver" else pedal])
	if _seat != "driver" or absf(car.speed) < 2.0:
		return
	for i in people.count():
		if absf(car.speed) > 3.5:
			_run_into("ped%d" % i, people.place(i))
	for who: String in actors.names():
		_run_into(who, actors.place(who))


func _run_into(what: String, at: Vector3) -> void:
	if float(_hit.get(what, -10.0)) > _time - 4.0:
		return
	var p := car.to_local(at)
	if absf(p.x) < 1.15 and absf(p.z) < 2.5:
		_hit[what] = _time
		Link.to_host("bump", {"what": what})


# ---------------------------------------------------------------- messages

func _on_host(kind: String, data: Dictionary) -> void:
	if kind == "town":
		if not Link.is_host():
			World.clock = data["clock"]
			World.day = data["day"]
		_show_day()
	elif kind == "event":
		_event(data)
	elif kind == "court":
		if data.is_empty():
			if _papers is CourtScreen:
				_close_papers()
		else:
			if not _papers is CourtScreen:
				_open_papers(CourtScreen.new())
				(_papers as CourtScreen).act.connect(func(what: Dictionary) -> void: Link.to_host("court", what))
				if data["defendant"] == Link.me:
					walker.global_position = Vector3(28.0, 0.2, 10.4)
					walker.face_towards(Vector3(27.0, 1.35, 14.6))
				else:                                                       # onlookers can close it with Escape
					walker.frozen = false
			(_papers as CourtScreen).mouth = actors.rig(data.get("body", ""))
			(_papers as CourtScreen).show_trial(data)
			_place_papers(true)
	elif kind == "kitchen":
		if not _papers is KitchenScreen:
			_open_papers(KitchenScreen.new())
			(_papers as KitchenScreen).closed.connect(_close_papers)
		(_papers as KitchenScreen).show_shift(data)
		_place_papers()
	elif kind == "market":
		if not _papers is MarketScreen:
			_show_talk({})
			_open_papers(MarketScreen.new())
			(_papers as MarketScreen).closed.connect(_close_papers)
		(_papers as MarketScreen).show_goods(data)
		_place_papers()
	elif kind == "game":
		if not _papers is GameScreen:
			_show_talk({})
			_open_papers(GameScreen.new())
			(_papers as GameScreen).closed.connect(_close_papers)
		(_papers as GameScreen).show_game(data)
		_place_papers()
	elif kind == "fever":
		_fever.hear(data)
	elif kind == "dentist":
		if _papers is DentistScreen:
			(_papers as DentistScreen).show_game(data)
			_place_papers()
	elif kind == "talk":
		_show_talk(data)
	elif kind == "story":
		_wear_faces()
		_take_seat(data["car"])
		_show_story()
		_things.show_all()


func _wear_faces() -> void:
	walker.dress()
	for person: String in _others:
		PartModel.dress(_others[person]["rig"], World.body(person), _others[person]["worn"])


func _event(e: Dictionary) -> void:
	powers.struck_by(e)
	match e["type"]:
		"tea":
			var how := "The tongue is soothed." if e["tongue"] else "Without a tongue, most of it goes down your shirt. It still counts."
			note("+0.01%% LUCK\n%s Total: %.2f%%.%s" % [how, float(e["luck"]) * 100.0, "\nYou need the toilet. This will show in your hands." if e["bursting"] else ""])
		"toilet":
			note("\"Occupied,\" says the stranger, and moves over. Much better.")
		"note":
			note(e["text"])
		"stand":
			if table.get("sitting"):
				table.call("stand")
			_show_story()
		"face":
			if e["who"] == Link.me:
				walker.new_face()
			elif _others.has(e["who"]):                                        # built again, with the new head, when they next move
				(_others[e["who"]]["rig"] as Node).queue_free()
				_others.erase(e["who"])
		"job":
			_things.job(e)
		"boost", "bonnet":
			antics.event(e)
		"say", "asked", "ride", "trip", "wheels":
			friends.event(e, _others)
		"subtitle":
			subtitle(e["text"])
		"cards":
			_show_cards(e["lines"])
		"quest":
			if _quests.has(e["quest"]):
				var q: Dictionary = _quests[e["quest"]]
				var stage := str(int(e["stage"]))
				if (q["stages"] as Dictionary).has(stage):
					Sounds.play("win" if stage == "9" else "card", 1.0, -8)
					subtitle("%s: %s\n[J] journal" % [q["title"], q["stages"][stage]])
		"trade":
			_open_trade()
		"raid":
			Sounds.play("whistle")
			_beacon.visible = true
			if table.get("sitting"):
				table.call("stand")
			_show_players(false)
			note("POLICE! STAY WHERE YOU ARE, AS MUCH OF YOU AS POSSIBLE!" + ("\nRosa warned you: they never look in the wardrobe." if e["warned"] else "\nRun, drive or hide."))
		"calm":
			_beacon.visible = false
			_show_players(true)
			if e["text"] != "":
				subtitle(e["text"])
		"gone":
			actors.gone(e["who"])
		"knocked":
			actors.say(e["who"], "That's going in the report!")
			Sounds.play("thud")
		"bump":
			Sounds.play("thud", 0.8)
			Sounds.squelch()
			people.bump(int(e["number"]), e.get("shot", false))
		"fever_on":
			Sounds.play("whistle", 0.45)
			Sounds.play("win", 0.6)
			note("FEVER NIGHT\n%s got too excited, and it spread.\nThe Dentist pays half as much again. Win a hand of poker and something rare is under your chair." % World.person_name(e["who"]))
		"fever_off":
			note("The fever breaks. Marrow straightens its tie. Nobody looks anybody in the eye.")
		"click":
			Sounds.play("card", 0.6)
			subtitle("Click. It's gummy in there. [R] load teeth")
		"loaded":
			Sounds.play("stitch", 0.7)
			if e["own"]:
				Sounds.squelch()
			if e["who"] == Link.me:
				subtitle("You load your own teeth. \"Thith ith fine,\" you say." if e["own"] else "A full set. Four shots. They chatter with excitement.")
		"shot":
			var away := (e["at"] as Vector3).distance_to(walker.global_position)
			Sounds.play("crash", 1.7, -4.0 - away * 0.4)
			Sounds.play("card", 0.5, -2.0 - away * 0.4)
			if e["who"] == Link.me:
				_gun.fire()
		"bitten":
			Sounds.play("crash", 1.4)
			Sounds.squelch()
			_snap = 1.0
			if e["who"] != Link.me:
				subtitle("The Dentist has %s's %s." % [World.person_name(e["who"]), GameHud.nice(e["socket"])])
		"caught_seat":
			Sounds.play("win", 1.2, -6)
		"hidden":
			_hiding = e["on"]
			walker.frozen = _hiding
			_black.color.a = 0.9 if _hiding else 0.0
			if _hiding:
				note("You are a coat. Breathe like a coat.   [E] come out")
		"day":
			_black.color.a = 1.0
			_lift(3.0)
			note("Day %d. The heart is still ticking." % int(e["day"]))
		"sneeze":
			Sounds.play("sneeze")
			var gone: Array = e["gone"]
			var who := "You sneeze." if e["who"] == Link.me else World.person_name(e["who"]) + " sneezes."
			if gone.is_empty():
				subtitle(who + " Everything stays on.")
			else:
				Sounds.squelch()
				subtitle("%s Off comes the %s." % [who, ", the ".join(gone.map(GameHud.nice))])


func _on_stream(person: String, data: Array) -> void:
	if person.begins_with("@") or data.size() < 4 or not (data[0] is Vector3) or not (data[0] as Vector3).is_finite():
		return
	if not _others.has(person):
		var rig := CharacterRig.create(World.look(person))
		add_child(rig)
		rig.position = data[0]
		var tag := Label3D.new()
		tag.text = World.person_name(person)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position.y = 2.0
		tag.pixel_size = 0.002
		tag.outline_size = 10
		rig.add_child(tag)
		Usable.make(rig, Vector3(0, 0.9, 0), Vector3(0.7, 1.8, 0.7), World.person_name(person), func() -> void:
			_open_papers(friends.menu(person))
			_place_papers())
		_others[person] = {"rig": rig, "worn": {}, "to": data[0], "turn": 0.0}
		PartModel.dress(rig, World.body(person), _others[person]["worn"])
	var o: Dictionary = _others[person]
	o["to"] = data[0]
	o["turn"] = float(data[1]) + PI
	(o["rig"] as CharacterRig).speed = clampf(float(data[2]), 0, 6)
	var how := int(data[3])
	(o["rig"] as CharacterRig).visible = how >= 1
	(o["rig"] as CharacterRig).sitting = how >= 2
	o["seat"] = Car.SEATS.keys()[how - 2] if how >= 2 and how - 2 < Car.SEATS.size() else ""
	if how == 2 and data.size() >= 5 and not car.mine:
		car.to_at = data[0]
		car.to_turn = float(data[1])
		car.speed = clampf(float(data[2]), -8, 20)
		car.steer = clampf(float(data[4]), -1, 1)
	elif how == 3 and data.size() >= 5:
		car.helper = clampf(float(data[4]), -1, 1)
	if host != null:
		host.where[person] = data[0]


func _check_roster() -> void:
	for person: String in _others.keys():
		if not Link.here(person):
			(_others[person]["rig"] as Node).queue_free()
			_others.erase(person)
			if host != null:
				host.where.erase(person)
			note("%s has gone. Their parts are waiting for them." % World.person_name(person))


func _show_ground() -> void:
	for person: String in _others:
		PartModel.dress(_others[person]["rig"], World.body(person), _others[person]["worn"])
	var now: Dictionary = {}
	for id in World.ledger.parts_at("ground:"):
		now[id] = true
		if not _on_ground.has(id):
			var m := PartModel.loose(id, 0.45)
			add_child(m)
			var box := PartModel.bounds(m)
			m.position = TownHost.spot(World.ledger.place_of(id)) + Vector3(0, minf(box.size.y, box.size.z) * 0.5 + 0.02, 0)
			m.rotation = Vector3(-PI / 2 if box.size.y > box.size.z else 0.0, id * 1.7, 0)
			var part: Dictionary = World.ledger.part(id)
			Usable.make(m, Vector3.ZERO, (box.size + Vector3.ONE * 0.25), "Pick up %s's %s" % [World.person_name(part["owner"]), PartCatalog.part_name(part["kind"]).to_lower()], func() -> void: Link.to_host("pickup", {"part": id}))
			_on_ground[id] = m
	for id: int in _on_ground.keys():
		if not now.has(id):
			(_on_ground[id] as Node).queue_free()
			_on_ground.erase(id)


func _ended(why: String) -> void:
	Link.my_name = Link.my_name
	get_tree().root.set_meta("why", why)
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


# ---------------------------------------------------------------- the place itself

func _make_doors() -> void:
	var red := BackRoom.mat(Color(0.35, 0.05, 0.07), 0.4, 0.4, 1.5)
	var green := BackRoom.mat(Color(0.12, 0.20, 0.15), 0.5, 0.4, 1.5)
	for d: Array in [[Vector3(-0.95, 0.15, 6.0), 0.94, red, 1.0], [Vector3(0.95, 0.15, 6.0), -0.94, red, 1.0], [Vector3(12.55, 0.15, 6.0), 1.08, green, 1.0], [Vector3(-9.94, 0.15, 6.0), 1.08, green, 1.0], [Vector3(27.05, 0.15, 6.0), 0.94, red, 1.0], [Vector3(28.95, 0.15, 6.0), -0.94, red, 1.0], [Vector3(65.05, 0.15, 6.2), 0.94, red, 1.0], [Vector3(66.95, 0.15, 6.2), -0.94, red, 1.0],
		[Vector3(77.61, 0.15, 6.1), 1.08, red, 1.0], [Vector3(86.11, 0.15, 6.1), 1.08, green, 1.0], [Vector3(95.06, 0.15, 6.1), 1.08, red, 1.0], [Vector3(7.96, 0.15, -6.0), 1.08, green, -1.0],
		[Vector3(-32.04, 0.15, -6.0), 1.08, red, -1.0], [Vector3(-22.29, 0.15, -6.0), 1.08, green, -1.0], [Vector3(-12.29, 0.15, -6.0), 1.08, red, -1.0],
		[Vector3(-2.04, 0.15, -6.0), 1.08, green, -1.0], [Vector3(16.46, 0.15, -6.0), 1.08, green, -1.0], [Vector3(28.26, 0.15, -6.0), 1.08, red, -1.0]]:
		var hinge := Node3D.new()
		add_child(hinge)
		hinge.position = d[0]
		BackRoom.box(hinge, Vector3(absf(d[1]), 2.26, 0.055), Vector3((d[1] as float) * 0.5, 1.14, 0), d[2])
		BackRoom.tube(hinge, 0.03, 0.03, 0.16, Vector3((d[1] as float) * 0.88, 1.02, 0), BackRoom.mat(Color(0.6, 0.45, 0.2), 0.3), 12).rotation.x = PI / 2
		_doors.append({"hinge": hinge, "side": signf(d[1]) * (d[3] as float), "open": 0.0, "middle": Vector3(snappedf((d[0] as Vector3).x + (d[1] as float) * 0.5, 0.01) + (signf(d[1]) * 0.48 if absf(d[1]) < 1.0 else 0.0), 0.15, (d[0] as Vector3).z), "was": false})


## Doors swing open for anybody close enough, away from the street.
func _move_doors(delta: float) -> void:
	var near: Array[Vector3] = [walker.global_position]
	for person: String in _others:
		near.append((_others[person]["rig"] as Node3D).position)
	for d in _doors:
		var wanted := false
		for p in near:
			wanted = wanted or p.distance_to(d["middle"]) < 1.9
		if wanted != d["was"]:
			d["was"] = wanted
			if (d["middle"] as Vector3).distance_to(walker.global_position) < 6.0 and (d["side"] as float) > 0.0:
				Sounds.play("door", randf_range(0.9, 1.1), -10)
		d["open"] = lerpf(d["open"], 1.0 if wanted else 0.0, 1.0 - exp(-4.0 * delta))
		(d["hinge"] as Node3D).rotation.y = -(d["side"] as float) * (d["open"] as float) * 1.75


func _make_rain() -> void:
	_rain = CPUParticles3D.new()
	var streak := QuadMesh.new()
	streak.size = Vector2(0.007, 0.42)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.78, 0.85, 0.20)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	streak.material = m
	_rain.mesh = streak
	_rain.amount = 900
	_rain.lifetime = 0.75
	_rain.preprocess = 0.75
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(9, 0.5, 9)
	_rain.direction = Vector3(0.05, -1, 0)
	_rain.spread = 1.5
	_rain.gravity = Vector3.ZERO
	_rain.initial_velocity_min = 10
	_rain.initial_velocity_max = 12
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rain)
	_rain_sound = AudioStreamPlayer.new()
	_rain_sound.stream = _looped("rain")
	add_child(_rain_sound)
	_rain_sound.play()


func _looped(sound: String) -> AudioStreamWAV:
	var s := (load("res://assets/audio/%s.wav" % sound) as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


func _make_band() -> void:
	for part: String in ["bass", "drums", "piano", "horn"]:
		var p := AudioStreamPlayer3D.new()
		p.stream = _looped("band_" + part)
		p.unit_size = 5.0
		p.max_distance = 26.0
		p.attenuation_filter_cutoff_hz = 2500
		add_child(p)
		p.position = _singer.position
		p.play()
		_band.append(p)
	_someone_is_missing()


## Every time you come in, a different member of the band has not turned up.
func _someone_is_missing() -> void:
	var gone := randi() % _band.size()
	for i in _band.size():
		_band[i].volume_db = -80.0 if i == gone else 0.0


func _hearing() -> void:
	var body := World.body(Link.me)
	var l := body.part_in(&"ear_l") != 0
	var r := body.part_in(&"ear_r") != 0
	_low_pass.cutoff_hz = 20000.0 if l and r else (9000.0 if l or r else 420.0)
	_panner.pan = 0.0 if l == r else (-0.8 if l else 0.8)


func _process(delta: float) -> void:
	_time += delta
	if Link.is_host() or Link.online:
		World.clock += delta
	if host != null:
		host.where[Link.me] = walker.global_position
	for person: String in _others:
		var o: Dictionary = _others[person]
		var rig: CharacterRig = o["rig"]
		if o.get("seat", "") != "":
			rig.position = car.to_global((Car.SEATS[o["seat"]] as Vector3) + Vector3(0, 0.05, 0.05))
			rig.rotation.y = car.rotation.y
			continue
		rig.position = rig.position.lerp(o["to"], 1.0 - exp(-12.0 * delta))
		rig.rotation.y = lerp_angle(rig.rotation.y, o["turn"], 1.0 - exp(-12.0 * delta))
	_move_doors(delta)
	_move_stall()
	_ride(delta)
	_look_after_details()
	_snap = maxf(0.0, _snap - delta * 0.7)
	_mouth.scale = Vector3(1.0, 1.0 + 0.04 * sin(_time * 1.6) - 0.35 * _snap, 1.0)
	if _beacon.visible:                                                    # a slow sweep, not a strobe
		_beacon.light_color = Color(1, 0.1, 0.1).lerp(Color(0.15, 0.25, 1.0), 0.5 + 0.5 * sin(_time * 5.0) * float(Options.get_value("flash") == 0))
		_beacon.light_energy = 4.0
	var p := walker.global_position if antics.scout == null else antics.scout.global_position
	var now := Ways.room(p)
	if now != _inside:
		_inside = now
		if now == "casino":
			_someone_is_missing()
	if _inside == "":
		_rain.position = Vector3(p.x, p.y + 8.0, p.z) + walker.basis * Vector3(0, 0, -3)
	else:                                                                    # it goes on raining outside the window
		var door: Vector3 = Ways.DOORS[_inside]
		_rain.position = Vector3(p.x, 8.15, door.z + 9.6 * Ways.street(_inside))
	var breath := 1.0 + 0.07 * sin(_time * 4.8) + 0.03 * sin(_time * 11.0)
	_singer.scale = Vector3(breath, 1.0 + (breath - 1.0) * 0.5, breath)


# ---------------------------------------------------------------- words on the screen

## A real mirror: a second eye on the other side of the glass, drawn only while you are in the flat.
func _make_mirror() -> void:
	_mirror = SubViewport.new()
	_mirror.size = Vector2i(384, 780)
	_mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_mirror)
	_mirror_eye = Camera3D.new()
	_mirror_eye.rotation.y = -PI / 2
	_mirror.add_child(_mirror_eye)
	var q := QuadMesh.new()
	q.size = Vector2(0.68, 1.38)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _mirror.get_texture()
	m.albedo_color = Color(0.86, 0.90, 0.86)
	m.uv1_scale = Vector3(-1, 1, 1)
	m.uv1_offset = Vector3(1, 0, 0)
	q.material = m
	var glass := MeshInstance3D.new()
	glass.mesh = q
	glass.position = MIRROR
	glass.rotation.y = PI / 2
	add_child(glass)
	BackRoom.bulb(self, MIRROR + Vector3(0.45, 0.95, 0), Color(1.0, 0.86, 0.70), 0.9, 3.2)


## Cups, bolts and door handles aren't drawn from across the road.
func _hide_small_things_far_away() -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if m.visibility_range_end == 0.0 and m.skin == null:
			var size := m.get_aabb().size * m.global_basis.get_scale()
			var big := maxf(size.x, maxf(size.y, size.z))
			if big < 0.9:
				m.visibility_range_end = maxf(14.0, big * 45.0)


func _make_pause() -> void:
	_pause = Control.new()
	_screen.add_child(_pause)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.015, 0.025, 0.72)
	_pause.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameHud.shade(_pause, SIDE_LEFT, 0.5)
	var list := VBoxContainer.new()
	list.position = Vector2(110, 300)
	_pause.add_child(list)
	var title := Label.new()
	title.text = "Marrow can wait"
	GameHud.heading(title, 54)
	list.add_child(title)
	var pages: Array[Control] = []
	for i in 2:
		var page := PanelContainer.new()
		_pause.add_child(page)
		var rows: Container = VBoxContainer.new()
		page.add_child(rows)
		if i == 0:
			Options.page(rows)
		else:
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 24)
			rows.add_child(grid)
			for k: Array in KEYS:
				GameHud.key_cap(grid, k[0])
				var l := Label.new()
				l.text = k[1]
				grid.add_child(l)
		page.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		page.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		page.grow_vertical = Control.GROW_DIRECTION_BOTH
		page.offset_right = -110
		page.visible = i == 1
		pages.append(page)
	var turn := func(i: int) -> void:
		for k in 2:
			pages[k].visible = k == i
	GameHud.bare(GameHud.button(list, "Carry on", toggle_pause), 34)
	GameHud.bare(GameHud.button(list, "Controls", turn.bind(1)), 34)
	GameHud.bare(GameHud.button(list, "Settings", turn.bind(0)), 34)
	GameHud.bare(GameHud.button(list, "Save and leave", func() -> void:
		World.save_game()
		Link.close()
		get_tree().change_scene_to_file("res://scenes/menu.tscn")), 34)


## Rooms, the square and the mirror cost nothing while nobody can see them.
func _look_after_details() -> void:
	var p := walker.camera.global_position if antics.scout == null else antics.scout.global_position
	if _rooms.is_empty():
		_rooms.assign(find_children("room_*", "Node3D", true, false))
	var looking_out := _inside == "" or _inside in WINDOWS or (Ways.DOORS[_inside] as Vector3).distance_to(p) < 7.0
	for r in _rooms:
		var place := String(r.name).trim_prefix("room_")
		r.visible = _inside == place or (looking_out and (Ways.DOORS[place] as Vector3).distance_to(p) < (20.0 if place in WINDOWS else 13.0))
	(get_node("top_floor") as Node3D).visible = _inside == "casino" and World.flag("up") == 1 and p.z > 8.0
	_district.visible = _inside in ["", "police", "chapel", "hats", "spa", "butcher"] and (p.x > -12.0 or p.y > 8.0)
	var near := _inside == "flat" and p.x - MIRROR.x > 0.06
	_mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if near else SubViewport.UPDATE_DISABLED
	if near:
		var away := p.x - MIRROR.x
		_mirror_eye.global_position = Vector3(MIRROR.x - away, p.y, p.z)
		_mirror_eye.set_frustum(1.38, Vector2(MIRROR.z - p.z, MIRROR.y - p.y), away, 30.0)
	var beat := pow(maxf(0.0, sin(_time * 4.4)), 6.0) + 0.6 * pow(maxf(0.0, sin(_time * 4.4 - 0.9)), 6.0)
	for h: Node3D in get_tree().get_nodes_in_group("your_heart"):            # it knows you're here
		h.scale = Vector3.ONE * (1.0 + 0.09 * beat)
	_badge.visible = _prompt.text != ""


func _make_screen() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_screen = Control.new()
	_screen.theme = GameHud.make_theme()
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_black)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_prompt = _words(24, 0.615, 0.665)
	_prompt.add_theme_font_override("font", GameHud.font("oswald"))
	_badge = _words(22, 0.575, 0.615)
	_badge.text = "E"
	_badge.add_theme_font_override("font", GameHud.font("oswald"))
	_badge.add_theme_color_override("font_color", GameHud.INK)
	_badge.add_theme_constant_override("outline_size", 0)
	_badge.add_theme_stylebox_override("normal", GameHud.sheet(Color(0.90, 0.86, 0.76), 2))      # a key cap, not a bracket
	_badge.anchor_left = 0.5
	_badge.anchor_right = 0.5
	_badge.offset_left = -17
	_badge.offset_right = 17
	_subtitle = _words(27, 0.84, 0.93)
	_note = _words(34, 0.36, 0.54)
	_note.add_theme_font_override("font", GameHud.font("limelight"))
	_tag = TextureRect.new()                                                # the luggage label tied to your heart
	_tag.texture = load("res://assets/signs/label_tag.jpg")
	_tag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tag.size = Vector2(250, 121)
	_tag.position = Vector2(22, 26)
	_tag.rotation = -0.045
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_tag)
	_day = Label.new()
	_day.add_theme_font_override("font", GameHud.font("special-elite"))
	_day.add_theme_font_size_override("font_size", 19)
	_day.add_theme_color_override("font_color", Color(0.17, 0.11, 0.09))
	_day.position = Vector2(24, 34)
	_tag.add_child(_day)
	_fever = FeverView.new()
	_fever.position = Vector2(26, 158)
	_fever.speak = subtitle
	_screen.add_child(_fever)
	for w: Node in find_children("*", "WorldEnvironment", true, false):
		_fever.environment = (w as WorldEnvironment).environment
	Options.changed.connect(_use_options)
	_use_options.call_deferred()
	_todo = _words(20, 0.0, 0.2)
	_todo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_todo.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_todo.anchor_right = 1.0
	_todo.offset_right = -24
	_todo.offset_top = 16
	_journal = PanelContainer.new()
	_screen.add_child(_journal)
	_journal.add_theme_stylebox_override("panel", GameHud.sheet(Color(0.84, 0.78, 0.63), 38))
	_journal.rotation = -0.012
	_journal_text = Label.new()
	_journal_text.custom_minimum_size = Vector2(860, 0)
	_journal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_journal_text.add_theme_font_size_override("font_size", 22)
	_journal_text.add_theme_font_override("font", GameHud.font("special-elite"))
	_journal_text.add_theme_color_override("font_color", GameHud.INK)
	var pages := ScrollContainer.new()
	pages.custom_minimum_size = Vector2(900, 720)
	pages.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_journal.add_child(pages)
	pages.add_child(_journal_text)
	_journal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_journal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_journal.grow_vertical = Control.GROW_DIRECTION_BOTH
	_journal.hide()
	_make_pause()
	_pause.hide()


func _words(size: int, top: float, bottom: float) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.set_meta("size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 9)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(l)
	l.anchor_left = 0.15
	l.anchor_right = 0.85
	l.anchor_top = top
	l.anchor_bottom = bottom
	l.offset_left = 0
	l.offset_right = 0
	l.offset_top = 0
	l.offset_bottom = 0
	return l


func _use_options() -> void:
	Options.picture(_fever.environment)
	walker.camera.fov = Options.fov()
	_subtitle.add_theme_font_size_override("font_size", int(_subtitle.get_meta("size") * Options.words()))
	_note.add_theme_font_size_override("font_size", int(_note.get_meta("size") * Options.words()))


func _show_day() -> void:
	var left := TownHost.LAST_DAY - World.day + 1
	while left <= 0:
		left += TownHost.EXTENSION
	_day.text = "" if table != null and table.get("sitting") else ("1 heart, on loan.\nDue back in %d days.\nDay %d. Still ticking." % [left, World.day] if World.flag("rent_over") == 0 else "1 heart. %s.\nNot due back.\nDay %d." % ["Yours" if World.flag("end_heart") == 1 else "On permanent loan", World.day])
	_tag.visible = _day.text != ""


func subtitle(text: String) -> void:
	if table != null and table.get("sitting") and text != "":             # the table has its own place for words
		(table.get("hud") as GameHud).tell_player(text)
		return
	_fade(_subtitle, text, 4.5)


func note(text: String) -> void:
	_fade(_note, text, 5.0)


func _fade(l: Label, text: String, seconds: float) -> void:
	l.text = text
	get_tree().create_timer(seconds).timeout.connect(_faded.bind(l, text))


func _faded(l: Label, text: String) -> void:
	if l.text == text and _intro < 0:
		l.text = ""
