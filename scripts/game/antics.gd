class_name Antics
extends Node
## Things you do with parts that aren't where they should be: throw an eye, send a hand ahead, swing on your own insides.
## Also slipping in what's been spilled, the radio, and the flat's small comforts.

const ROPE := 13.0
const FLAT := Vector3(15.5, 0.15, 10.0)
const PAPERS: Array = [[Color(0.50, 0.46, 0.28), Color(0.37, 0.38, 0.22)], [Color(0.45, 0.16, 0.20), Color(0.28, 0.07, 0.11)], [Color(0.16, 0.34, 0.38), Color(0.08, 0.20, 0.25)], [Color(0.55, 0.38, 0.48), Color(0.38, 0.20, 0.33)], [Color(0.60, 0.42, 0.14), Color(0.36, 0.20, 0.06)]]

var town: Node3D
var walker: Walker
var scout: CharacterBody3D
var _kind := ""
var _eye := Camera3D.new()
var _left := 0.0
var _pitch := 0.0
var _gut: MeshInstance3D
var _radio: Array = []
var _heard := -1
var _pet_time := 0.0
var _pet_home := Vector3.ZERO
var _jar: Node3D
var _jar_id := 0
var _hat: Node3D
var _portrait_eye: Node3D
var _pieces: Dictionary = {}                                                  # furniture: its node


func _ready() -> void:
	_radio = JSON.parse_string(FileAccess.get_file_as_string("res://data/radio.json"))
	_heard = randi() % _radio.size()
	_use(Vector3(-3.72, 0.7, -1.6), Vector3(0.7, 0.9, 0.8), "Turn the dial", radio)
	_use(Vector3(4.05, 0.56, -0.85), Vector3(0.3, 0.4, 0.7), "Put on the lucky socks", func() -> void: _treat("socks"))
	_use(Vector3(0.7, 0.5, -1.05), Vector3(1.6, 0.7, 0.9), "Have a nap", func() -> void: _treat("nap"))
	_use(Vector3(1.6, 0.5, 0.6), Vector3(0.5, 0.5, 0.5), "Stretch", func() -> void: _treat("stretch"))
	_use(Vector3(-4.2, 1.5, -2.9), Vector3(0.3, 1.2, 1.0), "Do the place up", decorate)
	_use(Vector3(0.35, 1.05, 3.45), Vector3(0.5, 0.4, 0.6), "Smoke half a cigar", func() -> void: _treat("cigar"))
	World.changed.connect(refresh)
	refresh()


func _use(at: Vector3, size: Vector3, words: String, what: Callable) -> void:
	Usable.make(town, FLAT + at, size, words, what)


func _treat(what: String) -> void:
	Link.to_host("home", {"do": "treat", "what": what})


func radio() -> void:
	_heard = (_heard + 1 + randi() % 3) % _radio.size()
	Sounds.play("card", 0.5, -8)
	town.call("subtitle", _radio[_heard])


func decorate() -> void:
	var box := _page("Modern Living, With Parts")
	GameHud.button(box, "Change the wallpaper", func() -> void: Link.to_host("home", {"do": "paper"}))
	for f: String in HomeHost.FURNITURE:
		var b := GameHud.button(box, HomeHost.FURNITURE[f][0] + ("  (yours)" if _pieces.has(f) else "  (one cheap part from your bag)"), func() -> void:
			town.call("_close_papers")
			Link.to_host("home", {"do": "buy", "what": f}))
		b.disabled = _pieces.has(f)
	_done(box)


func _furnish(f: String) -> Node3D:
	var n := Node3D.new()
	town.add_child(n)
	n.position = FLAT
	match f:
		"arms":
			for i in 5:
				var arm := TownBuilder._model(n, ["arm", "arm_brown", "arm_dark", "arm_pale", "arm_sunburn"][i], Vector3(0.3, 2.42, 0.2) + Vector3(0.42, 0, 0).rotated(Vector3.UP, i * TAU / 5), 0.62)
				arm.rotation = Vector3(0, i * TAU / 5, -1.25)
		"rug":
			TownBuilder._model(n, "skin_sunburn", Vector3(-2.3, 0.03, 0.2), 1.7).rotation = Vector3(-PI / 2, 0.4, 0)
		"hooks":
			BackRoom.tube(n, 0.02, 0.03, 1.7, Vector3(-3.9, 0.85, -0.35), Dressing.mat("dark"), 12)
			for i in 4:
				TownBuilder._model(n, ["hand", "hand_dark", "hand_old", "hand_painted"][i], Vector3(-3.9, 1.62 - 0.1 * (i % 2), -0.35) + Vector3(0.13, 0, 0).rotated(Vector3.UP, i * PI / 2 + 0.5), 0.22).rotation = Vector3(0, i * PI / 2 + 0.5, -0.9)
		"eye":
			n.position += Vector3(3.5, 1.72, 3.90)                                # over the bed, so it sees you sleep
			BackRoom.box(n, Vector3(0.62, 0.76, 0.05), Vector3.ZERO, BackRoom.mat(Color(0.55, 0.38, 0.13), 0.3, 0.4, 5.0))
			BackRoom.box(n, Vector3(0.50, 0.64, 0.06), Vector3.ZERO, BackRoom.mat(Color(0.12, 0.10, 0.09), 0.9))
			_portrait_eye = TownBuilder._model(n, "eye_green", Vector3(0, 0, -0.10), 0.30)
		"bowl":
			Dressing.jar(n, "eye_blue", Vector3(-2.2, 1.90, 3.5), 0.15, 0.24, Color(0.45, 0.70, 0.85, 0.30))
	return n


