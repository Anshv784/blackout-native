## Home, landscape like a mobile shooter's lobby: your operator on a lit stage on the left, the big
## PLAY button and every other way in under your right thumb, a menu rail down the left edge.
extends Node3D

const Soldier := preload("res://scripts/soldier.gd")

var ui: Control
var busy := false
var code_edit: LineEdit
var status_l: Label
var op: Node3D

var open_l: Label
var live_l: Label
var kicker_l: Label

func _ready() -> void:
	if "--practice-test" in _args():
		Game.practice = true
		get_tree().change_scene_to_file("res://scenes/night.tscn")
		return
	_stage()
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	_shade()
	_m_top()
	_m_nav()
	_m_play()
	_poll_rooms()
	if "--online-test" in OS.get_cmdline_user_args():
		await get_tree().create_timer(2.0).timeout
		_play_now()
		return
	if "--shot" in OS.get_cmdline_user_args():
		await get_tree().create_timer(3.5).timeout
		get_viewport().get_texture().get_image().save_png("user://home.png")
		print("SHOT ", ProjectSettings.globalize_path("user://home.png"))
		get_tree().quit()

## the lobby stands in the real Yard at night: your operator under a lamp, fog, the map behind
var cam: Camera3D
var drift := 0.0
var stand := Vector3(21.5, 0, 21.5)
var view_dir := Vector3(1, 0, 0) # from the operator towards the camera

## a lamp-lit spot with open ground towards the camera (checked against the map's walls)
func _pick_spot() -> void:
	var best := -1.0
	for l in BlackoutMap.lamps(0):
		for k in 16:
			var a := k * TAU / 16.0
			var d := Vector2(cos(a), sin(a))
			var p := Vector2(l.x + 0.5, l.y + 0.5) + Vector2(-d.y, d.x) * 1.7 - d * 0.6
			var clear := 0.0
			var ok := true
			for i in range(-6, 32):
				var q := p + d * (i * 0.2)
				if BlackoutMap.is_wall(0, int(floor(q.x)), int(floor(q.y))):
					if i < 26: ok = false
					break
				clear = i * 0.2
			for side in [-1.0, 1.0]:
				var q2: Vector2 = p + Vector2(-d.y, d.x) * float(side) * 1.4
				if BlackoutMap.is_wall(0, int(floor(q2.x)), int(floor(q2.y))): ok = false
			if ok and clear > best:
				best = clear
				stand = Vector3(p.x, 0, p.y)
				view_dir = Vector3(d.x, 0, d.y)
func _stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#030406")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#1c2440")
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.fog_enabled = true
	e.fog_light_color = Color("#030406")
	e.fog_density = 0.07
	e.glow_enabled = not OS.has_feature("mobile")
	env.environment = e
	add_child(env)
	var yard := Node3D.new()
	yard.set_script(load("res://scripts/yard.gd"))
	add_child(yard)
	yard.map_id = 0
	yard.build()
	_pick_spot()
	yard.light_near(stand)
	op = Node3D.new()
	op.set_script(Soldier)
	add_child(op)
	op.setup(Game.operator)
	op.set_gun(3)
	op.position = stand
	# face the camera, turned a little
	var to_cam := Vector2(view_dir.x, view_dir.z)
	op.rotation.y = -atan2(to_cam.y, to_cam.x) - PI / 2.0 + 0.45
	var key := SpotLight3D.new()
	key.position = stand + view_dir * 2.2 + Vector3(0, 3.2, 0)
	key.light_color = Color("#ffd8a0")
	key.light_energy = 7.0
	key.spot_angle = 20
	key.spot_range = 9
	key.shadow_enabled = not OS.has_feature("mobile")
	add_child(key)
	key.look_at(stand + Vector3(0, 0.9, 0))
	var rim := OmniLight3D.new()
	rim.position = stand - view_dir * 1.2 + Vector3(0, 2.0, 0)
	rim.light_color = Color("#6f8cff")
	rim.light_energy = 1.8
	rim.omni_range = 3.5
	add_child(rim)
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	# a cool rim from behind and floating dust in the lamp light, like the web's lobby
	var back := DirectionalLight3D.new()
	back.light_color = Color("#7f9cff")
	back.light_energy = 0.55
	add_child(back)
	back.look_at_from_position(stand - view_dir * 3 + Vector3(0, 3, 0), stand + Vector3(0, 1, 0))
	_dust()
	e.ambient_light_energy = 0.75
	e.fog_density = 0.045

