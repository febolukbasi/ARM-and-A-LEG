extends Node3D
## The first street of Marrow with the House and your flat. You start at the casino table, as one does.

const TABLE_AT := Vector3(0, 0.15, 12.4)
const BED := Vector3(17.2, 0.2, 11.2)
const INTRO: Array[String] = ["Tick.", "Tick. That isn't your heart.", "Your heart is in a jar, on a shelf, behind a man called Tony. You bet it last night. You don't remember last night.", "The House has lent you another one. It's due back in thirty days.", "Tony is shuffling. He'd like to know if you're in."]

var walker: Walker
var table: Node3D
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
var _pause: PanelContainer
var _screen: Control
var _bag: BagScreen
var _time := 0.0
var _intro := -1
var _low_pass := AudioEffectLowPassFilter.new()
var _panner := AudioEffectPanner.new()


func _ready() -> void:
	TownBuilder.environment(self)
	TownBuilder.street(self)
	_singer = TownBuilder.casino(self)
	TownBuilder.flat(self)
	_make_doors()
	_make_screen()
	people = Pedestrians.new()
	people.spoke.connect(func(who: String, line: String) -> void: subtitle("%s: \"%s\"" % [who, line]))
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
	walker.looking_at.connect(func(text: String) -> void: _prompt.text = "" if text == "" else "[E]  " + text)
	table = Node3D.new()
	table.set_script(load("res://scripts/game/table.gd"))
	table.set("embedded", true)
	table.position = TABLE_AT
	table.rotation.y = PI
	add_child(table)
	table.connect("stood_up", _stood_up)
	_make_uses()
	_make_rain()
	_make_band()
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, _low_pass)
		AudioServer.add_bus_effect(0, _panner)
	Sounds.atmosphere(false)
	if World.hands_played == 0 and Link.is_host():
		walker.global_position = TABLE_AT + Vector3(0.9, 0.05, -2.0)
		_sit()
		_intro = 0
		_black.color.a = 1.0
		_note.text = INTRO[0]
		Sounds.play("loaner_heart")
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
	Usable.make(self, TABLE_AT + Vector3(0, 0.7, -1.2), Vector3(0.9, 1.3, 0.7), "Sit down for Flesh Poker", _sit)
	for i in 4:
		Usable.make(self, Vector3(-1.9 - i * 0.85, 1.1, 16.1), Vector3(0.7, 1.4, 0.5), "Shake the bandit's hand", func() -> void:
			Sounds.play("thud", 1.6, -8)
			subtitle(["The arm gives you a firm, professional handshake. You feel you have lost something.", "The arm waves you on. It's on its break.", "Three kidneys! The arm applauds, as best it can.", "It won't let go. It's lonely. You wait."].pick_random()))
	Usable.make(self, _singer.position, Vector3(0.8, 1.0, 0.8), "Applaud Lungciano", func() -> void:
		subtitle("Lungciano: \"%s\"" % ["Grazie. I am nothing but breath.", "You are too kind. I have no hands to clap back.", "The horn section is at the dentist."].pick_random()))
	var flat := Vector3(15.5, 0.15, 10.0)
	Usable.make(self, flat + Vector3(-0.8, 1.05, 3.45), Vector3(0.9, 0.5, 0.7), "Make a cup of tea", func() -> void:
		Sounds.play("kettle", 1.0, -6)
		Link.to_host("tea"))
	Usable.make(self, flat + Vector3(3.55, 0.6, 2.7), Vector3(1.2, 0.8, 2.1), "Sleep until tomorrow", func() -> void: Link.to_host("sleep"))
	Usable.make(self, flat + Vector3(-4.15, 1.35, 1.0), Vector3(0.4, 1.5, 0.9), "Operate on yourself in the mirror", _open_mirror)
	Usable.make(self, flat + Vector3(2.0, 1.2, -3.6), Vector3(1.2, 2.3, 0.4), "Use the bathroom (a stranger is in there)", func() -> void: Link.to_host("toilet"))
	Usable.make(self, flat + Vector3(-2.2, 0.9, 3.4), Vector3(0.8, 1.8, 0.9), "Look in the fridge", func() -> void:
		subtitle(["Milk. A foot. The milk has gone off.", "Half a lemon. Raw Barry has asked you to throw it out.", "A light comes on. Somebody in here says \"door\"."].pick_random()))
	Usable.make(self, flat + Vector3(-0.4, 1.9, 3.75), Vector3(2.3, 0.45, 0.5), "Listen to the jars", func() -> void:
		subtitle(["Ear in a jar: \"Say that again?\"", "Tongue in a jar: \"I shouldn't gossip. Pull up a chair.\"", "The empty jar is the only one with nothing to say."].pick_random()))


func _sit() -> void:
	walker.frozen = true
	walker.velocity = Vector3.ZERO
	walker.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_prompt.text = ""
	table.call("sit")
	Sounds.atmosphere(true)


func _stood_up() -> void:
	walker.frozen = false
	walker.visible = true
	walker.camera.current = true
	walker.global_position = TABLE_AT + Vector3(0, 0.05, -2.1)
	walker.rotation.y = 0.0
	Sounds.atmosphere(false)
	_grab_mouse()


func _open_mirror() -> void:
	walker.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_bag = BagScreen.new()
	_screen.add_child(_bag)
	_bag.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_bag.closed.connect(func() -> void:
		_bag.queue_free()
		_bag = null
		walker.frozen = false
		_grab_mouse())


func _unhandled_input(event: InputEvent) -> void:
	if _intro >= 0 and (event.is_action_pressed("use") or event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.is_pressed())):
		next_intro()
	elif event.is_action_pressed("ui_cancel") and _bag == null and _intro < 0:
		toggle_pause()


