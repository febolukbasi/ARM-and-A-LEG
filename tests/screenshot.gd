extends SceneTree
## Saves pictures of a scene. godot --path . -s tests/screenshot.gd -- SCENE OUT_PREFIX SECONDS [SECONDS ...]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.add_child((load(args[0]) as PackedScene).instantiate())
	var clock := 0.0
	for i in range(2, args.size()):
		# Skips drawing while waiting, which is slow without a GPU. Needs --fixed-fps 60.
		# Remove this switch if the scene uses GPU particles.
		RenderingServer.render_loop_enabled = false
		while clock < args[i].to_float():
			await process_frame
			clock += 1.0 / 60.0
		RenderingServer.render_loop_enabled = true
		for f in 5:
			await process_frame
			clock += 1.0 / 60.0
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s%d.png" % [args[1], i - 1])
	quit()
