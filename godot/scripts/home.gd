## Home, landscape like a mobile shooter's lobby: your operator on a lit stage on the left, the big
## PLAY button and every other way in under your right thumb, a menu rail down the left edge.
extends Node3D

const Soldier := preload("res://scripts/soldier.gd")

var ui: Control
var busy := false
var code_edit: LineEdit
var status_l: Label
var op: Node3D

func _ready() -> void:
	_stage()
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	_shade()
	_rail()
	_top()
	_left_text()
	_right()
	if "--practice-test" in _args():
		Game.practice = true
		get_tree().change_scene_to_file("res://scenes/night.tscn")
		return
	if "--online-test" in OS.get_cmdline_user_args():
		await get_tree().create_timer(2.0).timeout
		_play_now()
		return
	if "--shot" in OS.get_cmdline_user_args():
		await get_tree().create_timer(3.0).timeout
		get_viewport().get_texture().get_image().save_png("user://home.png")
		print("SHOT ", ProjectSettings.globalize_path("user://home.png"))
		get_tree().quit()

func _stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#06070c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#1c2440")
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = not OS.has_feature("mobile")
	env.environment = e
	add_child(env)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(-0.9, 1.45, 5.6)
	add_child(cam)
	cam.look_at(Vector3(-0.9, 1.0, 0))
	op = Node3D.new()
	op.set_script(Soldier)
	add_child(op)
	op.setup(Game.operator)
	op.set_gun(3)
	op.position = Vector3(-1.9, 0, 0)
	op.rotation.y = PI - 0.35
	var plate := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.75
	cyl.bottom_radius = 0.8
	cyl.height = 0.08
	plate.mesh = cyl
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("#14171f")
	pm.metallic = 0.6
	pm.roughness = 0.4
	plate.material_override = pm
	plate.position = Vector3(-1.9, 0.04, 0)
	add_child(plate)
	var key := SpotLight3D.new()
	key.position = Vector3(-1.2, 4.5, 2.4)
	key.light_color = Color("#ffd8a0")
	key.light_energy = 9.0
	key.spot_angle = 22
	key.spot_range = 10
	key.shadow_enabled = not OS.has_feature("mobile")
	add_child(key)
	key.look_at(Vector3(-1.9, 0.8, 0))
	var rim := OmniLight3D.new()
	rim.position = Vector3(-2.6, 2.0, -1.5)
	rim.light_color = Color("#6f8cff")
	rim.light_energy = 2.5
	rim.omni_range = 4
	add_child(rim)

func _process(dt: float) -> void:
	if op:
		op.animate(dt, 0, false, true)

func _shade() -> void:
	var g := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.024, 0.04, 0.0))
	grad.set_color(1, Color(0.02, 0.024, 0.04, 0.95))
	grad.add_point(0.45, Color(0.02, 0.024, 0.04, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = grad
	t.width = 256
	t.height = 4
	g.texture = t
	g.stretch_mode = TextureRect.STRETCH_SCALE
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(g)

func _rail() -> void:
	var rail := VBoxContainer.new()
	rail.position = Vector2(8, 10)
	rail.add_theme_constant_override("separation", 6)
	ui.add_child(rail)
	var logo := UI.label("◉", 26, UI.GOLD, UI.display)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.custom_minimum_size = Vector2(56, 34)
	rail.add_child(logo)
	for item in [["PLAY", ""], ["OPERATOR", "res://scenes/operators.tscn"], ["BOARD", "res://scenes/board.tscn"], ["QUESTS", "https://playblackout.fun/#/claim"], ["SETTINGS", "res://scenes/settings.tscn"], ["HOW", "res://scenes/how.tscn"]]:
		var b := UI.button(item[0], "gold" if item[0] == "PLAY" else "ghost", 10, func():
			if item[1].begins_with("http"): OS.shell_open(item[1])
			elif item[1] != "": get_tree().change_scene_to_file(item[1]))
		b.custom_minimum_size = Vector2(56, 52)
		rail.add_child(b)

func _top() -> void:
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top.position = Vector2(-10, 10)
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top.add_theme_constant_override("separation", 8)
	ui.add_child(top)
	var name_b := UI.button("● " + Game.callsign, "ghost", 13)
	name_b.add_theme_font_override("font", UI.mono)
	name_b.pressed.connect(_rename.bind(name_b))
	top.add_child(name_b)
	var wallet := UI.button("◎ connect wallet", "gold", 13, func(): Wallet.connect_wallet(ui))
	wallet.add_theme_font_override("font", UI.mono)
	top.add_child(wallet)
	Wallet.changed.connect(func(addr): wallet.text = ("◎ " + addr.substr(0, 4) + "…" + addr.substr(addr.length() - 4)) if addr != "" else "◎ connect wallet")

func _rename(b: Button) -> void:
	var e := LineEdit.new()
	e.text = Game.callsign
	e.max_length = 12
	e.custom_minimum_size = Vector2(180, 40)
	b.get_parent().add_child(e)
	b.get_parent().move_child(e, b.get_index())
	b.visible = false
	e.grab_focus()
	e.text_submitted.connect(func(t):
		var clean: String = t.to_upper().replace(" ", "")
		Game.callsign = clean.substr(0, 12) if clean != "" else Game.callsign
		Game.save()
		b.text = "● " + Game.callsign
		b.visible = true
		e.queue_free())

func _left_text() -> void:
	var v := VBoxContainer.new()
	v.position = Vector2(84, 16)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(v)
	var k := UI.label("●  THE WARDEN IS WATCHING · DEVNET", 10, UI.DIM, UI.mono)
	v.add_child(k)
	v.add_child(UI.label("BLACKOUT", 44, UI.FG, UI.display))
	var tag := UI.label("Battle royale where nobody can see you.\nNot even the chain.", 13, Color("#b9c1d6"))
	v.add_child(tag)
	var plate := VBoxContainer.new()
	plate.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	plate.position = Vector2(84, -64)
	plate.add_child(UI.label("OPERATOR", 9, UI.DIM, UI.mono))
	plate.add_child(UI.label(Game.callsign, 17, UI.GOLD, UI.display))
	ui.add_child(plate)

func _right() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	col.offset_left = -380
	col.offset_right = -14
	col.offset_top = 60
	col.offset_bottom = -12
	col.add_theme_constant_override("separation", 8)
	col.alignment = BoxContainer.ALIGNMENT_END
	ui.add_child(col)
	var play := UI.button("PLAY NOW", "primary", 26, _play_now)
	play.custom_minimum_size = Vector2(0, 86)
	col.add_child(play)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	for it in [["PRACTICE", "ghost", _practice], ["CREATE", "ghost", func(): _create(false)], ["FRIENDS", "ghost", func(): _create(true)], ["STAKED", "gold", _staked]]:
		var b := UI.button(it[0], it[1], 12, it[2])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 48)
		row.add_child(b)
	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 8)
	col.add_child(code_row)
	code_edit = LineEdit.new()
	code_edit.placeholder_text = "ROOM CODE"
	code_edit.max_length = 7
	code_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_edit.custom_minimum_size = Vector2(0, 44)
	code_row.add_child(code_edit)
	var join := UI.button("JOIN", "ghost", 13, _join_code)
	join.custom_minimum_size = Vector2(84, 44)
	code_row.add_child(join)
	status_l = UI.label("", 12, UI.DIM, UI.mono)
	status_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(status_l)

