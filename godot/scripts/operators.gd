## Operators, like a mobile shooter's character screen: the operator big on a lit stand over the
## Yard backdrop (drag to turn), name and role on the left, the roster as cards on the right, and
## EQUIP. Names and roles are the web's (app/src/game/look.ts). Saved on this phone.
extends Node3D

const Soldier := preload("res://scripts/soldier.gd")
# same order as soldier.gd OPERATORS
const ROSTER := [
	["heraklios", "TITAN", "heavy armour · officer"],
	["arissa", "VIPER", "scout · light on her feet"],
	["ganfaul", "GRIM", "scarred · relentless"],
	["maria", "ECHO", "ranger · patient"],
	["medea", "VEIL", "duelist · cold-blooded"],
	["vampire", "NOX", "night stalker"],
]
const M := 28
var idx := 0
var op: Node3D
var name_l: Label
var role_l: Label
var equip: Button
var equip_l: Label
var cards: Array = []
var spin := 0.0
var cam: Camera3D
var t := 0.0
var enter_nodes: Array = []

func _ready() -> void:
	idx = Game.operator % ROSTER.size()
	# the Yard backdrop behind everything
	var bgl := CanvasLayer.new()
	bgl.layer = -1
	add_child(bgl)
	var v := VideoStreamPlayer.new()
	v.stream = load("res://assets/video/lobby_loop.ogv")
	v.autoplay = true
	v.expand = true
	v.loop = true
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.modulate = Color(0.55, 0.55, 0.62)
	bgl.add_child(v)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CANVAS
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#2a3150")
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	add_child(env)
	cam = Camera3D.new()
	cam.fov = 30
	add_child(cam)
	var key := SpotLight3D.new()
	key.position = Vector3(0.6, 4.4, 2.2)
	key.light_color = Color("#ffdcaa")
	key.light_energy = 10.0
	key.spot_angle = 26
	key.spot_range = 10
	add_child(key)
	key.look_at(Vector3(0, 0.9, 0))
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.4, 2.0, -1.4)
	rim.light_color = Color("#8a7dff")
	rim.light_energy = 2.5
	rim.omni_range = 5
	add_child(rim)
	_stand()
	_spawn()
	_ui()
	_refresh()
	_enter()
	if "--shot" in OS.get_cmdline_user_args():
		await get_tree().create_timer(2.5).timeout
		get_viewport().get_texture().get_image().save_png("user://op.png")
		get_tree().quit()

func _stand() -> void:
	var plate := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.75
	cyl.bottom_radius = 0.82
	cyl.height = 0.1
	plate.mesh = cyl
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("#10131b")
	pm.metallic = 0.7
	pm.roughness = 0.3
	plate.material_override = pm
	plate.position.y = -0.05
	add_child(plate)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.75
	tm.outer_radius = 0.8
	tm.rings = 48
	ring.mesh = tm
	ring.scale = Vector3(1, 0.2, 1)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(1, 0.82, 0.4)
	ring.material_override = rm
	add_child(ring)

func _spawn() -> void:
	if op:
		op.queue_free()
	op = Node3D.new()
	op.set_script(Soldier)
	add_child(op)
	op.setup(idx)
	op.set_gun(3)
	op.rotation.y = PI + 0.45 + spin

static func _slant(bg: Color, edge: Color, pad := 12, skew := 0.18) -> StyleBoxFlat:
	var sb := UI.box(bg, edge, 6, pad)
	sb.skew = Vector2(skew, 0)
	sb.set_border_width_all(2 if edge.a > 0.5 else (1 if edge.a > 0 else 0))
	return sb