func next_intro() -> void:
	_intro += 1
	if _intro >= INTRO.size():
		_intro = -1
		_note.text = ""
		create_tween().tween_property(_black, "color:a", 0.0, 2.0)
		return
	_note.text = INTRO[_intro]
	Sounds.play("loaner_heart")


func toggle_pause() -> void:
	_pause.visible = not _pause.visible
	if not table.get("sitting"):
		walker.frozen = _pause.visible
		if _pause.visible:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			_grab_mouse()


# ---------------------------------------------------------------- messages

func _on_host(kind: String, data: Dictionary) -> void:
	if kind == "town":
		if not Link.is_host():
			World.clock = data["clock"]
			World.day = data["day"]
		_show_day()
	elif kind == "event":
		_event(data)


func _event(e: Dictionary) -> void:
	match e["type"]:
		"tea":
			var how := "The tongue is soothed." if e["tongue"] else "Without a tongue, most of it goes down your shirt. It still counts."
			note("+0.01% LUCK\n%s Total: %.2f%%.%s" % [how, float(e["luck"]) * 100.0, "\nYou need the toilet. This will show in your hands." if e["bursting"] else ""])
		"toilet":
			note("\"Occupied,\" says the stranger, and moves over. Much better.")
		"note":
			note(e["text"])
		"day":
			_black.color.a = 1.0
			create_tween().tween_property(_black, "color:a", 0.0, 3.0)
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
	if data.size() < 4 or not (data[0] is Vector3) or not (data[0] as Vector3).is_finite():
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
		_others[person] = {"rig": rig, "worn": {}, "to": data[0], "turn": 0.0}
		PartModel.dress(rig, World.body(person), _others[person]["worn"])
	var o: Dictionary = _others[person]
	o["to"] = data[0]
	o["turn"] = float(data[1]) + PI
	(o["rig"] as CharacterRig).speed = clampf(float(data[2]), 0, 6)
	(o["rig"] as CharacterRig).visible = int(data[3]) == 1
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
	for d: Array in [[Vector3(-0.95, 0.15, 6.0), 0.94, red, 1.0], [Vector3(0.95, 0.15, 6.0), -0.94, red, 1.0], [Vector3(12.55, 0.15, 6.0), 1.08, green, 1.0]]:
		var hinge := Node3D.new()
		add_child(hinge)
		hinge.position = d[0]
		BackRoom.box(hinge, Vector3(absf(d[1]), 2.26, 0.055), Vector3((d[1] as float) * 0.5, 1.14, 0), d[2])
		BackRoom.tube(hinge, 0.03, 0.03, 0.16, Vector3((d[1] as float) * 0.88, 1.02, 0), BackRoom.mat(Color(0.6, 0.45, 0.2), 0.3), 12).rotation.x = PI / 2
		_doors.append({"hinge": hinge, "side": signf(d[1]), "open": 0.0, "middle": Vector3(0, 0.15, 6.0) if d[2] == red else Vector3(13.1, 0.15, 6.0), "was": false})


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
		rig.position = rig.position.lerp(o["to"], 1.0 - exp(-12.0 * delta))
		rig.rotation.y = lerp_angle(rig.rotation.y, o["turn"], 1.0 - exp(-12.0 * delta))
	_move_doors(delta)
	var p := walker.global_position
	var now := "casino" if absf(p.x) < 5.8 and p.z > 6.0 else ("flat" if absf(p.x - 15.5) < 4.3 and p.z > 6.0 else "")
	if now != _inside:
		_inside = now
		if now == "casino":
			_someone_is_missing()
	_rain.visible = _inside == ""
	_rain.position = Vector3(p.x, 8.0, clampf(p.z, -5.0, 5.0)) + walker.basis * Vector3(0, 0, -3)
	_rain_sound.volume_db = lerpf(_rain_sound.volume_db, -9.0 if _inside == "" else -26.0, 1.0 - exp(-4.0 * delta))
	var breath := 1.0 + 0.07 * sin(_time * 4.8) + 0.03 * sin(_time * 11.0)
	_singer.scale = Vector3(breath, 1.0 + (breath - 1.0) * 0.5, breath)


# ---------------------------------------------------------------- words on the screen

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
	_prompt = _words(26, 0.56, 0.62)
	_subtitle = _words(27, 0.84, 0.93)
	_note = _words(34, 0.36, 0.54)
	_day = _words(21, 0.0, 0.05)
	_day.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_day.anchor_left = 0.0
	_day.offset_left = 24
	_day.offset_top = 16
	_pause = PanelContainer.new()
	_screen.add_child(_pause)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size.x = 440
	_pause.add_child(box)
	GameHud.button(box, "Carry on", toggle_pause)
	var l := Label.new()
	l.text = "WASD or arrows: move\nShift: hurry    E: use    Esc: this\nMouse or right stick: look\n\nVolume"
	box.add_child(l)
	var volume := HSlider.new()
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	volume.value_changed.connect(func(v: float) -> void: AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001))))
	box.add_child(volume)
	GameHud.button(box, "Save and leave", func() -> void:
		World.save_game()
		Link.close()
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	_pause.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause.hide()


func _words(size: int, top: float, bottom: float) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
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


func _show_day() -> void:
	var left := TownHost.LAST_DAY - World.day + 1
	while left <= 0:
		left += TownHost.EXTENSION
	_day.text = "" if table != null and table.get("sitting") else "Day %d.  Heart due back in %d days." % [World.day, left]


func subtitle(text: String) -> void:
	_fade(_subtitle, text, 4.5)


func note(text: String) -> void:
	_fade(_note, text, 5.0)


func _fade(l: Label, text: String, seconds: float) -> void:
	l.text = text
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if is_instance_valid(l) and l.text == text and _intro < 0:
			l.text = "")
