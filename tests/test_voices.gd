extends SceneTree
## Everything the script (tools/voices/script.py) says somebody says can be found and played by the game.


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var sounds := root.get_node("Sounds")
	var bad := 0
	var n := 0
	var mouth := Node3D.new()
	root.add_child(mouth)
	var talk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/talk.json"))
	for who: String in ["tony", "nigel", "clive", "barry", "elbows", "pim"]:
		for node: String in talk[who]["nodes"]:
			var t: Variant = talk[who]["nodes"][node]["text"]
			for line: String in (t if t is Array else [t]):
				n += 1
				if sounds.voice(who, line, mouth) <= 0.2:
					bad += 1
					print("FAIL no voice: %s/%s %s" % [who, node, line])
	for t: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://data/trials.json")) as Dictionary).values():
		for line: String in [t["charge"], t["witnesses"][0]["lines"][0]["text"]]:
			n += 1
			if sounds.voice("court", line) <= 0.2:
				bad += 1
				print("FAIL no voice in court: " + line)
	await process_frame
	n += 2
	if mouth.get_child_count() > 1:
		bad += 1
		print("FAIL somebody is talking over themselves")
	sounds.hush(mouth)
	await process_frame
	if mouth.get_child_count() != 0:
		bad += 1
		print("FAIL hush did not hush")
	print("voices: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