func refresh() -> void:
	for f: String in HomeHost.FURNITURE:
		if World.flag("furn_" + f) != 0 and not _pieces.has(f):
			_pieces[f] = _furnish(f)
	var paper: ShaderMaterial = town.get_meta("flat_paper") if town.has_meta("flat_paper") else null
	if paper != null:
		var c: Array = PAPERS[World.flag("paper") % PAPERS.size()]
		paper.set_shader_parameter("a", c[0])
		paper.set_shader_parameter("b", c[1])
	var ids := World.ledger.parts_at("jar:home")
	var now: int = ids[0] if not ids.is_empty() else 0
	if now != _jar_id:
		_jar_id = now
		if _jar != null:
			_jar.queue_free()
			_jar = null
		if now != 0:
			_jar = PartModel.loose(now, 0.16)
			town.add_child(_jar)
			_jar.position = FLAT + Vector3(0.06, 1.90, 3.82)


# ---------------------------------------------------------------- menus in the flat

func _page(title: String) -> VBoxContainer:
	var page := PanelContainer.new()
	var box := VBoxContainer.new()
	page.add_child(box)
	var l := Label.new()
	l.text = title
	box.add_child(l)
	GameHud.heading(l, 28)
	town.call("_open_papers", page)
	return box


func _done(box: VBoxContainer) -> void:
	GameHud.way_out(box, "Close it", func() -> void: town.call("_close_papers"))
	town.call("_place_papers")


func _rows(box: VBoxContainer, title: String, ids: Array, d: Dictionary) -> void:
	var l := Label.new()
	l.text = title if not ids.is_empty() else title + " Nothing."
	box.add_child(l)
	var row := HFlowContainer.new()
	row.custom_minimum_size.x = 760
	box.add_child(row)
	for id: int in ids.slice(0, 24):
		GameHud.part_button(row, World.ledger.kind_of(id), PartCatalog.part_name(World.ledger.kind_of(id)), func() -> void:
			town.call("_close_papers")
			Link.to_host("home", d.merged({"part": id})))


func fridge() -> void:
	var box := _page("The fridge")
	_rows(box, "Beside the milk. Nobody can pinch these.", World.ledger.parts_at("fridge:home"), {"do": "fetch"})
	_rows(box, "From your bag, to put in.", World.bag(Link.me), {"do": "store"})
	GameHud.button(box, "Drink the cold soup", func() -> void: _shut_and("soup"))
	GameHud.button(box, "Use the hand cream (next to the butter)", func() -> void: _shut_and("cream"))
	_done(box)


func _shut_and(what: String) -> void:
	town.call("_close_papers")
	_treat(what)


func jars() -> void:
	if _jar_id != 0 and randf() < 0.5:
		var part: Dictionary = World.ledger.part(_jar_id)
		var gossip := str(town.get("powers")._lines.pick_random())
		town.call("subtitle", "%s's %s, in the good jar: \"%s\"" % [World.person_name(part["owner"]), PartCatalog.part_name(part["kind"]).to_lower(), gossip])
		return
	var box := _page("The good jar")
	_rows(box, "Put one on show:", World.bag(Link.me), {"do": "jar"})
	if _jar_id != 0:
		GameHud.button(box, "Take out what's in it", func() -> void:
			town.call("_close_papers")
			Link.to_host("home", {"do": "jar"}))
	GameHud.button(box, "Just listen", func() -> void:
		town.call("_close_papers")
		town.call("subtitle", ["Ear in a jar: \"Say that again?\"", "Tongue in a jar: \"I shouldn't gossip. Pull up a chair.\"", "Finger in a jar points at the door. Then at you. Then at the door."].pick_random()))
	_done(box)


