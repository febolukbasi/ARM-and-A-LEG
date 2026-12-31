class_name Car
extends CharacterBody3D
## Your car. Heavy, soft on its springs, and only as good as the limbs that drive it. The driver's computer moves it.
## Arms steer. Legs do the pedals. Without legs the accelerator is a brick: it is on or it is off. A passenger with legs can do it for you.

const TOP := 15.0
## Two in front, two behind, two on the roof. The roof is worse, and everybody wants it.
const SEATS := {"driver": Vector3(0.36, 0.0, -0.12), "passenger": Vector3(-0.36, 0.0, -0.12), "back_l": Vector3(0.36, 0.05, -0.92), "back_r": Vector3(-0.36, 0.05, -0.92), "roof_l": Vector3(0.36, 1.0, -0.55), "roof_r": Vector3(-0.36, 1.0, -0.55)}

signal crashed(force: float)
signal bumped(what: String)

var camera := Camera3D.new()
var speed := 0.0
var steer := 0.0
var mine := false                                                    # am I driving?
var riding := false
var helper := 0.0                                                     # what the passenger's feet are doing
var brick := false
var to_at := Vector3.ZERO
var to_turn := 0.0
var _body := Node3D.new()
var _wheels: Array[Node3D] = []
var _steering := Node3D.new()
var _tilt := Vector2.ZERO
var _tilt_v := Vector2.ZERO
var _look := Vector2.ZERO
var _spin := 0.0
var _last := 0.0
var _hit_wait := 0.0
var _time := 0.0
var _engine := AudioStreamPlayer3D.new()
var _lights: Array[SpotLight3D] = []


func _ready() -> void:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(1.68, 1.35, 4.15)
	c.shape = s
	c.position.y = 0.70
	add_child(c)
	floor_snap_length = 0.35
	floor_max_angle = 0.9
	add_child(_body)
	_body.add_child((load("res://assets/vehicles/car.glb") as PackedScene).instantiate())
	for x: float in [0.74, -0.74]:
		for z: float in [1.32, -1.32]:
			var hub := Node3D.new()
			add_child(hub)
			hub.position = Vector3(x, 0.335, z)
			var w := (load("res://assets/vehicles/car_wheel.glb") as PackedScene).instantiate() as Node3D
			if x < 0:
				w.rotation.y = PI
			hub.add_child(w)
			_wheels.append(hub)
	var black := BackRoom.mat(Color(0.03, 0.028, 0.025), 0.35)
	_steering.position = Vector3(0.36, 0.95, 0.38)
	_steering.rotation.x = -0.45
	_body.add_child(_steering)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.165
	t.outer_radius = 0.187
	t.material = black
	ring.mesh = t
	ring.rotation.x = PI / 2
	_steering.add_child(ring)
	for i in 3:
		BackRoom.box(_steering, Vector3(0.018, 0.17, 0.012), Vector3(sin(i * TAU / 3) * 0.085, cos(i * TAU / 3) * 0.085, 0), black).rotation.z = -i * TAU / 3
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.55, 0.62, 0.62, 0.10)
	glass.roughness = 0.05
	BackRoom.box(_body, Vector3(1.12, 0.40, 0.006), Vector3(0, 1.19, 0.80), glass).rotation.x = -0.32
	for x: float in [0.62, -0.62]:
		var l := SpotLight3D.new()
		l.position = Vector3(x, 0.74, 2.1)
		l.rotation = Vector3(-0.07, PI, 0)
		l.light_color = Color(1.0, 0.86, 0.62)
		l.spot_range = 22
		l.spot_angle = 30
		l.light_energy = 0.0
		_body.add_child(l)
		_lights.append(l)
	var dash := OmniLight3D.new()
	dash.position = Vector3(0.1, 1.12, 0.42)
	dash.light_color = Color(1.0, 0.72, 0.42)
	dash.light_energy = 0.55
	dash.omni_range = 1.5
	_body.add_child(dash)
	camera.position = SEATS["driver"] + Vector3(0, 1.24, 0)
	camera.fov = 80
	camera.near = 0.05
	_body.add_child(camera)
	_engine.stream = _loop()
	_engine.unit_size = 4.0
	_engine.volume_db = -80
	add_child(_engine)
	_engine.play()
	to_at = position
	to_turn = rotation.y


