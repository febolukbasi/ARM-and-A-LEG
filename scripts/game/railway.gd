class_name Railway
extends Node3D
## The Meat Train: up on the viaduct, between Marrow Central and Elbow Lane Halt. The seats are warm, the walls breathe,
## and it is always on time, because it only looks at the shared clock. You go up in a lift, walk across, and get in.

const DECK := 14.0
const TRACK := -73.0
const CENTRAL := 77.6
const HALT := -30.0
const STAND := 18.0                                                  # seconds at each platform
const TRAVEL := 17.0
const LIFT_TIME := 6.5

var town: Node3D
var walker: Walker
var riding := false
var _train := Node3D.new()
var _saloon: Node3D
var _lifts: Array[Dictionary] = []
var _lift := -1                                                      # the one you are standing in
var _throb := 0.0
var _said := 0


func _ready() -> void:
	name = "railway"
	_viaduct()
	_platform(CENTRAL, "station", -60.4)
	_platform(HALT, "dock_west", -57.4)
	_make_train()


## 0 at Central, 1 at the Halt; and the seconds until it moves (negative while it is moving).
static func timetable(clock: float) -> Vector2:
	var t := fposmod(clock, 2.0 * (STAND + TRAVEL))
	if t < STAND:
		return Vector2(0.0, STAND - t)
	if t < STAND + TRAVEL:
		return Vector2(smoothstep(0.0, 1.0, (t - STAND) / TRAVEL), -1.0)
	if t < 2.0 * STAND + TRAVEL:
		return Vector2(1.0, 2.0 * STAND + TRAVEL - t)
	return Vector2(1.0 - smoothstep(0.0, 1.0, (t - 2.0 * STAND - TRAVEL) / TRAVEL), -1.0)


func _viaduct() -> void:
	var n := Node3D.new()
	add_child(n)
	var brick := TownBuilder.facade(Color(0.20, 0.13, 0.11), 301.0, 0.0, 30.0)
	for i in 18:
		BackRoom.box(self, Vector3(1.8, 12.5, 3.4), Vector3(-48 + i * 11.5, 6.25, TRACK), brick)
	BackRoom.box(self, Vector3(216, 1.6, 4.2), Vector3(52, 13.2, TRACK), brick)
	BackRoom.box(n, Vector3(216, 0.8, 0.12), Vector3(52, 14.4, TRACK - 1.95), Dressing.mat("iron"))
	for z: float in [-0.7, 0.7]:
		BackRoom.box(n, Vector3(216, 0.10, 0.08), Vector3(52, 14.05, TRACK + z), Dressing.mat("tin"))
	Dressing.gather(n)