func _process(dt: float) -> void:
	if op:
		op.animate(dt, 0, false, true)
	if cam:
		drift += dt * 0.12
		# the operator sits left of centre: aim the camera a little to their left
		var side := Vector3(-view_dir.z, 0, view_dir.x)
		cam.position = stand + view_dir * 4.7 + Vector3(0, 1.7, 0) + side * (0.5 + sin(drift) * 0.2)
		cam.look_at(stand + Vector3(0, 1.05, 0) - side * 0.9)

func _shade() -> void:
	# dark on the right (behind the buttons) and along the bottom, like the web's lobby
	var g := TextureRect.new()
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.42, 0.62, 1.0])
	grad.colors = PackedColorArray([Color(0.02, 0.024, 0.04, 0.55), Color(0.02, 0.024, 0.04, 0.0), Color(0.02, 0.024, 0.04, 0.6), Color(0.02, 0.024, 0.04, 0.94)])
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
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", UI.box(Color(0.016, 0.02, 0.035, 0.9), Color(1, 1, 1, 0.06), 0, 0))
	bg.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	bg.offset_right = 66
	ui.add_child(bg)
	var rail := VBoxContainer.new()
	rail.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	rail.offset_left = 5
	rail.offset_right = 61
	rail.offset_top = 8
	rail.offset_bottom = -8
	rail.add_theme_constant_override("separation", 2)
	ui.add_child(rail)
	var logo := Control.new()
	logo.custom_minimum_size = Vector2(56, 40)
	logo.draw.connect(func():
		logo.draw_arc(Vector2(28, 20), 10, 0, TAU, 32, UI.GOLD, 3.5, true)
		logo.draw_circle(Vector2(28, 20), 4.2, Color("#fff1c9")))
	rail.add_child(logo)
	for it in [["play", "Play", ""], ["operator", "Operator", "res://scenes/operators.tscn"], ["board", "Board", "res://scenes/board.tscn"], ["quests", "Quests", "https://playblackout.fun/#/claim"], ["how", "How", "res://scenes/how.tscn"], ["story", "Story", "res://scenes/story.tscn"], ["settings", "Settings", "res://scenes/settings.tscn"]]:
		var target: String = it[2]
		var b := UI.icon_button(it[0], it[1], func():
			if target.begins_with("http"): OS.shell_open(target)
			elif target != "": get_tree().change_scene_to_file(target), it[0] == "play", 56, 56)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rail.add_child(b)

func _top() -> void:
	var top := HBoxContainer.new()
	top.anchor_left = 1.0
	top.anchor_right = 1.0
	top.offset_left = -560
	top.offset_right = -12
	top.offset_top = 10
	top.offset_bottom = 44
	top.alignment = BoxContainer.ALIGNMENT_END
	top.add_theme_constant_override("separation", 8)
	ui.add_child(top)
	var name_b := UI.chip("", "●  " + Game.callsign)
	name_b.pressed.connect(_rename.bind(name_b))
	top.add_child(name_b)
	var wallet := UI.chip("wallet", " connect wallet" if Wallet.address == "" else " " + Wallet.address.substr(0, 4) + "…" + Wallet.address.substr(Wallet.address.length() - 4), UI.GOLD, Color(UI.GOLD, 0.55), func(): Wallet.connect_wallet(ui))
	top.add_child(wallet)
	Wallet.changed.connect(func(addr): wallet.text = (" " + addr.substr(0, 4) + "…" + addr.substr(addr.length() - 4)) if addr != "" else " connect wallet")
	var snd := UI.chip("sound", "", UI.FG, UI.LINE, func():
		Sfx.volume = 0.0 if Sfx.volume > 0 else 0.8
		Sfx.ambience(false))
	top.add_child(snd)