func _loop() -> AudioStreamWAV:
	var s := (load("res://assets/audio/engine.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


func sit(seat: String) -> void:
	riding = seat != ""
	mine = seat == "driver"
	_look = Vector2.ZERO
	if riding:
		camera.position = (SEATS[seat] as Vector3) + Vector3(0, 1.24, 0)
		camera.current = true
		Sounds.play("door", 0.7, -6)
	else:
		brick = false


func _unhandled_input(event: InputEvent) -> void:
	var move := event as InputEventMouseMotion
	if riding and move != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look.x = clampf(_look.x - move.relative.x * 0.0024, -2.4, 2.4)
		_look.y = clampf(_look.y - move.relative.y * 0.0024, -0.7, 0.6)


## Arms: how fast and how far you can turn the wheel. One arm pulls to its own side.
static func grip(body: Body) -> Dictionary:
	var l := body.quality(&"arm_l")
	var r := body.quality(&"arm_r")
	var some := l + r
	if some <= 0.05:
		return {"rate": 0.9, "pull": 0.0}                               # teeth
	return {"rate": 1.2 + some * 1.4, "pull": (l - r) * 0.10 if minf(l, r) < 0.05 else 0.0}


func _physics_process(delta: float) -> void:
	_time += delta
	_hit_wait = maxf(0.0, _hit_wait - delta)
	if mine:
		_drive(delta)
		to_at = global_position
		to_turn = rotation.y
	else:
		global_position = global_position.lerp(to_at, 1.0 - exp(-12.0 * delta))
		rotation.y = lerp_angle(rotation.y, to_turn, 1.0 - exp(-12.0 * delta))
	_wobble(delta)


func _drive(delta: float) -> void:
	var body := World.body(Link.me)
	var wish := Input.get_vector("left", "right", "forward", "back")
	var gas := -wish.y
	var legs := body.movement() == "walk"
	if not legs:                                                        # no feet for the pedals
		if absf(helper) > 0.05:
			gas = helper
		else:
			if Input.is_action_just_pressed("forward"):
				brick = true
			elif Input.is_action_just_pressed("back"):
				brick = false
			gas = 0.62 if brick else (-0.45 if Input.is_action_pressed("back") and speed < 1.0 else (0.0 if absf(speed) < 0.6 else -0.25 * signf(speed)))      # back: kick off against the kerb
	if Input.is_action_pressed("run"):
		gas = -signf(speed) * 1.6 if absf(speed) > 0.4 else 0.0
	var hold := grip(body)
	steer = move_toward(steer, clampf(-wish.x + float(hold["pull"]), -1, 1), delta * float(hold["rate"]))
	var push := 5.2 if gas * speed >= 0.0 else 11.0
	speed += gas * push * delta
	speed -= speed * 0.22 * delta + signf(speed) * minf(absf(speed), 0.5 * delta)
	speed = clampf(speed, -5.0, TOP)
	rotation.y += steer * clampf(speed / 6.0, -1.0, 1.0) * delta * lerpf(1.55, 0.85, clampf(speed / TOP, 0, 1))
	var ahead := global_basis.z
	velocity.x = ahead.x * speed
	velocity.z = ahead.z * speed
	velocity.y = -1.0 if is_on_floor() else velocity.y - 12.0 * delta
	var before := speed
	move_and_slide()
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var into := -hit.get_normal().dot(ahead) * before
		if absf(hit.get_normal().y) < 0.4 and into * 1.0 > 1.5:
			speed = -before * 0.28
			_tilt_v.x += before * 0.22
			if _hit_wait <= 0.0:
				_hit_wait = 0.8
				Sounds.play("crash", randf_range(0.85, 1.1), lerpf(-14, 0, clampf(into / TOP, 0, 1)))
				crashed.emit(clampf(into / TOP, 0.05, 1.0))
			break


## Springs that have seen better days.
func _wobble(delta: float) -> void:
	var now := speed
	var kick := Vector2((_last - now) / maxf(delta, 0.001) * 0.012, steer * now * -0.012)
	_last = now
	_tilt_v += (kick * 16.0 - _tilt * 46.0 - _tilt_v * 3.4) * delta
	_tilt = (_tilt + _tilt_v * delta).clamp(Vector2(-0.16, -0.16), Vector2(0.16, 0.16))
	var idle := 0.0025 * sin(_time * 47.0) if _lights[0].light_energy > 0.0 else 0.0
	_body.rotation = Vector3(_tilt.x, 0, _tilt.y + idle)
	_body.position.y = idle + 0.012 * sin(_time * 9.0) * clampf(absf(now) / 6.0, 0, 1)
	_spin += now * delta / 0.335
	for i in 4:
		_wheels[i].rotation = Vector3(0, steer * 0.5 if i % 2 == 0 else 0.0, 0)
		var w := _wheels[i].get_child(0) as Node3D
		w.rotation.x = _spin if i < 2 else -_spin
	_steering.rotation.z = -steer * 2.2
	if riding:
		camera.rotation = Vector3(_look.y, PI + _look.x, -_tilt.y * 0.5)


func running(on: bool) -> void:
	for l in _lights:
		l.light_energy = 6.0 if on else 0.0
	_engine.volume_db = lerpf(-20.0, -9.0, clampf(absf(speed) / TOP, 0, 1)) if on else -80.0
	_engine.pitch_scale = 0.75 + absf(speed) / TOP * 1.1
