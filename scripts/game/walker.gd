class_name Walker
extends CharacterBody3D
## You, on foot. How you move, see and hear depends on what you still have.

const EYE := {"walk": 1.60, "hop": 1.56, "crawl": 0.42, "roll": 0.20}

signal looking_at(prompt: String)

var camera := Camera3D.new()
var rig: CharacterRig
var worn: Dictionary = {}
var frozen := false
var wheels := false
var carried_by: Node3D                                               # on a friend's shoulders, or under their arm
var riding := false                                                  # in the car, which moves for you
var _pitch := 0.0
var _eye := 1.6
var _phase := 0.0
var _ray := RayCast3D.new()
var _target: Usable
var _sent := 0.0
var _step_side := false
var _push := Vector3.ZERO
var _stun := 0.0
var _kick := 0.0
var _flying := 0.0
var hauling := Vector3.INF                                           # where your insides have caught hold
var _haul_left := 0.0
var slippery := false


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var pill := CapsuleShape3D.new()
	pill.radius = 0.28
	pill.height = 1.5
	shape.shape = pill
	shape.position.y = 0.78
	add_child(shape)
	floor_snap_length = 0.3
	camera.fov = 72
	camera.near = 0.04
	camera.cull_mask = 0xFFFFD
	camera.position.y = _eye
	add_child(camera)
	_ray.target_position = Vector3(0, 0, -2.4)
	_ray.collision_mask = 3
	_ray.collide_with_areas = true
	camera.add_child(_ray)
	_ray.add_exception(self)
	World.changed.connect(dress)
	new_face()


func new_face() -> void:
	if rig != null:
		rig.queue_free()
	worn.clear()
	rig = CharacterRig.create(World.look(Link.me))
	add_child(rig)
	rig.rotation.y = PI
	rig.position = Vector3(0, 0, 0.20)
	dress()


func dress() -> void:
	PartModel.dress(rig, World.body(Link.me), worn)
	if rig.face != null:                                                    # your own face is only for mirrors
		for m: VisualInstance3D in rig.face.find_children("*", "VisualInstance3D", true, false):
			m.layers = 2


func _unhandled_input(event: InputEvent) -> void:
	if frozen:
		return
	var move := event as InputEventMouseMotion
	if move != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= move.relative.x * 0.0024 * Options.mouse() * (0.55 if body_has("huge_foot") else 1.0)
		_pitch = clampf(_pitch - move.relative.y * 0.0024 * Options.mouse(), -1.35, 1.35)
	elif event.is_action_pressed("use") and _target != null:
		_target.used.emit()
	elif event.is_action_pressed("jump"):
		jump()


static func body_has(kind: String) -> bool:
	return World.body(Link.me).has_kind(kind)


## Off your friend: set down gently, or thrown the way they were facing.
func fly(turn: float, thrown: bool) -> void:
	carried_by = null
	floor_snap_length = 0.0
	if thrown:
		_flying = 2.5
		velocity = Basis(Vector3.UP, turn) * Vector3(0, 4.6, -9.5)
		global_position += Vector3(0, 0.35, 0)


func haul(to: Vector3) -> void:
	hauling = to
	_haul_left = 1.6


func push(by: Vector3) -> void:
	_push = by


func stun(seconds: float) -> void:
	_stun = seconds


func kick() -> void:
	_kick = 1.0


## Most people manage a small one. Divorced kneecaps manage an enormous one, when they agree on a direction.
func jump(roll := randf()) -> void:
	if not is_on_floor() or not World.body(Link.me).movement() in ["walk", "hop"]:
		return
	velocity.y = 3.3
	if body_has("divorced_kneecaps"):
		if roll < 0.35:
			velocity.y = 7.2
		else:
			velocity.y = 2.6
			_push = global_basis.x * (6.5 if roll < 0.68 else -6.5)
	floor_snap_length = 0.0


