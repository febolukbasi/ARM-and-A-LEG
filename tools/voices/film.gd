extends SceneTree
## Films the voice sample: each person's head, mouth driven by the loudness of their recording.
const FPS := 24.0
var show: Dictionary


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	show = JSON.parse_string(FileAccess.get_file_as_string(dir + "/cues.json"))
	var people: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json"))
	var stage := (load("res://scenes/face_viewer.tscn") as PackedScene).instantiate()
	stage.set_script(null)
	root.add_child(stage)
	for c in stage.get_children():
		if c is CanvasLayer or c is Control:
			c.visible = false
	var cam := stage.get_node("Camera") as Camera3D
	cam.fov = 26.0
	cam.current = true
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var labels: Array[Label] = []
	for d: Array in [[46, 850, Color(1.0, 0.55, 0.62)], [42, 915, Color.WHITE]]:
		var l := Label.new()
		l.position = Vector2(160, d[1])
		l.size = Vector2(1600, 150)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", d[0])
		l.add_theme_color_override("font_color", d[2])
		l.add_theme_constant_override("outline_size", 14)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		layer.add_child(l)
		labels.append(l)
	var rig: CharacterRig
	var now := ""
	var frames := int(float(show["length"]) * FPS)
	var i_cue := 0
	var cues: Array = show["cues"]
	var part := int(OS.get_cmdline_user_args()[1])
	for f in range(frames * part / 4, frames * (part + 1) / 4):
		if FileAccess.file_exists(dir + "/fr/%05d.jpg" % f):             # so a stopped run can go on
			continue
		var t := f / FPS
		while i_cue < cues.size() - 1 and t > float(cues[i_cue + 1]["start"]) - minf(0.3, float(cues[i_cue]["gap"]) * 0.5):
			i_cue += 1
		var cue: Dictionary = cues[i_cue]
		var who := str(cue["who"])
		var person := "mikes" if who.begins_with("mike") else who
		if person != now:
			now = person
			if rig != null:
				rig.queue_free()
			rig = CharacterRig.new()
			root.add_child(rig)
			var d: Dictionary = people.get(person, {"head": "gary", "outfit": "ferris"}).duplicate(true)
			d.erase("voice")
			rig.dress(d)
			for w in 3:
				await process_frame
			var at := rig.face.global_position
			cam.global_position = at + Vector3(0.12, 0.02, 1.15 if person != "mikes" else 1.45)
			cam.look_at(at + Vector3(0, -0.02, 0))
			rig.look_at_node(cam)
			rig.face.set_process(false)
			if rig.second != null:
				rig.second.set_process(false)
		var talking := rig.face
		if who == "miker" and rig.second != null:
			talking = rig.second
		var k := int((t - float(cue["start"])) * 30.0)
		var loud: Array = cue["loud"]
		var open := 0.0
		if k >= 0 and k < loud.size():
			open = clampf(float(loud[k]) * 4.2, 0.0, 1.0)
		await process_frame
		var letter := Vector3.ZERO
		if open > 0.0:
			var words := str(cue["text"]).to_lower()
			letter = FaceRig.mouth_for(words[clampi(int(float(k) / loud.size() * words.length()), 0, words.length() - 1)])
		for one: FaceRig in [rig.face, rig.second]:
			if one == null:
				continue
			one._process(1.0 / FPS)
			if one == talking:
				one.set_shape(&"jaw_open", open * 0.75)
				one.set_shape(&"mouth_wide", letter.y * open)
				one.set_shape(&"mouth_round", letter.z * open)
				one.set_shape(&"brows_up", open * 0.35)
		labels[0].text = str(cue["name"])
		labels[1].text = str(cue["text"]) if t >= float(cue["start"]) - 0.1 and t < float(cue["end"]) + 0.3 else ""
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(dir + "/fr/%05d.jpg" % f, 0.9)
	quit()