func _platform(x: float, board: String, lift_z: float) -> void:
	var n := Node3D.new()
	add_child(n)
	var south := lift_z - 1.35                                              # where the lift arrives
	var north := TRACK + 1.75
	var deep := south - north
	var mid := (south + north) * 0.5
	TownBuilder.solid(n, Vector3(15, 0.3, deep), Vector3(x, DECK - 0.15, mid), TownBuilder.ground(Color(0.17, 0.16, 0.15), true))
	for i in 4:                                                              # legs, iron ones
		BackRoom.box(n, Vector3(0.25, DECK, 0.25), Vector3(x - 7.0 + (i % 2) * 14.0, DECK * 0.5 - 0.1, (south - 0.3) if i < 2 else mid - 1.5), Dressing.mat("iron"))
	for r: Array in [[Vector3(5.9, 1.3, 0.12), Vector3(x - 4.5, DECK + 0.6, south)], [Vector3(5.9, 1.3, 0.12), Vector3(x + 4.5, DECK + 0.6, south)], [Vector3(0.12, 1.3, deep), Vector3(x - 7.5, DECK + 0.6, mid)], [Vector3(0.12, 1.3, deep), Vector3(x + 7.5, DECK + 0.6, mid)]]:
		var wall := TownBuilder.solid(n, Vector3((r[0] as Vector3).x, 2.4, (r[0] as Vector3).z), (r[1] as Vector3) + Vector3(0, 0.5, 0), Dressing.mat("green"))
		wall.get_child(0).visible = false
		BackRoom.box(n, Vector3((r[0] as Vector3).x, 0.07, 0.07 if (r[0] as Vector3).z < 1 else (r[0] as Vector3).z), (r[1] as Vector3) + Vector3(0, 0.5, 0), Dressing.mat("green"))
		var long := maxf((r[0] as Vector3).x, (r[0] as Vector3).z)
		for k in int(long / 0.3):
			var off := -long * 0.5 + 0.15 + k * 0.3
			BackRoom.box(n, Vector3(0.03, 1.1, 0.03), (r[1] as Vector3) + (Vector3(off, 0, 0) if (r[0] as Vector3).x > 1 else Vector3(0, 0, off)), Dressing.mat("green"))
	# the platform edge: closed while the train is away, because of last time
	var gate := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(15, 3, 0.2)
	c.shape = s
	gate.add_child(c)
	gate.position = Vector3(x, DECK + 1.5, north + 0.1)
	add_child(gate)
	BackRoom.box(n, Vector3(15, 0.02, 0.35), Vector3(x, DECK + 0.012, north + 0.35), Dressing.mat("enamel"))
	# roof, clock, bench, board
	for k in 2:
		BackRoom.tube(n, 0.07, 0.10, 3.0, Vector3(x - 4.0 + k * 8.0, DECK + 1.5, mid - 0.6), Dressing.mat("green"), 12)
	BackRoom.box(n, Vector3(12, 0.10, 3.2), Vector3(x, DECK + 3.05, mid - 0.6), Dressing.mat("green")).rotation.x = 0.05
	Signs.put(n, board, Vector3(x, DECK + 2.55, mid + 0.2), 4.2)
	Signs.put(n, board, Vector3(x, 4.6 if x > 0 else 5.4, lift_z - 1.28), 4.0)
	TownBuilder.solid(n, Vector3(2.2, 0.08, 0.5), Vector3(x + 3.6, DECK + 0.45, mid - 0.4), Dressing.mat("wood"))
	BackRoom.box(n, Vector3(2.2, 0.4, 0.06), Vector3(x + 3.6, DECK + 0.8, mid - 0.15), Dressing.mat("wood"))
	for k: float in [-0.9, 0.9]:
		BackRoom.box(n, Vector3(0.06, 0.45, 0.45), Vector3(x + 3.6 + k, DECK + 0.22, mid - 0.4), Dressing.mat("iron"))
	TownBuilder._model(n, "torso", Vector3(x + 3.0, DECK + 0.86, mid - 0.4), 0.66)                     # waiting since spring
	Signs.put(n, "ticket", Vector3(x - 1.75, 1.75, lift_z - 1.0), 0.8)
	BackRoom.bulb(self, Vector3(x, DECK + 2.7, mid), Color(1.0, 0.76, 0.46), 4.0, 9.0)
	BackRoom.bulb(self, Vector3(x, 3.0, lift_z + 0.4), Color(1.0, 0.76, 0.46), 2.4, 6.0)
	Usable.make(self, Vector3(x, DECK + 1.1, north + 0.5), Vector3(3.0, 1.6, 1.0), "Board the Meat Train", _board)
	# the lift shaft, and the lift
	for k in 4:
		BackRoom.box(n, Vector3(0.12, DECK + 3.2, 0.12), Vector3(x - 1.22 + (k % 2) * 2.44, (DECK + 3.2) * 0.5, lift_z - 1.12 + (k / 2) * 2.24), Dressing.mat("iron"))
	for i in 7:
		for k: float in [-1.22, 1.22]:
			BackRoom.box(n, Vector3(0.05, 0.05, 2.9), Vector3(x + k, 1.6 + i * 2.2, lift_z), Dressing.mat("iron")).rotation.x = 0.75 if i % 2 else -0.75
	BackRoom.tube(n, 0.35, 0.35, 0.14, Vector3(x, DECK + 3.1, lift_z), Dressing.mat("copper"), 24).rotation.x = PI / 2
	Dressing.gather(n)
	var car := AnimatableBody3D.new()
	car.sync_to_physics = false
	add_child(car)
	for b: Array in [[Vector3(2.3, 0.12, 2.1), Vector3(0, -0.06, 0)], [Vector3(0.08, 2.4, 2.1), Vector3(-1.12, 1.2, 0)], [Vector3(0.08, 2.4, 2.1), Vector3(1.12, 1.2, 0)]]:
		var bc := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = b[0]
		bc.shape = bs
		bc.position = b[1]
		car.add_child(bc)
	var look := Node3D.new()
	car.add_child(look)
	BackRoom.box(look, Vector3(2.3, 0.12, 2.1), Vector3(0, -0.06, 0), Dressing.mat("wood"))
	for sx: float in [-1.12, 1.12]:
		for y: float in [0.5, 1.0]:
			BackRoom.box(look, Vector3(0.05, 0.05, 2.1), Vector3(sx, y, 0), Dressing.mat("gold"))
		for k in 7:
			BackRoom.box(look, Vector3(0.02, 1.0, 0.02), Vector3(sx, 0.5, -0.95 + k * 0.31), Dressing.mat("gold"))
	BackRoom.box(look, Vector3(2.3, 0.06, 2.1), Vector3(0, 2.45, 0), Dressing.mat("gold"))
	TownBuilder._model(look, "arm", Vector3(0, 3.0, 0), 1.0)                                          # it doesn't use a cable. It uses Trevor.
	Dressing.gather(look)
	car.position = Vector3(x, 0.05 if x > 60 else 0.17, lift_z)
	var i := _lifts.size()
	_lifts.append({"car": car, "low": car.position.y, "up": 0.0, "goal": 0.0, "was": false})
	Usable.make(car, Vector3(0.92, 1.15, 0), Vector3(0.3, 0.6, 0.6), "Squeeze the hand (lift)", func() -> void: _go(i))
	for y: float in [1.1, DECK + 1.1]:
		Usable.make(self, Vector3(x + 1.55, y, lift_z + (1.05 if y < 5 else -1.55)), Vector3(0.4, 0.5, 0.4), "Call the lift", func() -> void: _call_to(i, 0.0 if y < 5 else 1.0))
		BackRoom.box(self, Vector3(0.12, 0.20, 0.06), Vector3(x + 1.55, y, lift_z + (1.05 if y < 5 else -1.55)), Dressing.mat("gold"))


