class_name Things
extends Node3D
## What the stories put in the world: parcels, coffins, a picket line of legs. Each appears when its flags say so. Also the
## finger that points at where a job wants you.

var _all: Dictionary = {}                                            # id -> [node, conditions, usable]
var _finger := Node3D.new()
var _job := Label.new()
var _left := 0.0
var _text := ""
var _time := 0.0
var screen: Node


func _ready() -> void:
	for id: String in World.things:
		var t: Dictionary = World.things[id]
		var n := Node3D.new()
		add_child(n)
		n.position = t["at"]
		n.rotation.y = t["turn"]
		_model(n, t["model"], t["size"], t["up"], t["name"])
		var low: float = {"coffin": 0.5, "crate": 0.4, "board": 1.2, "giant": 1.0, "plane": 1.5}.get(t["model"], t["up"])
		var size := maxf(0.7, t["size"]) if not t["model"] in ["coffin"] else 1.9
		_all[id] = [n, t["if"], Usable.make(n, Vector3(0, low, 0), Vector3(size, maxf(0.9, t["size"]), maxf(0.7, t["size"] * 0.6)), t["prompt"], func() -> void: Link.to_host("talk", {"who": id}))]
	World.changed.connect(show_all)
	show_all()
	add_child(_finger)
	TownBuilder._model(_finger, "finger", Vector3.ZERO, 0.9).rotation.x = PI
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.65)
	light.light_energy = 2.5
	light.omni_range = 5.0
	_finger.add_child(light)
	_finger.visible = false
	screen.add_child(_job)
	_job.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 20)
	_job.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_job.add_theme_font_size_override("font_size", 26)
	_job.add_theme_constant_override("outline_size", 8)
	_job.add_theme_color_override("font_outline_color", Color(0.1, 0.02, 0.04))


func show_all() -> void:
	for id: String in _all:
		var on := World.allows(_all[id][1])
		(_all[id][0] as Node3D).visible = on
		(_all[id][2] as Usable).collision_layer = 2 if on else 0


func job(e: Dictionary) -> void:
	_text = e["text"]
	_left = e["left"]
	_finger.visible = _text != "" and e.get("point", true)
	_finger.position = (e["at"] as Vector3) + Vector3(0, 2.6, 0)
	_job.visible = _text != ""


func _process(delta: float) -> void:
	_time += delta
	if _finger.visible:
		_left = maxf(0.0, _left - delta)
		_finger.rotation.y += delta * 1.5
		_finger.position.y += cos(_time * 3.0) * 0.25 * delta
		_job.text = "%s   %d:%02d" % [_text, int(_left) / 60, int(_left) % 60]