func _rename(b: Button) -> void:
	var e := LineEdit.new()
	e.text = Game.callsign
	e.max_length = 12
	e.custom_minimum_size = Vector2(180, 34)
	b.get_parent().add_child(e)
	b.get_parent().move_child(e, b.get_index())
	b.visible = false
	e.grab_focus()
	e.text_submitted.connect(func(t):
		var clean: String = t.to_upper().replace(" ", "")
		Game.callsign = clean.substr(0, 12) if clean != "" else Game.callsign
		Game.save()
		b.text = "●  " + Game.callsign
		b.visible = true
		e.queue_free())

func _left_text() -> void:
	var v := VBoxContainer.new()
	v.position = Vector2(86, 14)
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(v)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.35), UI.LINE, 999, 10))
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	kicker_l = UI.label("●  THE WARDEN IS WATCHING · every room is free", 9, UI.DIM, UI.mono)
	pill.add_child(kicker_l)
	v.add_child(pill)
	v.add_child(UI.wordmark(46))
	var tag := RichTextLabel.new()
	tag.bbcode_enabled = true
	tag.fit_content = true
	tag.custom_minimum_size = Vector2(330, 0)
	tag.add_theme_font_size_override("normal_font_size", 13)
	tag.add_theme_font_size_override("bold_font_size", 13)
	tag.add_theme_font_override("bold_font", UI.semi)
	tag.add_theme_color_override("default_color", Color("#b9c1d6"))
	tag.text = "Battle royale where [b][color=#ffffff]nobody can see you[/color][/b]. Not even the chain."
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tag)
	var plate := VBoxContainer.new()
	plate.anchor_top = 1.0
	plate.anchor_bottom = 1.0
	plate.offset_left = 86
	plate.offset_top = -62
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(UI.label("OPERATOR", 8, UI.DIM, UI.mono))
	plate.add_child(UI.label(Game.callsign, 16, UI.GOLD, UI.mono))
	ui.add_child(plate)

func _right() -> void:
	var col := VBoxContainer.new()
	col.anchor_left = 1.0
	col.anchor_right = 1.0
	col.anchor_bottom = 1.0
	col.offset_left = -430
	col.offset_right = -14
	col.offset_top = 58
	col.offset_bottom = -12
	col.add_theme_constant_override("separation", 8)
	col.alignment = BoxContainer.ALIGNMENT_END
	ui.add_child(col)
	var play := UI.play_button("PLAY NOW", "bots fill the empty seats", _play_now)
	play.custom_minimum_size = Vector2(0, 96)
	col.add_child(play)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	for it in [["target", "PRACTICE", _practice, false], ["room", "CREATE", func(): _create(false), false], ["friends", "FRIENDS", func(): _create(true), false], ["stake", "STAKED", _staked, true]]:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 50)
		var gold: bool = it[3]
		for st in ["normal", "hover", "focus"]:
			b.add_theme_stylebox_override(st, UI.glass(12, 6, Color(UI.GOLD, 0.5) if gold else UI.LINE))
		b.add_theme_stylebox_override("pressed", UI.glass(12, 6, UI.GOLD, Color(0.1, 0.11, 0.16, 0.95)))
		var h := HBoxContainer.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 6)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var c := UI.GOLD if gold else UI.FG
		h.add_child(UI.icon(it[0], 17, c))
		h.add_child(UI.label(it[1], 11, c, UI.mono))
		b.pressed.connect(it[2])
		UI.pressable(b)
		row.add_child(b)
	var code_row := PanelContainer.new()
	code_row.add_theme_stylebox_override("panel", UI.glass(12, 0))
	col.add_child(code_row)
	var ch := HBoxContainer.new()
	code_row.add_child(ch)
	code_edit = LineEdit.new()
	code_edit.placeholder_text = "ROOM CODE"
	code_edit.max_length = 7
	code_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_edit.custom_minimum_size = Vector2(0, 42)
	code_edit.add_theme_stylebox_override("normal", UI.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 12, 14))
	code_edit.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 12, 14))
	code_edit.add_theme_font_size_override("font_size", 14)
	code_edit.add_theme_color_override("font_placeholder_color", Color("#4a5165"))
	ch.add_child(code_edit)
	var join := Button.new()
	join.text = "JOIN"
	join.focus_mode = Control.FOCUS_NONE
	join.custom_minimum_size = Vector2(80, 42)
	join.add_theme_font_override("font", UI.mono)
	join.add_theme_font_size_override("font_size", 12)
	join.add_theme_color_override("font_color", UI.GOLD)
	for st in ["normal", "hover", "focus", "pressed"]:
		join.add_theme_stylebox_override(st, UI.box(Color("#141826"), Color(0, 0, 0, 0), 12, 8))
	join.pressed.connect(_join_code)
	ch.add_child(join)
	var pills := HBoxContainer.new()
	pills.add_theme_constant_override("separation", 8)
	col.add_child(pills)
	open_l = _pill(pills, "OPEN ROOMS", "…", UI.FG, UI.LINE)
	live_l = _pill(pills, "NIGHTS LIVE", "…", UI.FG, UI.LINE)
	var q := _pill(pills, "QUESTS", "claim ✦", Color("#d9a8ff"), Color(UI.VIOLET, 0.35))
	q.get_parent().get_parent().gui_input.connect(func(e):
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and not e.pressed: OS.shell_open("https://playblackout.fun/#/claim"))
	status_l = UI.label("", 11, UI.DIM, UI.mono)
	status_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(status_l)

