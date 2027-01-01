class_name Powers
extends CanvasLayer
## What your special parts do to what you see, hear and touch. The host decides anything that matters (powers_host.gd).

const CONFESSIONS := "confessions"

var town: Node3D
var walker: Walker
var _lamp := SpotLight3D.new()
var _dark := ColorRect.new()
var _nose := Label.new()
var _listen := 20.0
var _bell := 25.0
var _was_in := ""
var _lines: Array = []


func _ready() -> void:
	layer = 0
	_lamp.light_color = Color(1.0, 0.93, 0.74)
	_lamp.light_energy = 7.0
	_lamp.spot_range = 26.0
	_lamp.spot_angle = 24.0
	_lamp.visible = false
	walker.camera.add_child(_lamp)
	_lamp.position = Vector3(0.05, 0.02, -0.1)
	var shade := ShaderMaterial.new()
	shade.shader = Shader.new()
	shade.shader.code = "shader_type canvas_item;\nuniform float left_eye = 1.0;\nuniform float right_eye = 1.0;\nvoid fragment(){\n\tfloat l = 1.0 - smoothstep(0.22, 0.46, UV.x);\n\tfloat r = smoothstep(0.54, 0.78, UV.x);\n\tfloat both = (1.0 - max(left_eye, right_eye)) * (0.72 + 0.28 * smoothstep(0.05, 0.5, distance(UV, vec2(0.5))));\n\tCOLOR = vec4(0.03, 0.0, 0.005, max(max(l * (1.0 - left_eye), r * (1.0 - right_eye)) * 0.94, both));\n}"
	_dark.material = shade
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	_nose.theme = GameHud.make_theme()
	_nose.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_nose.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_nose.offset_top = 18
	add_child(_nose)
	var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/street_talk.json"))
	_lines = t[CONFESSIONS]
	World.changed.connect(refresh)
	refresh()


static func mine(kind: String) -> bool:
	return World.body(Link.me).has_kind(kind)


func refresh() -> void:
	var body := World.body(Link.me)
	var l := body.sees(&"eye_l")
	var r := body.sees(&"eye_r")
	(_dark.material as ShaderMaterial).set_shader_parameter("left_eye", 1.0 if l else 0.0)
	(_dark.material as ShaderMaterial).set_shader_parameter("right_eye", 1.0 if r else 0.0)
	_dark.visible = not (l and r)
	_lamp.visible = mine("lighthouse_eye")


func _process(delta: float) -> void:
	var sitting: bool = town.table.get("sitting")
	_dark.visible = not sitting and not (World.body(Link.me).sees(&"eye_l") and World.body(Link.me).sees(&"eye_r"))
	_nose.visible = mine("drinker_nose") and not sitting
	if _nose.visible:
		var d := (Ways.DOORS["diner"] as Vector3) - walker.global_position
		var side := walker.global_basis.x.dot(d.normalized())
		var ahead := -walker.global_basis.z.dot(d.normalized())
		_nose.text = "The nose: SOUP OF THE DAY, %d m, %s" % [roundi(d.length()), "straight on" if ahead > 0.85 else ("behind you" if ahead < -0.7 else ("to the right" if side > 0 else "to the left"))]
	if mine("priest_ear"):
		_listen -= delta
		if _listen <= 0.0:
			_listen = randf_range(26, 48)
			overhear()
	if mine("boxer_ear"):
		_bell -= delta
		if _bell <= 0.0:
			_bell = randf_range(30, 60)
			Sounds.play("kettle", 2.6, -14)
			town.subtitle("Ding ding. Nobody else heard that. You put your fists up anyway.")
	if mine("leopard_buttocks"):
		for i in int(town.people.count()):
			if (town.people.place(i) as Vector3).distance_to(walker.global_position) < 6.0:
				town.people.stare(i, walker.camera)
	var now := Ways.room(walker.global_position)
	if now != _was_in:
		_through_a_door(_was_in, now)
		_was_in = now


