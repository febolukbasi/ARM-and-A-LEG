extends Node3D
## The poker table, seen from your own chair. Shows what Link messages say happened; decides nothing.

const TOP := 0.76
const RADIUS := 0.74

## True inside the town, where the room already exists and you can get up and walk off.
var embedded := false
var sitting := false
var hud: GameHud
var rigs: Dictionary = {}
var worn: Dictionary = {}
var _looks: Dictionary = {}
var seats: Array[String] = []
var _view: Dictionary = {}
var _captions: Dictionary = {}
var _said: Array[String] = []
var _fans: Dictionary = {}
var _pile: Dictionary = {}
var _camera: Camera3D
var _look := Vector2.ZERO
var _lamp: SpotLight3D
var _time := 0.0
var _quiet := 6.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if embedded:
		BackRoom.furniture(self)
	else:
		BackRoom.build(self)
	_lamp = $Lamp as SpotLight3D
	_camera = Camera3D.new()
	_camera.fov = 62
	_camera.near = 0.03
	add_child(_camera)
	_camera.position = Vector3(0, 1.29, 1.02)
	hud = GameHud.new()
	add_child(hud)
	hud.action.connect(func(data: Dictionary) -> void: Link.to_host("poker", data))
	hud.deal_me_in.connect(func() -> void: hud.waiting(true); Link.to_host("ready"))
	hud.sew.connect(func(part: int, socket: StringName, stitches: Array[Vector2]) -> void: Link.to_host("sew", {"part": part, "socket": socket, "stitches": stitches}))
	hud.leave.connect(func() -> void:
		if embedded:
			stand()
		else:
			_leave())
	hud.visible = false
	Link.from_host.connect(_on_host)
	World.changed.connect(_dress_all)
	Sounds.atmosphere(true)
	if Link.is_host():
		var host := PokerHost.new()
		host.name = "Host"
		add_child(host)
	else:
		Link.to_host("look")
	if not embedded:
		sit()


signal stood_up
signal talk_to(who: String)


func sit() -> void:
	sitting = true
	hud.visible = true
	_camera.current = true
	Link.to_host("sit")


func stand() -> void:
	sitting = false
	hud.visible = false
	hud.close_sewing()
	_camera.current = false
	Link.to_host("stand")
	stood_up.emit()


func _exit_tree() -> void:
	Sounds.atmosphere(false)


func _leave() -> void:
	if Link.is_host():
		World.save_game()
	Link.close()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _on_host(kind: String, data: Dictionary) -> void:
	match kind:
		"table":
			_sit(data["seats"])
			if not data["playing"]:
				hud.waiting((data["ready"] as Array).has(Link.me))
		"view":
			_view = data
			hud.show_view(data)
			_update_people()
		"event":
			_event(data)


func _sit(order: Array) -> void:
	var same := seats.size() == order.size()
	for i in mini(seats.size(), order.size()):
		same = same and seats[i] == order[i]
	if same:
		return
	seats.assign(order)
	for who: String in rigs.keys():
		if not seats.has(who):
			for map: Dictionary in [rigs, _captions, _fans]:
				if map.has(who):
					(map[who] as Node).queue_free()
					map.erase(who)
			worn.erase(who)
			hud.forget_plate(who)
	var mine := maxi(seats.find(Link.me), 0)
	var wide := 0.86 if seats.size() <= 4 else (PI - TAU / seats.size()) * 0.82      # five or six need the whole table
	for i in seats.size():
		var who := seats[(mine + i) % seats.size()]
		# you sit at the front; the others spread along the far side so you can see every face
		var angle := 0.0 if i == 0 else PI + lerpf(-wide, wide, 0.5 if seats.size() == 2 else float(i - 1) / (seats.size() - 2)) * (0.75 if seats.size() == 3 else 1.0)
		if not rigs.has(who):
			_add_person(who)
		var rig: CharacterRig = rigs[who]
		var away := RADIUS + (0.42 if i == 0 else 0.36)
		rig.position = Vector3(sin(angle) * away, 0, cos(angle) * away)
		rig.rotation.y = angle + PI
		rig.face.visible = who != Link.me
		(_captions[who] as Label3D).position = Vector3(0.0, 1.50, 0.30)
		BackRoom.chair(rig)
	_dress_all()