func _pill(row: HBoxContainer, title: String, value: String, color: Color, border: Color) -> Label:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UI.glass(12, 10, border, Color(0.04, 0.047, 0.075, 0.82)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	v.add_child(UI.label(title, 8, UI.DIM, UI.mono))
	var val := UI.label(value, 14, color, UI.mono)
	v.add_child(val)
	row.add_child(p)
	return val

## live counts from the rollup, every few seconds
func _poll_rooms() -> void:
	while is_inside_tree():
		var r: Array = await Net.req("rooms", Net.PUBLIC_ROOMS + Net.PRIVATE_ROOMS + Net.STAKED_ROOMS)
		var sl: Array = await Net.req("slot", [])
		if not is_inside_tree():
			return
		if r[0] and sl[0]:
			var open := 0
			var live := 0
			var players := 0
			for room in r[1]:
				var st := int(room["status"])
				if st == 2 or st == 3:
					live += 1
				if st == 0 and not room["unlisted"] and Rooms.host_here(room, sl[1]) and Rooms.first_empty(room) >= 0:
					open += 1
				players += Rooms.humans_live(room, sl[1])
			open_l.text = str(open)
			live_l.text = str(live)
			kicker_l.text = "DEVNET · " + ("%d %s in the dark" % [live, "night" if live == 1 else "nights"] if live > 0 else ("%d open %s" % [open, "room" if open == 1 else "rooms"] if open > 0 else "every room is free"))
		else:
			open_l.text = "—"
			live_l.text = "offline"
		await get_tree().create_timer(5.0).timeout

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
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.02, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(dim)
	var pop := PanelContainer.new()
	pop.add_theme_stylebox_override("panel", UI.glass(18, 20, Color(UI.GOLD, 0.35), Color(0.035, 0.04, 0.065, 0.97)))
	pop.set_anchors_preset(Control.PRESET_CENTER)
	pop.offset_left = -250
	pop.offset_right = 250
	pop.offset_top = -120
	pop.offset_bottom = 120
	ui.add_child(pop)
	pop.tree_exiting.connect(dim.queue_free)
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

# ================================================================ mobile layout (PUBG-style)

const MODES := [
	["quick", "QUICK PLAY", "Joins the busiest open room · bots fill the seats", "play"],
	["practice", "PRACTICE", "You vs 5 bots · offline · the real rules", "target"],
	["create", "CREATE ROOM", "A public room you host", "room"],
	["friends", "PLAY WITH FRIENDS", "A private room with a 6-digit code", "friends"],
	["code", "JOIN WITH CODE", "Got a code from a friend? Enter it", "lock"],
	["staked", "STAKED NIGHT", "0.01–0.05 SOL tables · devnet SOL", "stake"],
]
var mode := "quick"
var mode_title: Label
var mode_sub: Label
var mode_icon: TextureRect
var start_b: Button
const M := 24.0 # safe margin from the screen edges

func _m_top() -> void:
	# player card, top-left
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.glass(16, 10, UI.LINE, Color(0.03, 0.035, 0.055, 0.82)))
	card.position = Vector2(M, 16)
	ui.add_child(card)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	card.add_child(h)
	var badge := Control.new()
	badge.custom_minimum_size = Vector2(46, 46)
	badge.draw.connect(func():
		badge.draw_circle(Vector2(23, 23), 22, Color("#141826"))
		badge.draw_arc(Vector2(23, 23), 22, 0, TAU, 40, UI.GOLD, 2.0, true)
		badge.draw_arc(Vector2(23, 23), 9, 0, TAU, 32, UI.GOLD, 3.5, true)
		badge.draw_circle(Vector2(23, 23), 3.6, Color("#fff1c9")))
	h.add_child(badge)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	var nm := Button.new()
	nm.text = Game.callsign + "  ✎"
	nm.flat = true
	nm.focus_mode = Control.FOCUS_NONE
	nm.alignment = HORIZONTAL_ALIGNMENT_LEFT
	nm.add_theme_font_override("font", UI.display)
	nm.add_theme_font_size_override("font_size", 20)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		nm.add_theme_color_override(c, UI.FG)
	nm.pressed.connect(_rename.bind(nm))
	v.add_child(nm)
	kicker_l = UI.label("DEVNET · every room is free", 12, UI.DIM, UI.mono)
	v.add_child(kicker_l)
	# wordmark, top-centre, small
	var wm := UI.wordmark(30)
	wm.anchor_left = 0.5
	wm.anchor_right = 0.5
	wm.offset_left = -95
	wm.offset_top = 18
	ui.add_child(wm)
	# chips, top-right
	var top := HBoxContainer.new()
	top.anchor_left = 1.0
	top.anchor_right = 1.0
	top.offset_left = -600
	top.offset_right = -M
	top.offset_top = 18
	top.offset_bottom = 62
	top.alignment = BoxContainer.ALIGNMENT_END
	top.add_theme_constant_override("separation", 10)
	ui.add_child(top)
	var wallet := _top_chip("wallet", "  CONNECT WALLET" if Wallet.address == "" else "  " + Wallet.address.substr(0, 4) + "…" + Wallet.address.substr(Wallet.address.length() - 4), UI.GOLD, Color(UI.GOLD, 0.55), func(): Wallet.connect_wallet(ui))
	top.add_child(wallet)
	Wallet.changed.connect(func(addr): wallet.text = ("  " + addr.substr(0, 4) + "…" + addr.substr(addr.length() - 4)) if addr != "" else "  CONNECT WALLET")
	top.add_child(_top_chip("sound", "", UI.FG, UI.LINE, func():
		Sfx.volume = 0.0 if Sfx.volume > 0 else 0.8
		Sfx.ambience(Sfx.volume > 0)))
	top.add_child(_top_chip("settings", "", UI.FG, UI.LINE, func(): Curtain.go("res://scenes/settings.tscn")))

