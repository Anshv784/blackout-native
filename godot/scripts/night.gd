## A practice night: you against bots, run on the phone by the program's own rules (LocalNight,
## Rust). Rendering only ever uses your View, so the fog of war is the chain's. 20 ticks a second,
## drawn smoothly between ticks.
extends Node3D

const TICK := 0.05
const OPERATORS := ["heraklios", "arissa", "ganfaul", "maria", "medea", "vampire"]
const SEAT_COLORS := [Color("#ffd166"), Color("#ff5d73"), Color("#4dff9a"), Color("#38e1ff"), Color("#c77dff"), Color("#ff9f43"), Color("#f8f8f8"), Color("#7aa2ff")]

var night := LocalNight.new()
var acc := 0.0
var prev: Dictionary = {}
var cur: Dictionary = {}
var over := false

## camera yaw (radians, map plane) and pitch: the right thumb (or mouse) turns them
var cam_yaw := 0.0
var cam_pitch := 0.45
var input_dx := 0.0
var input_dy := 0.0
var buttons := 0

@onready var yard: Node3D = $Yard
@onready var cam: Camera3D = $Camera3D
@onready var me: Node3D = $Me
@onready var hud = $Hud
@onready var touch = $Hud/Touch

var others := {}      # seat -> Node3D
var loot_nodes := {}  # id -> Node3D
var tracers: MultiMeshInstance3D
var zone_ring: MeshInstance3D

func _ready() -> void:
	if "--shot" in OS.get_cmdline_user_args():
		_shots()
	if "--lit" in OS.get_cmdline_user_args():
		$WorldEnvironment.environment.ambient_light_energy = 4.0
		$WorldEnvironment.environment.fog_enabled = false
	var map_id: int = int(get_meta("map", 0))
	yard.map_id = map_id
	yard.build()
	night.start(randi(), 6, 0, map_id)
	night.step()
	cur = night.view()
	prev = cur
	me.add_child(_soldier(0))
	var p: Vector2 = cur["me"]["pos"]
	cam_yaw = atan2(24.0 - p.y, 24.0 - p.x)
	_make_tracers()
	_make_zone()

func _soldier(seat: int) -> Node3D:
	var root := Node3D.new()
	var path := "res://assets/models/chars/%s.glb" % OPERATORS[seat % OPERATORS.size()]
	var m: Node3D = load(path).instantiate()
	m.rotation.y = PI # the models face +Z; the root looks down -Z
	root.add_child(m)
	return root

func _make_tracers() -> void:
	tracers = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3(0.6, 0.04, 0.04)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#ffe2a0")
	box.material = mat
	mm.mesh = box
	mm.instance_count = 16
	mm.visible_instance_count = 0
	tracers.multimesh = mm
	add_child(tracers)

func _make_zone() -> void:
	zone_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.98
	t.outer_radius = 1.0
	t.rings = 96
	zone_ring.mesh = t
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.85, 0.25, 0.3, 0.9)
	zone_ring.material_override = mat
	add_child(zone_ring)

func _physics_process(dt: float) -> void:
	_read_input()
	acc += dt
	while acc >= TICK and not over:
		acc -= TICK
		night.set_input(roundi(input_dx * 127), roundi(input_dy * 127), _aim(), buttons)
		over = night.step()
		prev = cur
		cur = night.view()
		touch.after_tick()
		if over:
			hud.show_results(night.results())

func _aim() -> int:
	var a := fposmod(cam_yaw, TAU) / TAU * 65536.0
	return int(a) & 0xffff

func _read_input() -> void:
	var stick: Vector2 = touch.stick
	var kb := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_key_pressed(KEY_W): kb.y -= 1
	if Input.is_key_pressed(KEY_S): kb.y += 1
	if Input.is_key_pressed(KEY_A): kb.x -= 1
	if Input.is_key_pressed(KEY_D): kb.x += 1
	var s := stick if stick.length() > 0.05 else kb.limit_length(1.0)
	# camera-relative like the web: up on the stick walks where you look
	var fx := cos(cam_yaw)
	var fy := sin(cam_yaw)
	input_dx = fx * -s.y - fy * s.x
	input_dy = fy * -s.y + fx * s.x
	buttons = touch.buttons()
	if has_meta("autoplay"):
		var tk := float(cur.get("tick", 0))
		s = Vector2(sin(tk * 0.05), -0.8)
		cam_yaw += 0.01
		input_dx = cos(cam_yaw) * -s.y - sin(cam_yaw) * s.x
		input_dy = sin(cam_yaw) * -s.y + cos(cam_yaw) * s.x
		buttons |= 1 if int(tk) % 40 < 10 else 0
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: buttons |= 1
	if Input.is_key_pressed(KEY_R): buttons |= 2
	if Input.is_key_pressed(KEY_SHIFT) or touch.sprinting(): buttons |= 4
	if Input.is_key_pressed(KEY_SPACE): buttons |= 64
	if Input.is_key_pressed(KEY_X): buttons |= 16

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(e.relative)
	if e is InputEventMouseButton and e.pressed and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e is InputEventKey and e.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func look(rel: Vector2) -> void:
	var k := 0.0042 * float(Settings.sens) / 36.0
	cam_yaw += rel.x * k
	cam_pitch = clampf(cam_pitch + rel.y * k * 0.7, 0.05, 1.1)