# ---------------------------------------------------------------- sending parts ahead

func _unhandled_input(event: InputEvent) -> void:
	if scout != null:
		var move := event as InputEventMouseMotion
		if move != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			scout.rotation.y -= move.relative.x * 0.0024
			_pitch = clampf(_pitch - move.relative.y * 0.0024, -1.2, 1.2)
		elif event.is_action_pressed("use"):
			_grab()
			recall()
		elif event.is_action_pressed("send_hand") or event.is_action_pressed("throw_eye"):
			recall()
		return
	if event.is_action_pressed("power") and walker.riding and not Powers.mine("baritone_lung"):
		radio()
	if walker.frozen or walker.riding or walker.carried_by != null:
		return
	if event.is_action_pressed("throw_eye"):
		send("eye")
	elif event.is_action_pressed("send_hand"):
		send("hand")
	elif event.is_action_pressed("gut"):
		swing()
	elif event.is_action_pressed("bag"):
		town.call("_open_mirror", true)


func send(kind: String) -> bool:
	var b := World.body(Link.me)
	if kind == "eye" and not (b.sees(&"eye_l") or b.sees(&"eye_r")):
		town.call("subtitle", "You reach for an eye to throw. There's nothing in there that would help.")
		return false
	if kind == "hand" and b.part_in(&"hand_l") == 0 and b.part_in(&"hand_r") == 0:
		town.call("subtitle", "You tell your hand to go on ahead. You haven't got one. Nothing goes on ahead.")
		return false
	_kind = kind
	_left = 14.0 if kind == "eye" else 30.0
	scout = CharacterBody3D.new()
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.09
	c.shape = s
	scout.add_child(c)
	scout.add_collision_exception_with(walker)
	town.add_child(scout)
	scout.global_position = walker.camera.global_position if kind == "eye" else walker.global_position + Vector3(0, 0.15, 0) - walker.global_basis.z * 0.35
	scout.rotation.y = walker.rotation.y
	_pitch = 0.0
	if kind == "eye":
		scout.velocity = -walker.camera.global_basis.z * 10.0 + Vector3(0, 2.5, 0)
	_eye = Camera3D.new()
	_eye.near = 0.02
	_eye.fov = 95.0
	_eye.position.y = 0.0 if kind == "eye" else 0.06
	scout.add_child(_eye)
	_eye.current = true
	if kind == "hand":                                                       # two fingers in the corner of your eye
		for x: float in [-0.05, 0.05]:
			TownBuilder._model(scout, "finger", Vector3(x, -0.03, -0.14), 0.09).rotation = Vector3(-1.2, 0, 0)
	walker.frozen = true
	Sounds.play("squelch_1", 1.2)
	town.call("subtitle", "You throw your eye. Look about. E to have it back." if kind == "eye" else "Your hand goes on ahead. Walk it about. E picks up what it finds, and brings it home.")
	return true


func recall() -> void:
	if scout == null:
		return
	scout.queue_free()
	scout = null
	walker.camera.current = true
	walker.frozen = false
	Sounds.play("squelch_2", 1.1)


func _in_the_vent() -> bool:
	return _kind == "hand" and Shops.VENT_INSIDE.has_point(scout.global_position)


func _grab() -> void:
	if _kind != "hand":
		return
	if _in_the_vent():
		Link.to_host("power", {"do": "hand_club"})
		return
	for id in World.ledger.parts_at("ground:"):
		if TownHost.spot(World.ledger.place_of(id)).distance_to(scout.global_position) < 1.2:
			Link.to_host("pickup", {"part": id, "hand": true})
			return


## Your intestine, thrown like a rope. It holds. It's had worse.
func swing() -> bool:
	if World.body(Link.me).part_in(&"stomach") == 0:
		town.call("subtitle", "You feel about for your insides, to use as a rope. They went with the stomach.")
		return false
	var from := walker.camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - walker.camera.global_basis.z * ROPE, 1, [walker.get_rid()])
	var hit := walker.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		town.call("subtitle", "It goes out a long way, touches nothing, and comes back in. You feel full.")
		return false
	walker.haul(hit["position"])
	Sounds.play("squelch_1", 0.7)
	return true