func _top_chip(icon_name: String, text: String, color: Color, border: Color, on: Callable) -> Button:
	var b := UI.chip(icon_name, text, color, border, on)
	b.custom_minimum_size = Vector2(46 if text == "" else 0, 44)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_constant_override("icon_max_width", 20)
	return b

func _m_nav() -> void:
	var row := HBoxContainer.new()
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = M
	row.offset_top = -96
	row.offset_bottom = -M
	row.add_theme_constant_override("separation", 10)
	ui.add_child(row)
	for it in [["operator", "OPERATOR", "res://scenes/operators.tscn"], ["board", "BOARD", "res://scenes/board.tscn"], ["quests", "QUESTS", "https://playblackout.fun/#/claim"], ["how", "HOW", "res://scenes/how.tscn"], ["story", "STORY", "res://scenes/story.tscn"]]:
		var target: String = it[2]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(82, 72)
		for st in ["normal", "hover", "focus"]:
			b.add_theme_stylebox_override(st, UI.glass(14, 6, UI.LINE, Color(0.03, 0.035, 0.055, 0.82)))
		b.add_theme_stylebox_override("pressed", UI.glass(14, 6, UI.GOLD, Color(0.08, 0.09, 0.13, 0.95)))
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 5)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var ic := UI.icon(it[0], 26, UI.FG)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var l := UI.label(it[1], 11, UI.DIM, UI.mono)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		b.pressed.connect(func():
			if Settings.haptics: Input.vibrate_handheld(8)
			if target.begins_with("http"): OS.shell_open(target)
			else: Curtain.go(target))
		UI.pressable(b)
		row.add_child(b)