func _add_person(who: String) -> void:
	var look := World.look(who)
	var rig := CharacterRig.create(look)
	rig.sitting = true
	rig.seat = 0.60
	add_child(rig)
	rigs[who] = rig
	_looks[who] = look
	worn[who] = {}
	if embedded and World.people.has(who):
		Usable.make(rig, Vector3(0, 0.95, 0), Vector3(0.6, 1.2, 0.6), "Talk to " + World.person_name(who), func() -> void: talk_to.emit(who))
	for pair: Array in [[_captions, 30, GameHud.PINK]]:
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.pixel_size = 0.0013
		l.font_size = pair[1]
		l.outline_size = 10
		l.modulate = pair[2]
		l.visible = who != Link.me
		rig.add_child(l)
		(pair[0] as Dictionary)[who] = l
	var fan := Node3D.new()
	fan.position = Vector3(0, 1.02, 0.36)
	rig.add_child(fan)
	_fans[who] = fan


func _dress_all() -> void:
	for who: String in rigs:                                               # somebody has a whole new skin
		var look := World.look(who)
		if look["outfit"] != _looks[who]["outfit"] or look["head"] != _looks[who]["head"]:
			_looks[who] = look
			(rigs[who] as CharacterRig).dress(look)
			worn[who] = {}
	for who: String in rigs:
		var rig: CharacterRig = rigs[who]
		PartModel.dress(rig, World.body(who), worn[who])
		if rig.face != null:
			rig.face.visible = who != Link.me
	hud.refresh()
	_update_people()


func _update_people() -> void:
	if _view.is_empty():
		return
	var on: bool = _view["phase"] != FleshPoker.Phase.DONE
	for who: String in rigs:
		var rig: CharacterRig = rigs[who]
		var p: Dictionary = (_view["people"] as Dictionary).get(who, {})
		var plays: bool = not p.is_empty() and not p["folded"]
		var body := World.body(who)
		rig.hold_l = on and plays and body.part_in(&"hand_l") != 0
		rig.hold_r = on and plays and body.part_in(&"hand_r") != 0 and not rig.hold_l
		_fan(who, p, plays)
		var target: Node3D = rigs.get(_view["turn"], null)
		rig.look_at_node(_camera if target == null or target == rig or _view["turn"] == Link.me else (target as CharacterRig).neck)
	Sounds.tension(clampf(float(_view["pot"]) / 160.0, 0, 1) if on else 0.0)


func _fan(who: String, p: Dictionary, plays: bool) -> void:
	var fan: Node3D = _fans[who]
	for c in fan.get_children():
		fan.remove_child(c)
		c.queue_free()
	if who == Link.me or not plays:
		return
	var cards: Array = p["cards"]
	var shown: Array = p["shown"]
	for i in 3:
		var face: int = cards[i] if not cards.is_empty() else (shown[i] if i < shown.size() else -1)
		var card := CardMesh.make(face)
		card.position = Vector3((i - 1) * 0.062, -absf(i - 1) * 0.008, 0.004 * i)
		card.rotation = Vector3(-0.12, 0, -(i - 1) * 0.16)
		fan.add_child(card)