func _physics_process(delta: float) -> void:
	if scout == null:
		return
	_left -= delta
	if _kind == "hand":
		var wish := Input.get_vector("left", "right", "forward", "back")
		var go := scout.basis * Vector3(wish.x, 0, wish.y) * 2.4
		scout.velocity = Vector3(go.x, scout.velocity.y - 12.0 * delta, go.z)
		if scout.is_on_wall() and wish.length() > 0.1:                         # fingers find a way up
			scout.velocity.y = 1.5
	else:
		scout.velocity.y -= 9.0 * delta
		if scout.is_on_floor():
			scout.velocity = scout.velocity.move_toward(Vector3.ZERO, delta * 14.0)
	var was := scout.collision_mask
	scout.collision_mask = Shops.VENT_LAYER if _in_the_vent() else 1              # the room is inside a solid wall
	if scout.collision_mask == Shops.VENT_LAYER and was == 1:
		_left = maxf(_left, 25.0)
		town.call("subtitle", "Five hands look up from their cards. One of them pulls out a stool. E to be dealt in.")
	scout.move_and_slide()
	_eye.rotation.x = _pitch
	if _left <= 0.0 or scout.global_position.y < -4.0:
		recall()
		town.call("subtitle", "It comes back by itself. It doesn't say where it's been.")


func _process(delta: float) -> void:
	if _portrait_eye != null and _portrait_eye.is_visible_in_tree():
		_portrait_eye.look_at(walker.global_position + Vector3(0, 1.6, 0), Vector3.UP, true)
	walker.slippery = false
	for id in World.ledger.parts_at("ground:"):
		walker.slippery = walker.slippery or TownHost.spot(World.ledger.place_of(id)).distance_to(walker.global_position) < 1.1
	_draw_gut()
	_move_pet(delta)


func _draw_gut() -> void:
	if not walker.hauling.is_finite():
		if _gut != null:
			_gut.visible = false
		return
	if _gut == null:
		_gut = MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = 0.035
		m.bottom_radius = 0.045
		m.height = 1.0
		m.material = BackRoom.mat(Color(0.78, 0.36, 0.36), 0.15, 0.5, 6.0)
		_gut.mesh = m
		town.add_child(_gut)
	_gut.visible = true
	var a := walker.global_position + Vector3(0, 0.8, 0)
	var d := walker.hauling - a
	var y := d.normalized()
	var x := y.cross(Vector3(0.3, 0.2, 1)).normalized()
	_gut.global_transform = Transform3D(Basis(x, y * d.length(), x.cross(y)), a + d * 0.5)


## It lives under the table, and has places to be.
func _move_pet(delta: float) -> void:
	var things: Things = town.get("_things")
	if things == null or not things._all.has("pet"):
		return
	var n: Node3D = things._all["pet"][0]
	if not n.visible or World.flag("pet") != 9:
		return
	if _pet_home == Vector3.ZERO:
		_pet_home = n.position
		(n.get_child(0) as Node3D).rotation.x = PI / 2                         # down off its wrist, palm to the floor
	_pet_time += delta
	var t := _pet_time * 0.22
	var at := _pet_home + Vector3(sin(t * 2.1) * 1.3, 0, sin(t * 3.4) * 0.8)
	var d := at - n.position
	if d.length() > 0.0001:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z), 1.0 - exp(-6.0 * delta))
	n.position = at + Vector3(0, absf(sin(_pet_time * 11.0)) * 0.012, 0)
	if _hat == null and World.flag("pet_hat") == 1:
		_hat = Node3D.new()
		n.add_child(_hat)
		_hat.position = Vector3(0, 0.125, -0.03)
		BackRoom.tube(_hat, 0.055, 0.055, 0.006, Vector3.ZERO, Dressing.mat("black"), 20)
		BackRoom.tube(_hat, 0.026, 0.034, 0.04, Vector3(0, 0.022, 0), Dressing.mat("black"), 20)


func event(e: Dictionary) -> void:
	match e["type"]:
		"boost":
			World.body(Link.me).boost = e["boost"]
			if e["text"] != "":
				town.call("note", e["text"])
		"bonnet":
			var car: Car = town.get("car")
			if e["who"] == Link.me and walker.riding:
				car.camera.position = Vector3(0.1, 1.02, 1.55)
				get_tree().create_timer(4.0).timeout.connect(func() -> void:
					if walker.riding and town.get("_seat") != "":
						car.camera.position = (Car.SEATS[town.get("_seat")] as Vector3) + Vector3(0, 1.24, 0))
			Sounds.play("thud", 1.3)
			town.call("subtitle", "%s head goes through the windscreen and lands on the bonnet. \"I was TALKING,\" it says." % ["Your" if e["who"] == Link.me else World.person_name(e["who"]) + "'s"])