func _m_play() -> void:
	var col := VBoxContainer.new()
	col.anchor_left = 1.0
	col.anchor_right = 1.0
	col.anchor_top = 1.0
	col.anchor_bottom = 1.0
	col.offset_left = -400
	col.offset_right = -M
	col.offset_top = -300
	col.offset_bottom = -M
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", 10)
	ui.add_child(col)
	# live counts
	var pills := HBoxContainer.new()
	pills.add_theme_constant_override("separation", 10)
	col.add_child(pills)
	open_l = _m_stat(pills, "OPEN ROOMS")
	live_l = _m_stat(pills, "NIGHTS LIVE")
	# the mode card: what START will do; tap to change
	var card := Button.new()
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size = Vector2(0, 74)
	for st in ["normal", "hover", "focus"]:
		card.add_theme_stylebox_override(st, UI.glass(16, 14, Color(1, 1, 1, 0.12), Color(0.03, 0.035, 0.055, 0.88)))
	card.add_theme_stylebox_override("pressed", UI.glass(16, 14, UI.GOLD, Color(0.08, 0.09, 0.13, 0.95)))
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 16
	h.offset_right = -16
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(h)
	mode_icon = UI.icon("play", 30, UI.GOLD)
	mode_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(mode_icon)
	var mv := VBoxContainer.new()
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mv.add_theme_constant_override("separation", 0)
	h.add_child(mv)
	mv.add_child(UI.label("MODE", 10, UI.DIM, UI.mono))
	mode_title = UI.label("QUICK PLAY", 20, UI.FG, UI.display)
	mv.add_child(mode_title)
	mode_sub = UI.label("", 11, UI.DIM)
	mode_sub.clip_text = true
	mode_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mv.add_child(mode_sub)
	mv.clip_contents = true
	var chev := UI.label("CHANGE ›", 12, UI.GOLD, UI.mono)
	chev.custom_minimum_size = Vector2(78, 0)
	chev.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	chev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(chev)
	card.pressed.connect(_mode_sheet)
	UI.pressable(card)
	col.add_child(card)
	start_b = UI.play_button("START", "", _start)
	start_b.custom_minimum_size = Vector2(0, 96)
	(start_b.get_child(0).get_child(0) as Label).add_theme_font_size_override("font_size", 36)
	col.add_child(start_b)
	status_l = UI.label("", 12, UI.DIM, UI.mono)
	status_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(status_l)
	_set_mode(mode)

func _m_stat(row: HBoxContainer, title: String) -> Label:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UI.glass(12, 12, UI.LINE, Color(0.03, 0.035, 0.055, 0.78)))
	var h := HBoxContainer.new()
	p.add_child(h)
	var t := UI.label(title, 11, UI.DIM, UI.mono)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var v := UI.label("…", 18, UI.FG, UI.display)
	h.add_child(v)
	row.add_child(p)
	return v

func _set_mode(m: String) -> void:
	mode = m
	for it in MODES:
		if it[0] == m:
			mode_title.text = it[1]
			mode_sub.text = it[2]
			mode_icon.texture = load("res://assets/icons/%s.svg" % it[3])
	var sub := start_b.get_child(0).get_child(1) as Label
	sub.text = {"quick": "drop into a night", "practice": "offline vs bots", "create": "open your room", "friends": "get a code to share", "code": "enter the code", "staked": "pick a table"}[m]