static func _model(n: Node3D, kind: String, size: float, up: float, title := "") -> void:
	match kind:
		"none": pass
		"crate":
			TownBuilder.solid(n, Vector3(size, size * 0.75, size * 0.8), Vector3(0, size * 0.375, 0), Dressing.mat("wood"))
			for s: float in [-0.42, 0.42]:
				BackRoom.box(n, Vector3(size * 0.06, size * 0.77, size * 0.82), Vector3(size * s, size * 0.385, 0), Dressing.mat("dark"))
			BackRoom.box(n, Vector3(size * 0.3, 0.005, size * 0.2), Vector3(0, size * 0.755, size * 0.1), Dressing.mat("paper"))
		"coffin":
			TownBuilder.solid(n, Vector3(1.9, 0.46, 0.62), Vector3(0, 0.50, 0), Dressing.mat("wood"))
			BackRoom.box(n, Vector3(1.96, 0.05, 0.68), Vector3(0, 0.76, 0), Dressing.mat("dark"))
			for x: float in [-0.7, 0.7]:
				BackRoom.box(n, Vector3(0.1, 0.28, 0.6), Vector3(x, 0.14, 0), Dressing.mat("dark"))
				for z: float in [-0.33, 0.33]:
					BackRoom.box(n, Vector3(0.22, 0.03, 0.03), Vector3(x * 0.7, 0.56, z), Dressing.mat("gold"))
		"judges":
			TownBuilder.solid(n, Vector3(2.6, 0.75, 0.6), Vector3(0, 0.375, 0), Dressing.mat("velvet"))
			BackRoom.box(n, Vector3(2.7, 0.04, 0.7), Vector3(0, 0.77, 0), Dressing.mat("gold"))
			Signs.letters(n, "THE FAIREST OF SOME", "rye", Vector3(0, 2.1, -0.3), 0.18, 0.03, Dressing.glow(Color(1.0, 0.62, 0.25), 1.6), 0.0)
			for i in 3:
				_head(n, ["granny", "elder", "punk"][i], Vector3(-0.9 + i * 0.9, 0.95, -0.1), 0.32)
				BackRoom.box(n, Vector3(0.26, 0.20, 0.01), Vector3(-0.9 + i * 0.9, 0.55, 0.31), Dressing.mat("paper"))
		"plane":                                                             # held together by a hundred people hoping
			BackRoom.tube(n, 1.15, 1.15, 7.0, Vector3(0, 1.9, 0), Dressing.mat("enamel"), 32).rotation.z = PI / 2
			BackRoom.tube(n, 0.35, 1.15, 1.5, Vector3(-4.2, 1.9, 0), Dressing.mat("red"), 32).rotation.z = PI / 2
			BackRoom.tube(n, 1.15, 0.25, 2.2, Vector3(4.55, 2.0, 0), Dressing.mat("enamel"), 32).rotation.z = PI / 2
			BackRoom.box(n, Vector3(1.7, 0.14, 9.0), Vector3(-0.4, 2.5, 0), Dressing.mat("enamel"))
			BackRoom.box(n, Vector3(1.0, 0.10, 3.4), Vector3(5.2, 2.3, 0), Dressing.mat("enamel"))
			BackRoom.box(n, Vector3(1.1, 1.7, 0.10), Vector3(5.2, 3.1, 0), Dressing.mat("red"))
			BackRoom.box(n, Vector3(7.2, 0.16, 0.02), Vector3(0, 1.75, 1.15), Dressing.mat("red"))
			TownBuilder.solid(n, Vector3(9.0, 2.4, 2.1), Vector3(0, 1.9, 0), Dressing.mat("black")).visible = false
			for s: float in [-1.0, 1.0]:
				BackRoom.tube(n, 0.05, 0.05, 0.9, Vector3(-0.6, 0.6, s * 0.9), Dressing.mat("iron"), 8)
				TownBuilder._model(n, "foot", Vector3(-0.7, 0.16, s * 0.9), 0.5).rotation.y = -PI / 2
				for i in 7:                                                       # everybody's been very nice about it
					BackRoom.tube(n, 0.2, 0.2, 0.03, Vector3(-2.9 + i * 0.85, 2.15, s * 1.14), Dressing.glow(Color(1.0, 0.8, 0.5), 0.9), 18).rotation.x = PI / 2
					if s > 0.0 and i % 2 == 0:
						_head(n, ["giggler", "nervous", "granny", "teen"][i / 2], Vector3(-2.9 + i * 0.85, 2.13, 1.12), 0.3)
			for i in 3:
				var blade := BackRoom.box(n, Vector3(0.05, 1.5, 0.16), Vector3(-5.0, 1.9, 0), Dressing.mat("wood"))
				blade.rotation.x = i * TAU / 3
			Signs.letters(n, "AIR MARROW", "rye", Vector3(1.9, 3.15, 0.3), 0.4, 0.04, Dressing.glow(Color(1.0, 0.62, 0.25), 1.2), 0.0)
		"pedestal":
			TownBuilder.solid(n, Vector3(0.4, 0.85, 0.4), Vector3(0, 0.425, 0), Dressing.mat("stone"))
			BackRoom.box(n, Vector3(0.34, 0.08, 0.34), Vector3(0, 0.89, 0), Dressing.mat("velvet"))
			BackRoom.box(n, Vector3(0.09, 0.11, 0.03), Vector3(0, 0.98, 0), Dressing.mat("cloth"))
			BackRoom.box(n, Vector3(0.04, 0.04, 0.01), Vector3(0.10, 0.94, 0.10), Dressing.mat("paper"))
		"telescope":
			for i in 3:
				var leg := BackRoom.tube(n, 0.02, 0.03, 1.35, Vector3(sin(i * TAU / 3) * 0.2, 0.66, cos(i * TAU / 3) * 0.2), Dressing.mat("wood"), 8)
				leg.rotation = Vector3(-cos(i * TAU / 3) * 0.3, 0, sin(i * TAU / 3) * 0.3)
			BackRoom.tube(n, 0.09, 0.14, 0.95, Vector3(0, 1.48, 0), Dressing.mat("gold"), 20).rotation.x = -0.9
			TownBuilder._model(n, "eye", Vector3(0, 1.20, 0.40), 0.2)
		"giant":                                                             # the rest of him is under the quay, mostly
			var g := _head(n, "elder", Vector3(0, up, 0), size)
			g.rotation = Vector3(-PI / 2, PI / 2, 0)
			for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
				for shape: String in ["blink_l", "blink_r"]:
					if m.find_blend_shape_by_name(shape) >= 0:
						m.set_blend_shape_value(m.find_blend_shape_by_name(shape), 1.0)
			var bed := BackRoom.tube(n, 1.0, 1.15, 5.2, Vector3(3.9, 0.35, -0.1), Dressing.mat("blue"), 28)
			bed.rotation.z = PI / 2
			for k in 5:
				BackRoom.tube(n, 1.17, 1.17, 0.35, Vector3(2.0 + k * 0.95, 0.35, -0.1), Dressing.mat(["red", "cloth"][k % 2]), 28).rotation.z = PI / 2
			TownBuilder.solid(n, Vector3(5.2, 1.5, 2.2), Vector3(3.9, 0.75, -0.1), Dressing.mat("blue")).visible = false
			TownBuilder.solid(n, Vector3(size * 0.8, size * 0.6, size * 0.5), Vector3(0, size * 0.3, -size * 0.1), Dressing.mat("black")).visible = false
		"coat":
			BackRoom.box(n, Vector3(0.44, 0.95, 0.12), Vector3(0, 0, 0), Dressing.mat("china"))
			for s: float in [-1.0, 1.0]:
				BackRoom.box(n, Vector3(0.13, 0.68, 0.11), Vector3(0.28 * s, 0.10, 0), Dressing.mat("china")).rotation.z = 0.12 * s
				BackRoom.box(n, Vector3(0.14, 0.15, 0.02), Vector3(0.12 * s, -0.18, 0.065), Dressing.mat("cloth"))
			BackRoom.box(n, Vector3(0.01, 0.9, 0.01), Vector3(0, 0, 0.062), Dressing.mat("dark"))
		"board":
			for x: float in [-0.55, 0.55]:
				TownBuilder.solid(n, Vector3(0.07, 2.0, 0.07), Vector3(x, 1.0, 0), Dressing.mat("wood"))
			BackRoom.box(n, Vector3(1.2, 1.0, 0.05), Vector3(0, 1.45, 0), Dressing.mat("green"))
			Signs.letters(n, title.to_upper(), "rye", Vector3(0, 2.05, 0), 0.13, 0.03, Dressing.glow(Color(1.0, 0.62, 0.25), 1.6), 0.0)
			for i in 9:
				BackRoom.box(n, Vector3(0.24, 0.20 + 0.03 * (i % 3), 0.01), Vector3(-0.4 + (i % 3) * 0.4, 1.15 + (i / 3) * 0.30, 0.032), Dressing.mat("paper")).rotation.z = 0.12 * sin(i * 2.7)
			TownBuilder._model(n, "nose", Vector3(0.1, 1.45, -0.08), 0.12).rotation.y = PI
		_ when kind.begins_with("head_"):
			_head(n, kind.trim_prefix("head_"), Vector3(0, up, 0), size)
		_:
			TownBuilder._model(n, kind, Vector3(0, up, 0), size)


static func _head(n: Node3D, who: String, at: Vector3, size: float) -> Node3D:
	var holder := Node3D.new()
	n.add_child(holder)
	holder.position = at
	var m := (load(CharacterRig.HEADS % who) as PackedScene).instantiate() as Node3D
	holder.add_child(m)
	var b := PartModel.bounds(m)
	var k := size / maxf(b.size.x, maxf(b.size.y, b.size.z))
	m.scale *= k
	m.position = -b.get_center() * k
	return holder