func _go_room(res: Array) -> void:
	busy = false
	if res[0]:
		Game.room_id = res[1]
		get_tree().change_scene_to_file("res://scenes/room.tscn")
	else:
		status_l.text = ""
		UI.toast(ui, str(res[1]))

func _play_now() -> void:
	if busy: return
	busy = true
	status_l.text = "finding a room…"
	_go_room(await Rooms.quick_play())

func _create(unlisted: bool) -> void:
	if busy: return
	busy = true
	status_l.text = "opening a room…"
	_go_room(await Rooms.create(unlisted))

func _join_code() -> void:
	var c := code_edit.text.replace("-", "").strip_edges()
	if c.length() != 6 or not c.is_valid_int():
		UI.toast(ui, "Room codes are 6 digits")
		return
	if busy: return
	busy = true
	status_l.text = "finding room %s…" % c
	_go_room(await Rooms.join_code(int(c)))

## practice: pick the map and how good the bots are, then drop in (offline, the real rules)
func _practice() -> void:
	var pop := PanelContainer.new()
	pop.set_anchors_preset(Control.PRESET_CENTER)
	pop.position = Vector2(-220, -130)
	pop.custom_minimum_size = Vector2(440, 0)
	ui.add_child(pop)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pop.add_child(v)
	v.add_child(UI.label("PRACTICE · YOU VS 5 BOTS · OFFLINE", 13, UI.GOLD, UI.mono))
	var maps := HBoxContainer.new()
	v.add_child(maps)
	var bots := HBoxContainer.new()
	v.add_child(bots)
	p_maps = maps
	p_bots = bots
	_practice_refresh()
	var go := HBoxContainer.new()
	go.add_theme_constant_override("separation", 8)
	v.add_child(go)
	var cancel := UI.button("CANCEL", "ghost", 14, func(): pop.queue_free())
	go.add_child(cancel)
	var start := UI.button("DROP IN", "primary", 18, func():
		Game.practice = true
		get_tree().change_scene_to_file("res://scenes/night.tscn"))
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.add_child(start)

func _staked() -> void:
	get_tree().change_scene_to_file("res://scenes/stakes.tscn")

var p_maps: HBoxContainer
var p_bots: HBoxContainer
func _practice_refresh() -> void:
	_pick_row(p_maps, ["THE YARD", "THE MEADOW"], Game.map_choice, func(i): Game.map_choice = i; _practice_refresh())
	_pick_row(p_bots, ["EASY", "NORMAL", "HARD"], [1, 0, 2].find(Game.bots), func(i): Game.bots = [1, 0, 2][i]; _practice_refresh())

func _pick_row(row: HBoxContainer, labels: Array, cur: int, on: Callable) -> void:
	for c in row.get_children():
		c.queue_free()
	for i in labels.size():
		var b := UI.button(labels[i], "gold" if i == cur else "ghost", 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(on.bind(i))
		row.add_child(b)

## test switches arrive as user args on desktop, or as launch arguments on Android
static func _args() -> PackedStringArray:
	return OS.get_cmdline_user_args() + OS.get_cmdline_args()