func _go(i: int) -> void:
	var l := _lifts[i]
	if l["up"] != l["goal"]:
		return
	l["goal"] = 1.0 - (l["goal"] as float)
	_lift = i
	walker.frozen = true
	Sounds.play("door", 0.6, -6)
	town.call("subtitle", ["Trevor: \"Going up. Mind my wrist.\"", "Trevor takes the strain. Trevor always takes the strain."].pick_random() if l["goal"] > 0.5 else "Trevor lets you down, but only physically.")


func _call_to(i: int, where: float) -> void:
	_lifts[i]["goal"] = where
	Sounds.play("thud", 1.8, -10)


# ---------------------------------------------------------------- the train

func _make_train() -> void:
	add_child(_train)
	var flesh := BackRoom.mat(Color(0.52, 0.17, 0.17), 0.28, 0.6, 1.0)
	for i in 5:
		var car := Node3D.new()
		_train.add_child(car)
		car.position.x = (i - 2) * 9.6
		if i == 2:
			_saloon = car
			_inside_of(car, flesh)
			continue
		BackRoom.tube(car, 1.45, 1.45, 8.8, Vector3(0, 1.9, 0), flesh, 20).rotation.z = PI / 2
		for k in 7:
			BackRoom.tube(car, 1.52, 1.52, 0.16, Vector3(-3.9 + k * 1.3, 1.9, 0), Dressing.mat("bone"), 20).rotation.z = PI / 2
			if k < 6:
				for s: float in [-1.0, 1.0]:
					BackRoom.box(car, Vector3(0.85, 0.75, 0.1), Vector3(-3.25 + k * 1.3, 2.25, s * 1.40), Dressing.glow(Color(1.0, 0.72, 0.38), 1.8))
		Dressing.gather(car)
	TownBuilder._model(_train, "teeth", Vector3(-24.4, 1.7, 0), 2.7).rotation.y = -PI / 2


## The carriage you sit in: wall, window, wall, and ribs holding it all apart.
func _inside_of(car: Node3D, flesh: Material) -> void:
	var n := Node3D.new()
	car.add_child(n)
	BackRoom.box(n, Vector3(8.8, 0.12, 2.6), Vector3(0, 0.55, 0), Dressing.mat("velvet"))
	BackRoom.box(n, Vector3(8.8, 0.10, 2.3), Vector3(0, 3.32, 0), flesh)
	for s: float in [-1.0, 1.0]:
		BackRoom.box(n, Vector3(8.8, 1.05, 0.12), Vector3(0, 1.10, s * 1.36), flesh)
		BackRoom.box(n, Vector3(8.8, 0.55, 0.12), Vector3(0, 3.02, s * 1.28), flesh).rotation.x = -s * 0.25
		for k in 7:
			BackRoom.box(n, Vector3(0.14, 2.75, 0.18), Vector3(-3.9 + k * 1.3, 1.9, s * 1.36), Dressing.mat("bone"))
		for k in 5:                                                          # seats. They're warm.
			BackRoom.box(n, Vector3(0.95, 0.16, 0.60), Vector3(-2.6 + k * 1.3, 1.02, s * 0.98), Dressing.mat("red"))
			BackRoom.box(n, Vector3(0.95, 0.42, 0.42), Vector3(-2.6 + k * 1.3, 0.80, s * 1.02), Dressing.mat("velvet"))
	BackRoom.box(n, Vector3(0.10, 2.7, 2.6), Vector3(-4.38, 1.9, 0), flesh)
	BackRoom.box(n, Vector3(0.10, 2.7, 2.6), Vector3(4.38, 1.9, 0), flesh)
	for k in 6:                                                              # straps. Hold hands.
		TownBuilder._model(n, ["hand_painted", "hand_old", "hand", "hand_big", "hand_dark", "hand_four"][k], Vector3(-3.25 + k * 1.3, 2.62, 0.1), 0.26).rotation.x = PI
		BackRoom.box(n, Vector3(0.03, 0.55, 0.01), Vector3(-3.25 + k * 1.3, 3.0, 0.1), Dressing.mat("dark"))
	TownBuilder._model(n, "torso", Vector3(-2.6, 1.42, -0.95), 0.66)
	TownBuilder._model(n, "foot_huge", Vector3(1.3, 0.80, -0.35), 0.55)
	Signs.put(n, "mind_step", Vector3(-4.30, 2.3, 0), 0.8, PI / 2)
	for k: float in [-2.2, 2.2]:
		BackRoom.bulb(car, Vector3(k, 2.9, 0), Color(1.0, 0.55, 0.40), 1.6, 3.6)
	Dressing.gather(n)