func _physics_process(delta: float) -> void:
	if riding:
		return
	if carried_by != null and is_instance_valid(carried_by):
		var small := World.body(Link.me).movement() == "roll"
		global_position = carried_by.global_position + carried_by.global_basis * (Vector3(0.34, 0.95, 0.25) if small else Vector3(0, 1.05, -0.12))
		velocity = Vector3.ZERO
		if not frozen:
			var turn := Input.get_vector("look_left", "look_right", "look_up", "look_down")
			rotation.y -= turn.x * delta * 2.6
			_pitch = clampf(_pitch - turn.y * delta * 2.0, -1.35, 1.35)
		_bob(World.body(Link.me).movement(), 0.0, delta)
		rig.speed = 0.0
		_look_for_things()
		_tell_others(delta, 0.0)
		return
	var body := World.body(Link.me)
	var way := body.movement()
	var wish := Vector2.ZERO
	_stun = maxf(0.0, _stun - delta)
	_kick = maxf(0.0, _kick - delta * 3.0)
	if not frozen and _stun <= 0.0:
		wish = Input.get_vector("left", "right", "forward", "back")
		var turn := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		rotation.y -= turn.x * delta * 2.6
		_pitch = clampf(_pitch - turn.y * delta * 2.0, -1.35, 1.35)
	var top := 3.0 * body.pace() * (1.55 if Input.is_action_pressed("run") and way in ["walk", "hop"] else 1.0)
	var goal := basis * Vector3(wish.x, 0, wish.y) * top
	if wheels:                                                               # quick, and bad at corners
		goal = basis * Vector3(wish.x * 0.25, 0, wish.y) * 5.8
	var hold := 14.0 if not wheels else 5.0
	if slippery:                                                             # you wouldn't want to know what in
		hold = 2.2
	if _flying > 0.0:
		_flying = maxf(0.0, _flying - delta) if not is_on_floor() else 0.0
		hold = 0.5
	velocity.x = move_toward(velocity.x, goal.x, delta * hold)
	velocity.z = move_toward(velocity.z, goal.z, delta * hold)
	if body_has("dancer_leg") and wish.length() > 0.1:                      # it refuses to simply walk
		var beat := sin(_phase * 0.5)
		velocity += basis.x * beat * delta * 16.0
	if _push.length() > 0.1:
		velocity.x += _push.x
		velocity.z += _push.z
		_push = Vector3.ZERO
	velocity.y = -1.0 if is_on_floor() and velocity.y <= 0.0 else velocity.y - 12.0 * delta
	if hauling.is_finite():
		_haul_left -= delta
		var d := hauling - (global_position + Vector3(0, 0.9, 0))
		velocity = d.normalized() * 9.5
		floor_snap_length = 0.0
		if d.length() < 1.1 or _haul_left <= 0.0 or (get_slide_collision_count() > 0 and _haul_left < 1.2 and get_real_velocity().length() < 1.0):
			hauling = Vector3.INF
			velocity = Vector3(d.x, 0, d.z).normalized() * 3.0 + Vector3(0, 4.2, 0)
			_flying = 1.0
	move_and_slide()
	if global_position.y < -6.0:                                             # over the edge of the world: it isn't finished there
		global_position = Vector3(0, 0.3, 3.5)
		velocity = Vector3.ZERO
	if is_on_floor():
		floor_snap_length = 0.3
	_ray.target_position.z = -4.8 if body_has("grandma_arm") else -2.4
	var speed := Vector2(velocity.x, velocity.z).length()
	_bob(way, speed, delta)
	rig.speed = speed
	_look_for_things()
	_tell_others(delta, speed)


func _tell_others(delta: float, speed: float) -> void:
	_sent += delta
	if _sent > 0.06:
		_sent = 0.0
		Link.stream([global_position, rotation.y, speed, 0 if frozen else 1])


func _bob(way: String, speed: float, delta: float) -> void:
	_eye = lerpf(_eye, EYE[way], 1.0 - exp(-5.0 * delta))
	var was := _phase
	_phase += speed * delta * (3.0 if way == "walk" else 4.6)
	var up := 0.0
	var tilt := 0.0
	match way:
		"walk":
			up = absf(sin(_phase)) * 0.035
			tilt = sin(_phase) * 0.004
		"hop":
			up = absf(sin(_phase)) * 0.17
			tilt = sin(_phase) * 0.012
		"crawl":
			up = sin(_phase) * 0.05
			tilt = sin(_phase) * 0.06
		"roll":                                                           # a head. It rolls.
			tilt = fmod(_phase * 0.7, TAU)
	var calm := clampf(speed, 0.0, 1.0) * float(Options.get_value("calm") == 0)
	camera.position = Vector3(0, _eye + up * calm, -0.06)
	var bent := body_has("crooked_spine") and way == "walk"                 # you stand like a question
	if bent:
		camera.position.y -= 0.16
	camera.rotation = Vector3(_pitch - _kick * _kick * 0.18, 0, (0.075 if bent else 0.0) + tilt * (calm if way != "roll" else 1.0))
	if way != "roll" and int(was / PI) != int(_phase / PI) and speed > 0.4:
		_step_side = not _step_side
		if body_has("burglar_foot"):                                           # not a sound
			return
		Sounds.play("step_%d" % randi_range(1, 3), randf_range(0.85, 1.1) * (1.1 if _step_side else 1.0), -14)


func _look_for_things() -> void:
	var now: Usable = null
	if not frozen and _ray.is_colliding():
		now = _ray.get_collider() as Usable
	if now != _target or (now != null and is_instance_valid(now)):
		_target = now
		looking_at.emit(now.prompt if now != null else "")


## Straight to the thing in front of you, for tests and for screenshots.
func face_towards(point: Vector3) -> void:
	var d := point - (global_position + Vector3(0, _eye, 0))
	rotation.y = atan2(-d.x, -d.z)
	_pitch = atan2(d.y, Vector2(d.x, d.z).length())
