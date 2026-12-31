extends SceneTree
## Plays real hands at the real table and saves pictures of what the player sees.
## xvfb-run godot --path . --fixed-fps 60 -s tests/play_shots.gd -- OUT_PREFIX [missing sockets, comma separated]

var out := ""
var table: Node
var link: Node
var world: Node


func _initialize() -> void:
	_run.call_deferred()


func _wait(seconds: float) -> void:
	RenderingServer.render_loop_enabled = false                       # faster without a GPU; needs --fixed-fps 60
	for i in int(seconds * 60):
		await process_frame
	RenderingServer.render_loop_enabled = true


func _shot(name_: String) -> void:
	for f in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s_%s.png" % [out, name_])


func _until_me() -> void:
	for i in 200:
		if table.hud.my_turn() or not table.hud.playing():
			return
		await _wait(0.25)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	link = root.get_node("Link")
	world = root.get_node("World")
	link.solo()
	world.reset()
	if args.size() > 1:
		world.ensure("p1")
		for socket in args[1].split(","):
			world.body("p1").lose(StringName(socket), "bag:p1")
	table = (load("res://scenes/table.tscn") as PackedScene).instantiate()
	root.add_child(table)
	await _wait(0.8)
	await _shot("1_seat")
	if args.size() > 1:
		table.hud.open_sewing(world.bag("p1")[0], StringName(args[1].split(",")[0]))
		await _wait(0.2)
		var cloth: Control = table.hud._sewing._cloth
		for i in 7:
			table.hud._sewing.add_at(table.hud._sewing._seam((i + 0.5) / 9.0) + Vector2(0, sin(i * 2.0) * 9))
		await _shot("2_sewing")
		table.hud.close_sewing()
	link.to_host("ready")
	await _until_me()
	table.hud.chosen.assign([&"kidney_l"])
	table.hud.refresh()
	await _shot("3_ante")
	link.to_host("poker", {"do": "bet", "sockets": [&"kidney_l"]})
	await _wait(1.2)
	await _until_me()
	await _wait(0.6)
	await _shot("4_first")
	if table.hud.my_turn():
		link.to_host("poker", {"do": "bet", "sockets": [&"foot_l", &"liver", &"eye_l"]})
	await _until_me()
	await _wait(0.8)
	await _shot("5_later")
	for i in 6:
		if table.hud.my_turn():
			var all: Array = table._view["people"].keys()
			if table._view["owed"] == 0:
				link.to_host("poker", {"do": "check"})
			else:
				link.to_host("poker", {"do": "bet", "sockets": [&"leg_r", &"spine"]})
		await _until_me()
	await _wait(2.2)
	await _shot("6_end")
	quit()
