class_name Weather
extends Node3D
## Rain, fog, a dry spell, and hail made of teeth; and a grey day that follows the night whether anyone wants it or not.
## The host picks the weather (flag "weather"); the time of day is the shared clock, so everybody sees the same sky.

enum { RAIN, FOG, DRY, TEETH }

const DAY := 720.0                                                   # seconds from one midnight to the next
const WORDS: Array[String] = ["It starts to rain. Nobody is surprised.", "Fog comes in from the harbour. It smells of somebody.", "The rain stops. People look up, suspicious.", "It's hailing teeth. Mostly molars. Somewhere, a dentist weeps."]
const HAIL_SPOTS: Array[Vector3] = [Vector3(-14, 0.17, 4.6), Vector3(3.2, 0.17, -4.6), Vector3(20, 0.17, 4.6), Vector3(74, 0.03, -14), Vector3(86, 0.03, -33), Vector3(66, 0.03, 1.0)]

var town: Node3D
var walker: Walker
var rain: CPUParticles3D
var rain_sound: AudioStreamPlayer
var environment: Environment
var moon: DirectionalLight3D
var sky: ShaderMaterial
var _teeth := CPUParticles3D.new()
var _heaps: Array[Node3D] = []
var _now := 0
var _wet := 1.0
var _mist := 0.0
var _tick := 0.0
var _change := 200.0


static func daylight(clock: float) -> float:
	var t := fposmod(clock, DAY) / DAY
	return smoothstep(0.42, 0.52, t) * (1.0 - smoothstep(0.84, 0.94, t))


func _ready() -> void:
	var tooth := BoxMesh.new()
	tooth.size = Vector3(0.022, 0.034, 0.020)
	tooth.material = Dressing.mat("bone")
	_teeth.mesh = tooth
	_teeth.amount = 260
	_teeth.lifetime = 0.85
	_teeth.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_teeth.emission_box_extents = Vector3(9, 0.5, 9)
	_teeth.direction = Vector3.DOWN
	_teeth.spread = 3.0
	_teeth.gravity = Vector3(0, -4, 0)
	_teeth.initial_velocity_min = 8.0
	_teeth.initial_velocity_max = 9.5
	_teeth.angle_max = 360.0
	_teeth.angular_velocity_max = 700.0
	_teeth.emitting = false
	add_child(_teeth)
	for i in HAIL_SPOTS.size():
		var h := Node3D.new()
		add_child(h)
		h.position = HAIL_SPOTS[i]
		for k in 34:
			var a := k * 2.4
			var r := sqrt(k / 34.0) * 0.55
			BackRoom.box(h, Vector3(0.022, 0.034, 0.020), Vector3(cos(a) * r, 0.012 + 0.05 * (1.0 - r / 0.55), sin(a) * r), Dressing.mat("bone")).rotation = Vector3(k, k * 2.0, k * 0.7)
		Dressing.gather(h)
		Usable.make(h, Vector3(0, 0.35, 0), Vector3(1.0, 0.8, 1.0), "Scoop up some teeth", func() -> void: Link.to_host("power", {"do": "scoop", "i": i}))
		h.visible = false
		_heaps.append(h)


func falling() -> int:
	return World.flag("weather")


## Host only, every so often.
func pick(roll := randf()) -> void:
	World.flags["weather"] = RAIN if roll < 0.45 else (FOG if roll < 0.68 else (DRY if roll < 0.88 else TEETH))
	World.flags["hail_n"] = World.flag("hail_n") + int(World.flags["weather"] == TEETH)


func _process(delta: float) -> void:
	if Link.is_host():
		_change -= delta
		if _change <= 0.0:
			_change = randf_range(150, 260)
			pick()
			town.get("story").call("share")
	var w := falling()
	if w != _now:
		_now = w
		if town.get("_inside") == "":
			town.call("subtitle", WORDS[w])
		for i in _heaps.size():
			_heaps[i].visible = w == TEETH
			for u: Area3D in _heaps[i].find_children("*", "Area3D", false, false):
				u.collision_layer = 2 if w == TEETH else 0
	_wet = lerpf(_wet, 1.0 if w == RAIN else 0.0, 1.0 - exp(-0.8 * delta))
	_mist = lerpf(_mist, 1.0 if w == FOG else 0.0, 1.0 - exp(-0.35 * delta))
	var inside: bool = town.get("_inside") != "" or (town.get("railway") as Railway).riding
	var under: bool = (town.get("railway") as Railway).riding
	rain.visible = not under and _wet > 0.04
	rain.color.a = _wet
	_teeth.emitting = not under and w == TEETH
	_teeth.visible = not under
	_teeth.position = rain.position - Vector3(0, 1.0, 0)
	rain_sound.volume_db = lerpf(rain_sound.volume_db, linear_to_db(maxf(_wet, 0.001)) + (-9.0 if not inside else -26.0), 1.0 - exp(-4.0 * delta))
	if w == TEETH and not inside and randf() < delta * 9.0:
		Sounds.play("card", randf_range(1.8, 2.8), randf_range(-26, -16))
	_tick -= delta
	if _tick <= 0.0:                                                         # the sky does not need sixty opinions a second
		_tick = 0.1
		_paint(daylight(World.clock))


func _paint(day: float) -> void:
	var fever := NightHost.hot()
	if fever:
		day = 0.0
	moon.light_color = Color(0.45, 0.55, 0.85).lerp(Color(0.80, 0.82, 0.84), day)
	moon.light_energy = lerpf(0.16, 0.85, day) * (1.0 - 0.5 * _mist)
	sky.set_shader_parameter("low", Color(0.115, 0.085, 0.085).lerp(Color(0.44, 0.45, 0.47), day))
	sky.set_shader_parameter("high", Color(0.022, 0.026, 0.042).lerp(Color(0.25, 0.28, 0.32), day))
	environment.fog_density = 0.022 + 0.055 * _mist - 0.006 * day * (1.0 - _mist)
	environment.volumetric_fog_density = 0.022 + 0.045 * _mist
	environment.ambient_light_energy = lerpf(0.95, 1.25, day)
	if not fever:
		environment.fog_light_color = environment.fog_light_color.lerp(Color(0.16, 0.14, 0.15).lerp(Color(0.40, 0.41, 0.43), day), 0.5)
		environment.ambient_light_color = environment.ambient_light_color.lerp(Color(0.36, 0.40, 0.55).lerp(Color(0.66, 0.68, 0.72), day), 0.5)