func _event(e: Dictionary) -> void:
	var who: String = e.get("who", "")
	var named := World.person_name(who)
	var you := who == Link.me
	match e["type"]:
		"deal":
			_clear_table()
			hud.tell_player("Cards.")
			for i in 3:
				get_tree().create_timer(i * 0.12).timeout.connect(func() -> void: Sounds.play("card", randf_range(0.9, 1.1)))
		"bet":
			var words: Array[String] = []
			for id: int in e["parts"]:
				words.append(PartCatalog.part_name(World.ledger.kind_of(id)).to_lower())
				_throw_in(who, id)
			hud.did(who, "%s (%d)" % [", ".join(words), e["worth"]])
			if you and int(e["worth"]) >= 25 and World.body(Link.me).has_kind("accountant_eye"):
				hud.tell_player("The accountant's eye looks at the %s, then at you, then closes slowly." % words[0])
			_bark(who, "bet", 0.55)
		"check":
			hud.did(who, "checks")
		"fold":
			hud.tell_player("%s." % ("You are out" if you else named + " " + e["how"]))
			if e["how"] == "folds":
				_bark(who, "fold", 0.8)
		"slab":
			for i in 2:
				var card := CardMesh.make(e["cards"][i], 1.25)
				add_child(card)
				card.add_to_group("on_table")
				card.rotation.x = -PI / 2
				card.position = Vector3(-0.07 + i * 0.14, TOP + 0.012, 0.16)
			Sounds.play("card")
			hud.tell_player("On the slab: %s and %s." % [Cards.card_name(e["cards"][0]), Cards.card_name(e["cards"][1])])
		"tell":
			_tell(who)
		"leak":
			var line: String = {"taps": "'s fingers are tapping. That hand has never liked bad cards.", "glows": "'s nose lights up. That's what it does when it's lying.", "coughs": " coughs. Smoke everywhere. Those lungs love a good hand.", "weeps": " folds, and one eye weeps. It misses the money."}[e["how"]]
			if you:
				line = line.replace("'s", "r", ) if line.begins_with("'s") else line
			hud.tell_player(("You" if you else named) + line)
			if e["how"] in ["taps", "coughs"]:
				Sounds.play("thud", 2.2, -14)
		"peek":
			Sounds.play("card", 1.4, -8)
			hud.tell_player("Your hand lifts the corner of the deck. Next card: %s." % Cards.card_name(e["card"]))
		"swapped":
			Sounds.play("card", 1.5, -8)
			hud.tell_player("Nobody saw that.")
		"caught":
			Sounds.play("thud")
			hud.tell_player("A card falls out of %s. Everyone saw." % ("your sleeve" if you else named + "'s sleeve"))
			_bark(who, "caught", 1.0)
		"accused":
			var target := World.person_name(e["target"])
			Sounds.play("thud")
			hud.tell_player(("%s accused %s, and was right." if e["right"] else "%s accused %s, and was wrong. That costs a part.") % ["You" if you else named, target])
		"won":
			hud.tell_player("%s with %s%s." % ["You win" if you else named + " wins", e["hand"] if e["hand"] != "" else "nobody left to argue", ", on a coin toss" if e["tie"] else ""])
			Sounds.play("win" if you else "lose", 1.0, -4)
			_bark(who, "win", 1.0)
			_sweep(who)
		"loan":
			hud.tell_player("The House staples a %s on %s. It keeps count." % [PartCatalog.part_name(World.ledger.kind_of(e["part"])).to_lower(), "you" if you else named])
		"sewn":
			Sounds.play("stitch")
			hud.tell_player("%s sewed on a %s as a %s." % ["You" if you else named, PartCatalog.part_name(World.ledger.kind_of(e["part"])).to_lower(), GameHud.nice(e["socket"])])
		"no":
			hud.tell_player(e["why"])


## A nervous habit. You notice the movement with eyes and the sound with ears.
func _tell(who: String) -> void:
	if not rigs.has(who):
		return
	(rigs[who] as CharacterRig).tell()
	if World.body(Link.me).can("hear"):
		_caption(who, World.look(who).get("tell", "tap tap"), 1.6)
		Sounds.play("thud", 2.4, -16)


func _caption(who: String, text: String, seconds: float) -> void:
	var l: Label3D = _captions[who]
	l.text = text
	get_tree().create_timer(seconds).timeout.connect(_uncaption.bind(who, text))


func _uncaption(who: String, text: String) -> void:
	var l: Variant = _captions.get(who)
	if is_instance_valid(l) and l.text == text:
		l.text = ""


func _bark(who: String, about: String, chance: float) -> void:
	var lines: Array = (World.look(who).get("barks", {}) as Dictionary).get(about, [])
	if lines.is_empty() or _rng.randf() > chance or not rigs.has(who) or not World.body(who).can("speak"):
		if not lines.is_empty() and rigs.has(who) and not World.body(who).can("speak"):
			_caption(who, "mmf. mmf mmf.", 2.0)
		return
	var line: String = lines[_rng.randi() % lines.size()]
	(rigs[who] as CharacterRig).say(line, Sounds.voice(who, line, rigs[who]))
	hud.tell_player("%s: \"%s\"" % [World.person_name(who), line])
	_quiet = 9.0


func _throw_in(who: String, id: int) -> void:
	var model := PartModel.loose(id, 0.34)
	add_child(model)
	model.add_to_group("on_table")
	var from := Vector3(0, 1.0, 0)
	if rigs.has(who):
		from = (rigs[who] as Node3D).position * 0.9 + Vector3(0, 0.95, 0)
	var n := _pile.size()
	var spot := Vector2.from_angle(n * 2.4) * minf(0.10 + 0.045 * sqrt(n), 0.42)
	var box := PartModel.bounds(model)
	var flat := box.size.y > 0.16
	var to := Vector3(spot.x, TOP + (box.size.z if flat else box.size.y) * 0.45 + 0.006, spot.y - 0.14)
	_pile[id] = model
	model.position = from
	model.rotation = Vector3(_rng.randf() * 3, _rng.randf() * 3, 0)
	var land := Vector3(-PI / 2 if flat else 0.0, 0, _rng.randf_range(-PI, PI)) if flat else Vector3(0, _rng.randf_range(-PI, PI), 0)
	var delay := _rng.randf_range(0.0, 0.25)
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func() -> void: _spray(from))
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(model):
			model.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.35, 0), 0.0, 1.0, 0.5)
	tw.parallel().tween_property(model, "rotation", land, 0.5)
	tw.tween_callback(func() -> void: Sounds.play("thud", _rng.randf_range(0.8, 1.3), -6); _puddle(to))


