extends SceneTree
## One player of an automated network game, without graphics. Started by tests/run_net_test.sh.
## Arguments: host|join NAME SECONDS [drop]    "drop" cuts the connection in the middle of a bet and comes back.

var link: Node
var world: Node
var table: Node
var role := ""
var drop := false
var dropped := false
var back := false
var hands := 0
var sewn := 0
var views := 0
var refused: Array[String] = []
var leaks := 0
var view: Dictionary = {}
var _next_ready := 0.0
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _limit := 20.0
var _token := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	role = args[0]
	_limit = float(args[2])
	drop = args.size() > 3
	_token = "test-token-" + args[1]
	_start.call_deferred(args[1])


func _start(person_name: String) -> void:
	link = root.get_node("Link")
	world = root.get_node("World")
	link.my_name = person_name
	link.set_token(_token)
	link.from_host.connect(_on_host)
	link.ended.connect(func(why: String) -> void: print(role, " ended: ", why))
	if role == "host":
		world.reset()
		var problem: String = link.host(24617)
		if problem != "":
			print("FAIL ", problem)
			quit(1)
			return
		table = (load("res://scripts/game/poker_host.gd") as GDScript).new()
		table.quick = true
		root.add_child(table)
	else:
		link.join("127.0.0.1", 24617)
		link.joined.connect(func() -> void: back = dropped)
	_ready_up()


func _ready_up() -> void:
	_next_ready = _time + 0.15


func _on_host(kind: String, data: Dictionary) -> void:
	if kind == "event":
		match data["type"]:
			"won": hands += 1
			"no": refused.append(data["why"])
			"sewn":
				if data["who"] == link.me:
					sewn += 1
	elif kind == "view":
		view = data
		views += 1
		for who: String in data["people"]:
			if who != link.me and data["phase"] != 3 and not (data["people"][who]["cards"] as Array).is_empty():
				leaks += 1
		if data["phase"] == 3:
			_ready_up()
		elif data["turn"] == link.me:
			_move.call_deferred()


func _move() -> void:
	if view.is_empty() or view["turn"] != link.me:
		return
	if drop and not dropped and hands >= 2 and view["phase"] == 1:
		dropped = true
		var problem_bet := _some(10)
		link.to_host("poker", {"do": "bet", "sockets": problem_bet})
		await create_timer(0.05).timeout
		link.close()
		await create_timer(1.0).timeout
		link.join("127.0.0.1", 24617)
		return
	var owed: int = view.get("owed", 0)
	if view["phase"] == 0:
		link.to_host("poker", {"do": "bet", "sockets": _some(view["ante"])})
	elif owed == 0:
		link.to_host("poker", {"do": "check"} if _rng.randf() < 0.6 or view["raises_left"] == 0 else {"do": "bet", "sockets": _some(9)})
	elif _rng.randf() < 0.35:
		link.to_host("poker", {"do": "fold"})
	else:
		link.to_host("poker", {"do": "bet", "sockets": _some(owed)})


func _some(need: int) -> Array:
	var out: Array = []
	var sum := 0
	var body: RefCounted = world.body(link.me)
	for socket: StringName in body.SOCKETS:
		if sum >= need:
			break
		if socket != &"head" and socket != &"heart" and body.part_in(socket) != 0 and PartCatalog.value(body.kind_in(socket)) > 0:
			out.append(socket)
			sum += PartCatalog.value(body.kind_in(socket))
	return out


func _process(delta: float) -> bool:
	_time += delta
	if _next_ready > 0.0 and _time < _limit * 0.7 and _time > _next_ready and link != null and link.me != "":
		_next_ready = _time + 1.0 if view.is_empty() or view["phase"] == 3 else 0.0
		for id: int in world.bag(link.me).slice(0, 2):
			var body: RefCounted = world.body(link.me)
			var gaps: Array = body.missing()
			if not gaps.is_empty():
				var stitches: Array[Vector2] = []
				for i in 9:
					stitches.append(Vector2((i + 0.5) / 9.0, 0.05))
				link.to_host("sew", {"part": id, "socket": gaps[0], "stitches": stitches})
		if view.is_empty() or view["phase"] == 3:
			link.to_host("sit")
			link.to_host("ready")
	if _time > _limit:
		_report()
		return true
	return false


func _report() -> void:
	var ledger: RefCounted = world.ledger
	var ids: Array = ledger.parts_at("")
	ids.sort()
	var places := ""
	for id: int in ids:
		places += "%d=%s;" % [id, ledger.place_of(id)]
	print("REPORT %s hands=%d sewn=%d views=%d leaks=%d parts=%d problems=%s refused=%s dropped=%s back=%s sum=%s" % [role, hands, sewn, views, leaks, ids.size(), ledger.problems(), refused.size(), dropped, back, places.md5_text().left(8)])
	if not refused.is_empty():
		print("  refusals: ", refused.slice(0, 5))
