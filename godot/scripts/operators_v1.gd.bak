## Pick your operator: turn them on the stand, choose, saved on this phone and sent with your seat.
extends Node3D

const Soldier := preload("res://scripts/soldier.gd")
const NAMES := ["TITAN", "WRAITH", "GRIM", "VIPER", "MEDEA", "COUNT"]
var idx := 0
var op: Node3D
var name_l: Label

func _ready() -> void:
	idx = Game.operator
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#06070c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#1c2440")
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	add_child(env)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, 1.3, 5.2)
	add_child(cam)
	cam.look_at(Vector3(0, 1.0, 0))
	var key := SpotLight3D.new()
	key.position = Vector3(0.8, 4.5, 2.6)
	key.light_color = Color("#ffd8a0")
	key.light_energy = 9.0
	key.spot_angle = 24
	key.spot_range = 10
	add_child(key)
	key.look_at(Vector3(0, 0.8, 0))
	_spawn()
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	var back := UI.button("← BACK", "ghost", 12, func(): get_tree().change_scene_to_file("res://scenes/home.tscn"))
	back.position = Vector2(14, 12)
	ui.add_child(back)
	name_l = UI.label("", 34, UI.FG, UI.display)
	name_l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	name_l.position = Vector2(-120, 14)
	name_l.custom_minimum_size = Vector2(240, 0)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(name_l)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.position = Vector2(-210, -74)
	row.add_theme_constant_override("separation", 10)
	ui.add_child(row)
	row.add_child(UI.button("◀", "ghost", 20, func(): _pick(-1)))
	var choose := UI.button("CHOOSE", "primary", 18, func():
		Game.operator = idx
		Game.save()
		get_tree().change_scene_to_file("res://scenes/home.tscn"))
	choose.custom_minimum_size = Vector2(240, 56)
	row.add_child(choose)
	row.add_child(UI.button("▶", "ghost", 20, func(): _pick(1)))
	_label()
	if "--shot" in OS.get_cmdline_user_args():
		var rot := OS.get_cmdline_user_args()
		for a in rot:
			if a.begins_with("--rot="):
				var p := a.substr(6).split(",")
				GunFit.rot = Vector3(float(p[0]), float(p[1]), float(p[2]))
				_spawn()
			if a.begins_with("--pos="):
				var p := a.substr(6).split(",")
				GunFit.pos = Vector3(float(p[0]), float(p[1]), float(p[2]))
				_spawn()
		op.rotation.y = PI * 0.5
		await get_tree().create_timer(2.0).timeout
		get_viewport().get_texture().get_image().save_png("user://op.png")
		get_tree().quit()

func _spawn() -> void:
	if op:
		op.queue_free()
	op = Node3D.new()
	op.set_script(Soldier)
	add_child(op)
	op.setup(idx)
	op.set_gun(3)
	op.rotation.y = PI

func _pick(d: int) -> void:
	idx = posmod(idx + d, NAMES.size())
	_spawn()
	_label()

func _label() -> void:
	name_l.text = NAMES[idx]

var drag := false
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		op.rotation.y += e.relative.x * 0.01

func _process(dt: float) -> void:
	if op:
		op.animate(dt, 0, false, true)