func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	# shade the two sides so text and cards read over the video
	for side in [[Vector2(0, 0.5), Vector2(1, 0.5)], [Vector2(1, 0.5), Vector2(0, 0.5)]]:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.01, 0.01, 0.02, 0.85), Color(0.01, 0.01, 0.02, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.45])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = side[0]
		gt.fill_to = side[1]
		var r := TextureRect.new()
		r.texture = gt
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(r)
	# top-left: back + title
	var top := HBoxContainer.new()
	top.position = Vector2(M, 18)
	top.add_theme_constant_override("separation", 16)
	ui.add_child(top)
	enter_nodes.append([top, -300])
	var back := Button.new()
	back.focus_mode = Control.FOCUS_NONE
	back.text = "‹  LOBBY"
	back.custom_minimum_size = Vector2(130, 48)
	back.add_theme_font_override("font", UI.display)
	back.add_theme_font_size_override("font_size", 16)
	for k in ["normal", "hover", "focus"]:
		back.add_theme_stylebox_override(k, _slant(Color(0.03, 0.035, 0.055, 0.85), Color(1, 1, 1, 0.12)))
	back.add_theme_stylebox_override("pressed", _slant(Color(1, 0.82, 0.4, 0.25), UI.GOLD))
	back.pressed.connect(func(): Curtain.go("res://scenes/home.tscn"))
	UI.pressable(back)
	top.add_child(back)
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", 0)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.add_child(UI.label("OPERATORS", 22, UI.FG, UI.display))
	title.add_child(UI.label("WHO WALKS INTO THE DARK", 10, UI.DIM, UI.mono))
	top.add_child(title)
	# left: the selected operator
	var info := VBoxContainer.new()
	info.anchor_top = 1.0
	info.anchor_bottom = 1.0
	info.offset_left = M + 6
	info.offset_top = -300
	info.offset_bottom = -M
	info.offset_right = M + 520
	info.alignment = BoxContainer.ALIGNMENT_END
	info.add_theme_constant_override("separation", 4)
	ui.add_child(info)
	enter_nodes.append([info, -400])
	info.add_child(UI.label("OPERATOR", 12, UI.GOLD, UI.mono))
	name_l = UI.label("", 76, UI.FG, UI.display)
	name_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	name_l.add_theme_constant_override("shadow_offset_y", 4)
	info.add_child(name_l)
	role_l = UI.label("", 15, UI.DIM, UI.mono)
	info.add_child(role_l)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 10)
	info.add_child(sp)
	var hint := HBoxContainer.new()
	hint.add_theme_constant_override("separation", 8)
	var hi := UI.icon("operator", 16, UI.DIM)
	hi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint.add_child(hi)
	hint.add_child(UI.label("Drag to turn · everyone at your table sees them", 12, UI.DIM, UI.body))
	info.add_child(hint)
	# right: roster cards + EQUIP
	var col := VBoxContainer.new()
	col.anchor_left = 1.0
	col.anchor_right = 1.0
	col.anchor_bottom = 1.0
	col.offset_left = -470
	col.offset_right = -M
	col.offset_top = 18
	col.offset_bottom = -M
	col.add_theme_constant_override("separation", 12)
	ui.add_child(col)
	enter_nodes.append([col, 500])
	col.add_child(UI.label("ROSTER · %d OPERATORS" % ROSTER.size(), 11, UI.DIM, UI.mono))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(grid)
	for i in ROSTER.size():
		grid.add_child(_card(i))
	equip = Button.new()
	equip.focus_mode = Control.FOCUS_NONE
	equip.custom_minimum_size = Vector2(0, 84)
	equip_l = UI.label("EQUIP", 34, Color("#141006"), UI.display)
	equip_l.set_anchors_preset(Control.PRESET_FULL_RECT)
	equip_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	equip_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	equip_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	equip.add_child(equip_l)
	equip.pressed.connect(func():
		if Settings.haptics: Input.vibrate_handheld(16)
		Game.operator = idx
		Game.save()
		_refresh()
		UI.toast(ui, ROSTER[idx][1] + " equipped"))
	UI.pressable(equip)
	col.add_child(equip)