func _spray(at: Vector3) -> void:
	Sounds.squelch()
	var p := CPUParticles3D.new()
	var drop := SphereMesh.new()
	drop.radius = 0.008
	drop.height = 0.016
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = BackRoom.blood()
	p.mesh = drop
	p.amount = 36 if Options.get_value("blood") == 0 else 10
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 0.85
	p.direction = Vector3.UP
	p.spread = 60
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 2.2
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.4
	add_child(p)
	p.position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


## A blot with a wobbly edge and a few fingers. It bulges a little, so the lamp glints on the rim.
func _splat() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(BackRoom.blood())
	var ring: Array[Vector3] = []
	var phase := _rng.randf() * TAU
	for i in 40:
		var a := TAU * i / 40.0
		var r := 0.40 + 0.06 * sin(a * 3.0 + phase) + 0.04 * sin(a * 7.0 - phase * 2.0) + 0.16 * pow(maxf(0.0, sin(a * 2.0 + phase * 3.0)), 12.0)
		ring.append(Vector3(cos(a), 0, sin(a)) * r)
	for i in 40:
		for k: Vector3 in [Vector3.ZERO, ring[i], ring[(i + 1) % 40]]:
			st.set_normal((Vector3.UP + k * 2.2).normalized())
			st.add_vertex(k)
	return st.commit()


func _puddle(at: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _splat()
	m.rotation.y = _rng.randf() * TAU
	m.add_to_group("on_table")
	add_child(m)
	m.position = Vector3(at.x, TOP + 0.004 + _pile.size() * 0.0002, at.z)
	m.scale = Vector3(0.01, 1, 0.01)
	create_tween().tween_property(m, "scale", Vector3(_rng.randf_range(0.10, 0.22), 1, _rng.randf_range(0.08, 0.18)), 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## The winner drags everything over to their side.
func _sweep(who: String) -> void:
	if not rigs.has(who):
		return
	var to: Vector3 = (rigs[who] as Node3D).position * 0.62
	for id: int in _pile:
		var m: Node3D = _pile[id]
		if is_instance_valid(m):
			create_tween().tween_property(m, "position", Vector3(to.x + _rng.randf_range(-0.12, 0.12), m.position.y, to.z + _rng.randf_range(-0.12, 0.12)), 1.1).set_delay(0.6).set_trans(Tween.TRANS_CUBIC)


func _clear_table() -> void:
	for n in get_tree().get_nodes_in_group("on_table"):
		n.queue_free()
	_pile.clear()


func _process(delta: float) -> void:
	_time += delta
	var screen := get_viewport().get_visible_rect().size
	var mouse := (get_viewport().get_mouse_position() / screen - Vector2(0.5, 0.5)).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	_look = _look.lerp(mouse, 1.0 - exp(-4.0 * delta))
	if sitting:
		_camera.rotation = Vector3(-0.20 - _look.y * 0.35, -_look.x * 0.7, sin(_time * 0.4) * 0.004)
		for who: String in rigs:
			if who != Link.me:
				var head := (rigs[who] as Node3D).to_global(Vector3(0, 1.50, 0))
				hud.place_plate(who, _camera.unproject_position(head), not _camera.is_position_behind(head))
	if _lamp != null:
		_lamp.light_energy = 3.4 * (1.0 - 0.25 * float(fmod(_time, 7.3) < 0.07))
		_lamp.rotation.z = sin(_time * 0.7) * 0.03
	_quiet -= delta
	if _quiet < 0.0 and Link.is_host():                                    # small talk between moves
		_quiet = _rng.randf_range(9.0, 17.0)
		var talkers := seats.filter(func(s: String) -> bool: return World.people.has(s) and World.body(s).can("speak"))
		if not talkers.is_empty():
			var who: String = talkers[_rng.randi() % talkers.size()]
			var lines: Array = World.people[who]["lines"]
			var line: String = lines[_rng.randi() % lines.size()]
			if _said.has(line):                                            # once is a habit, twice is a broken record
				return
			_said.append(line)
			if _said.size() > 8:
				_said.pop_front()
			(rigs[who] as CharacterRig).say(line, Sounds.voice(who, line, rigs[who]))
			hud.tell_player("%s: \"%s\"" % [World.person_name(who), line])