func _board() -> void:
	var t := timetable(World.clock)
	if riding:
		return
	if t.y < 0.0 or absf(_train.position.x - walker.global_position.x) > 8.0:
		var wait := ceili(_until_back(walker.global_position.x > 20.0))
		town.call("subtitle", "The board says: DIGESTING. NEXT TRAIN IN %d SECONDS." % wait)
		return
	riding = true
	_said = 0
	walker.frozen = true
	Sounds.play("door", 0.8, -4)
	town.call("subtitle", "The seat is warm. It pats you. Departing in %d seconds." % ceili(t.y))


static func _until_back(central: bool) -> float:
	for s in 200:
		var t := timetable(World.clock + s)
		if t.y > 0.0 and (t.x < 0.5) == central:
			return s
	return 0.0


func _get_off(central: bool) -> void:
	riding = false
	walker.global_position = Vector3(CENTRAL if central else HALT, DECK + 0.05, TRACK + 2.9)
	walker.velocity = Vector3.ZERO
	walker.frozen = false
	Sounds.play("door", 0.7, -4)
	town.call("subtitle", "MARROW CENTRAL. Please check you have all your limbs, and only your limbs." if central else "ELBOW LANE HALT. The train thanks you and swallows.")


func _physics_process(delta: float) -> void:
	for i in _lifts.size():
		var l := _lifts[i]
		if l["up"] == l["goal"]:
			continue
		l["up"] = move_toward(l["up"], l["goal"], delta / LIFT_TIME)
		var y := lerpf(l["low"], DECK, smoothstep(0.0, 1.0, l["up"]))
		var car: AnimatableBody3D = l["car"]
		car.position.y = y
		if _lift == i:
			walker.global_position = Vector3(clampf(walker.global_position.x, car.position.x - 0.7, car.position.x + 0.7), y + 0.02, clampf(walker.global_position.z, car.position.z - 0.6, car.position.z + 0.6))
			walker.velocity = Vector3.ZERO
			if l["up"] == l["goal"]:
				_lift = -1
				walker.frozen = false
				Sounds.play("thud", 1.4, -8)


func _process(delta: float) -> void:
	var t := timetable(World.clock)
	_train.position = Vector3(lerpf(CENTRAL, HALT, t.x), DECK, TRACK)
	_throb += delta * (2.0 if t.y > 0.0 else 7.0)
	_train.scale = Vector3(1, 1.0 + 0.008 * sin(_throb), 1.0 + 0.008 * sin(_throb))
	if not riding:
		return
	walker.global_position = _saloon.global_position + Vector3(0.0, 0.62, -0.55)
	walker.velocity = Vector3.ZERO
	if t.y < 0.0:
		if _said == 0:
			_said = 1
			walker.face_towards(walker.global_position + Vector3(0, 1.0, 8))
			town.call("subtitle", "The Meat Train leaves on time. It always does. It gets hungry otherwise.")
		elif _said == 1 and absf(t.x - 0.5) < 0.06:
			_said = 2
			town.call("subtitle", ["A torso opposite you unfolds a newspaper. It has no idea what it says.", "The tannoy burps and apologises to platform two.", "\"Tickets,\" says the wall. You show it a hair. It's satisfied."].pick_random())
	elif _said > 0:
		_get_off(t.x < 0.5)