func _card(i: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	var pic := TextureRect.new()
	pic.texture = load("res://assets/thumbs/%s.png" % ROSTER[i][0])
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_bottom = -30
	pic.offset_top = 6
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var nm := UI.label(ROSTER[i][1], 15, UI.FG, UI.display)
	nm.anchor_top = 1.0
	nm.anchor_bottom = 1.0
	nm.anchor_right = 1.0
	nm.offset_top = -30
	nm.offset_bottom = -6
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nm)
	var tag := UI.label("", 10, Color("#141006"), UI.mono)
	tag.position = Vector2(8, 6)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tag)
	b.pressed.connect(func():
		if Settings.haptics: Input.vibrate_handheld(8)
		_pick(i))
	UI.pressable(b)
	cards.append([b, nm, tag])
	return b

func _pick(i: int) -> void:
	if i == idx:
		return
	idx = i
	_spawn()
	_refresh()
	# a little pop on the name, like swapping characters in a shooter's lobby
	name_l.modulate.a = 0
	name_l.position.x -= 30
	var tw := create_tween().set_parallel()
	tw.tween_property(name_l, "modulate:a", 1.0, 0.25)
	tw.tween_property(name_l, "position:x", name_l.position.x + 30, 0.3).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)

func _refresh() -> void:
	name_l.text = ROSTER[idx][1]
	role_l.text = ROSTER[idx][2].to_upper()
	for i in cards.size():
		var b: Button = cards[i][0]
		var on := i == idx
		var mine := i == Game.operator % ROSTER.size()
		var sb := UI.box(Color(0.06, 0.07, 0.1, 0.92) if on else Color(0.03, 0.035, 0.055, 0.82), UI.GOLD if on else Color(1, 1, 1, 0.08), 10, 0)
		sb.set_border_width_all(2 if on else 1)
		for k in ["normal", "hover", "focus", "pressed"]:
			b.add_theme_stylebox_override(k, sb)
		(cards[i][1] as Label).add_theme_color_override("font_color", UI.GOLD if on else UI.FG)
		var tag: Label = cards[i][2]
		tag.text = " IN USE " if mine else ""
		tag.add_theme_stylebox_override("normal", UI.box(UI.GOLD, Color(0, 0, 0, 0), 3, 2) if mine else StyleBoxEmpty.new())
	var equipped := idx == Game.operator % ROSTER.size()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.035, 0.055, 0.85) if equipped else Color("#ffcf52")
	st.skew = Vector2(0.16, 0)
	st.set_corner_radius_all(8)
	st.border_width_bottom = 0 if equipped else 5
	st.border_color = Color("#b8861f")
	if equipped:
		st.set_border_width_all(1)
		st.border_color = Color(UI.GOLD, 0.5)
	for k in ["normal", "hover", "focus", "pressed", "disabled"]:
		equip.add_theme_stylebox_override(k, st)
	equip_l.text = "✓  EQUIPPED" if equipped else "EQUIP " + ROSTER[idx][1]
	equip_l.add_theme_color_override("font_color", UI.GOLD if equipped else Color("#141006"))
	equip_l.add_theme_font_size_override("font_size", 24 if equipped else 30)
	equip.disabled = equipped

func _enter() -> void:
	await get_tree().process_frame
	var i := 0
	for en in enter_nodes:
		var n: Control = en[0]
		var x := n.position.x
		n.position.x = x + en[1]
		n.modulate.a = 0
		var tw := create_tween().set_parallel()
		tw.tween_property(n, "position:x", x, 0.45).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT).set_delay(0.05 * i)
		tw.tween_property(n, "modulate:a", 1.0, 0.3).set_delay(0.05 * i)
		i += 1

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		spin += e.relative.x * 0.01
		if op:
			op.rotation.y = PI + 0.45 + spin

func _process(dt: float) -> void:
	t += dt
	# the operator sits a little left of centre, between the name and the roster
	cam.position = Vector3(0.75 + sin(t * 0.3) * 0.06, 1.45, 5.6)
	cam.look_at(Vector3(0.75, 0.95, 0))
	if op:
		op.animate(dt, 0, false, true)