func _start() -> void:
	match mode:
		"quick": _play_now()
		"practice": _practice()
		"create": _create(false)
		"friends": _create(true)
		"staked": _staked()
		"code": _code_sheet()

## the mode list, as a sheet sliding over the lobby
func _mode_sheet() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.02, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(dim)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UI.glass(20, 18, Color(1, 1, 1, 0.12), Color(0.035, 0.04, 0.065, 0.98)))
	sheet.anchor_left = 1.0
	sheet.anchor_right = 1.0
	sheet.anchor_bottom = 1.0
	sheet.offset_left = -560
	sheet.offset_right = -M
	sheet.offset_top = M
	sheet.offset_bottom = -M
	ui.add_child(sheet)
	var close := func():
		dim.queue_free()
		sheet.queue_free()
	dim.gui_input.connect(func(e):
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and not e.pressed: close.call())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	sheet.add_child(v)
	v.add_child(UI.label("CHOOSE A MODE", 13, UI.GOLD, UI.mono))
	for it in MODES:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 66)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var sel: bool = it[0] == mode
		for st in ["normal", "hover", "focus"]:
			b.add_theme_stylebox_override(st, UI.glass(14, 10, UI.GOLD if sel else UI.LINE, Color(1, 0.82, 0.4, 0.08) if sel else Color(1, 1, 1, 0.03)))
		b.add_theme_stylebox_override("pressed", UI.glass(14, 10, UI.GOLD, Color(1, 0.82, 0.4, 0.14)))
		var h := HBoxContainer.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 16
		h.offset_right = -16
		h.add_theme_constant_override("separation", 14)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var ic := UI.icon(it[3], 26, UI.GOLD if sel else UI.FG)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var tv := VBoxContainer.new()
		tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tv.add_theme_constant_override("separation", 0)
		h.add_child(tv)
		tv.add_child(UI.label(it[1], 17, UI.GOLD if sel else UI.FG, UI.display))
		tv.add_child(UI.label(it[2], 12, UI.DIM))
		var id: String = it[0]
		b.pressed.connect(func():
			if Settings.haptics: Input.vibrate_handheld(8)
			_set_mode(id)
			close.call())
		UI.pressable(b)
		v.add_child(b)

## join with a code: a big number field and JOIN
func _code_sheet() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.02, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(dim)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.glass(20, 22, Color(UI.GOLD, 0.35), Color(0.035, 0.04, 0.065, 0.98)))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -260
	p.offset_right = 260
	p.offset_top = -120
	p.offset_bottom = 80
	ui.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UI.label("JOIN WITH CODE", 13, UI.GOLD, UI.mono))
	code_edit = LineEdit.new()
	code_edit.placeholder_text = "123456"
	code_edit.max_length = 7
	code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	code_edit.custom_minimum_size = Vector2(0, 64)
	code_edit.add_theme_font_override("font", UI.display)
	code_edit.add_theme_font_size_override("font_size", 34)
	v.add_child(code_edit)
	code_edit.grab_focus()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var cancel := UI.button("CANCEL", "ghost", 15, func(): dim.queue_free(); p.queue_free())
	cancel.custom_minimum_size = Vector2(130, 56)
	row.add_child(cancel)
	var join := UI.play_button("JOIN", "", func():
		dim.queue_free()
		p.queue_free()
		_join_code())
	join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join.custom_minimum_size = Vector2(0, 56)
	row.add_child(join)

func _dust() -> void:
	var p := GPUParticles3D.new()
	p.amount = 36
	p.lifetime = 9.0
	p.preprocess = 9.0
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(2.2, 1.2, 2.2)
	m.gravity = Vector3(0, -0.02, 0)
	m.initial_velocity_min = 0.02
	m.initial_velocity_max = 0.08
	m.direction = Vector3(0.3, 0.2, 0.1)
	m.spread = 180
	m.scale_min = 0.5
	m.scale_max = 1.2
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.012)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.albedo_color = Color(1, 0.9, 0.7, 0.35)
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = qm
	p.draw_pass_1 = q
	p.position = stand + Vector3(0, 1.8, 0)
	add_child(p)