func overhear() -> String:
	var near := ""
	var best := 11.0
	for who: String in World.people:
		var at := World.place(who)
		if at.size() == 4 and Vector3(at[0], at[1], at[2]).distance_to(walker.global_position) < best and not World.people[who].has("only_foot"):
			best = Vector3(at[0], at[1], at[2]).distance_to(walker.global_position)
			near = World.person_name(who)
	for i in int(town.people.count()):
		if (town.people.place(i) as Vector3).distance_to(walker.global_position) < best:
			best = (town.people.place(i) as Vector3).distance_to(walker.global_position)
			near = town.people.called(i)
	if near == "":
		return ""
	var line: String = _lines.pick_random()
	Sounds.voice("thought", line)
	town.subtitle("The priest's ear hears %s think: \"%s\"" % [near, line])
	return line


## Some parts have views on doors.
func _through_a_door(from: String, to: String) -> void:
	if mine("leopard_buttocks"):
		walker.push(-walker.global_basis.z * 3.0)
	if mine("famous_leg") and to != "" and from == "":
		var door: Vector3 = Ways.DOORS[to]
		if walker.global_position.x > door.x + 0.20:
			walker.push(Vector3(0, 0, -7.0))
			town.subtitle("The leg will not enter from stage right. It walks you back out, and waits for you to do it properly.")


## Your left mouse button, when you are not holding a gun. True if something happened.
func strike(target: String) -> bool:
	if not (mine("boxer_arm") or mine("huge_foot") or PowersHost.spare_arm(Link.me) != 0):
		return false
	Link.to_host("power", {"do": "shove", "what": target})
	return true


func talking_to(who: String) -> void:
	var name_ := World.person_name(who)
	if mine("grandma_arm") and randf() < 0.45:
		town.subtitle("Your arm pinches %s's cheek. \"Haven't you grown,\" it says, in the only way an arm can." % name_)
	elif mine("tattoo_arm") and randf() < 0.45:
		town.subtitle("%s reads your arm. \"Who's %s?\" You start to explain. It takes a while." % [name_, ["Sheila", "Big Dennis", "MUM (CROSSED OUT)", "The Crew of the Prudence"].pick_random()])
	elif mine("critic_stomach") and randf() < 0.45:
		town.subtitle("Your stomach, loudly: \"%s\"" % ["Underseasoned.", "We've eaten better in a lift.", "Is this the company we keep now?"].pick_random())


func struck_by(e: Dictionary) -> void:
	match e["type"]:
		"raid":
			if mine("boxer_arm"):                                             # it heard a bell
				walker.stun(1.6)
				town.subtitle("A whistle! Your arm goes into its corner and waits for a bucket.")
		"swing":
			Sounds.play("thud", 0.7)
			if e["who"] == Link.me:
				walker.kick()
				if e.get("club", "") != "" and randf() < 0.5:
					town.subtitle("You swing %s's arm. It %s." % [e["club"], ["makes a fist, to help", "covers its eyes, and hasn't any", "would like it known that it's a pianist", "slaps them again on the way back"].pick_random()])
		"song":
			var far := (e["at"] as Vector3).distance_to(walker.global_position)
			Sounds.play("band_horn", 0.5, -2.0 - far * 0.4)
			town.people.stop_all(e["at"], 18.0, 6.5)
			town.subtitle("%s sing%s one long, low note. The traffic stops. A dog takes its hat off." % ["You" if e["who"] == Link.me else World.person_name(e["who"]), "" if e["who"] == Link.me else "s"])
		"bath":
			Sounds.play("squelch_2", 0.6)
		"weighed":
			Sounds.play("thud", 0.9, -4)
		"wake_out":
			walker.global_position = Vector3(13.1, 0.3, 4.6)
			town.note("You wake up on the pavement. The window is open. The burglar's foot looks very pleased with itself.")