func _process(_dt: float) -> void:
	if cur.is_empty():
		return
	var t := clampf(acc / TICK, 0.0, 1.0)
	# me
	var a: Vector2 = prev["me"]["pos"]
	var b: Vector2 = cur["me"]["pos"]
	var p := a.lerp(b, t)
	me.position = Vector3(p.x, 0, p.y)
	# a node looks down -Z: map angle a faces (cos a, sin a) when rotation.y = -a - PI/2
	me.rotation.y = -cam_yaw - PI / 2.0
	me.visible = cur["me"]["alive"]
	# chase camera
	var back := Vector3(cos(cam_yaw), 0, sin(cam_yaw))
	var dist := 4.4
	cam.position = me.position - back * dist * cos(cam_pitch) + Vector3(0, 1.6 + dist * sin(cam_pitch), 0)
	cam.look_at(me.position + Vector3(0, 1.3, 0) + back * 2.0)
	_draw_others(t)
	_draw_bullets()
	_draw_loot()
	var z: Vector3 = cur["zone"]
	zone_ring.position = Vector3(z.x, 0.05, z.y)
	zone_ring.scale = Vector3(z.z, 1, z.z)
	hud.update(cur)

func _draw_others(t: float) -> void:
	var seen := {}
	var before := {}
	for e in prev.get("players", []):
		before[e["seat"]] = e["pos"]
	for e in cur["players"]:
		var s: int = e["seat"]
		seen[s] = true
		if not others.has(s):
			others[s] = _soldier(s)
			add_child(others[s])
		var n: Node3D = others[s]
		var q: Vector2 = e["pos"]
		if before.has(s):
			q = (before[s] as Vector2).lerp(q, t)
		n.position = Vector3(q.x, 0, q.y)
		n.rotation.y = -(float(e["aim"]) / 65536.0 * TAU) - PI / 2.0
		n.visible = true
	for s in others:
		if not seen.has(s):
			others[s].visible = false

func _draw_bullets() -> void:
	var bs: Array = cur["bullets"]
	var mm := tracers.multimesh
	var n := 0
	for v in bs:
		if n >= mm.instance_count: break
		var vel := Vector2(v.z, v.w)
		if vel.length() > 1000.0 or vel.length() < 0.01: continue # gadgets in flight are tagged, skip
		var ang := atan2(vel.y, vel.x)
		mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, -ang), Vector3(v.x, 1.2, v.y)))
		n += 1
	mm.visible_instance_count = n

func _draw_loot() -> void:
	var seen := {}
	for l in cur["loot"]:
		var id: int = l["id"]
		seen[id] = true
		if not loot_nodes.has(id):
			var box := MeshInstance3D.new()
			var m := BoxMesh.new()
			m.size = Vector3(0.5, 0.35, 0.35)
			box.mesh = m
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("#3d4630")
			mat.emission_enabled = true
			mat.emission = Color("#ffd166")
			mat.emission_energy_multiplier = 0.25
			box.material_override = mat
			add_child(box)
			loot_nodes[id] = box
		var p: Vector2 = l["pos"]
		loot_nodes[id].position = Vector3(p.x, 0.18, p.y)
		loot_nodes[id].visible = true
	for id in loot_nodes:
		if not seen.has(id):
			loot_nodes[id].visible = false

## --autoplay (testing on the Mac): walk in circles and shoot; --shot saves a screenshot
func _enter_tree() -> void:
	if "--autoplay" in OS.get_cmdline_user_args():
		set_meta("autoplay", true)

func _shots() -> void:
	for i in [4, 10]:
		await get_tree().create_timer(i if i == 4 else 6).timeout
		get_viewport().get_texture().get_image().save_png("user://night_%d.png" % i)
		print("SHOT ", ProjectSettings.globalize_path("user://night_%d.png" % i), " tick ", cur.get("tick"), " alive ", cur.get("alive_count"))
	get_tree().quit()
