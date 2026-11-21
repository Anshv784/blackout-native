## The lobby, like the web's: every seat a lit pedestal with that player's operator (open seats
## stand empty), names above their heads, and a dock at the bottom: invite / the night / settings.
## Keeps your seat alive with a heartbeat; when the night starts it hands over to the night scene.
extends Node3D

const Soldier := preload("res://scripts/soldier.gd")
const STATUS := ["LOBBY", "SEEDING", "COUNTDOWN", "LIVE", "ENDED", "LIGHTS ON"]
const BOTS := ["NORMAL", "EASY", "HARD"]
const SEAT_COLORS := [Color("#ffd166"), Color("#ff5d73"), Color("#4dff9a"), Color("#38e1ff"), Color("#c77dff"), Color("#ff9f43"), Color("#f8f8f8"), Color("#7aa2ff")]

var room: Dictionary = {}
var ui: Control
var pads := []      # per seat: {root, soldier, tag, op}
var dock_night: VBoxContainer
var dock_set: VBoxContainer
var dock_inv: VBoxContainer
var info: Label
var last_beat := 0.0
var leaving := false
var cam: Camera3D

func _ready() -> void:
	_stage()
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	var exit := UI.chip("back", " LEAVE ROOM", UI.FG, UI.LINE, _leave)
	exit.position = Vector2(14, 12)
	ui.add_child(exit)
	info = UI.label("ROOM %d" % Game.room_id, 12, UI.DIM, UI.mono)
	info.anchor_left = 1.0
	info.anchor_right = 1.0
	info.offset_left = -520
	info.offset_right = -16
	info.offset_top = 18
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ui.add_child(info)
	_dock()
	Net.room_changed.connect(_on_room)
	Net.watch_room_for(Game.room_id)
	var r: Array = await Net.req("rooms", [Game.room_id])
	if r[0] and r[1].size() > 0:
		_on_room(r[1][0])
	if "--lobby-shot" in OS.get_cmdline_user_args():
		await get_tree().create_timer(5.0).timeout
		get_viewport().get_texture().get_image().save_png("user://lobby.png")
		print("LOBBYSHOT status ", room.get("status"))
		get_tree().quit()

func _stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#030406")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#1c2440")
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.fog_enabled = true
	e.fog_light_color = Color("#030406")
	e.fog_density = 0.04
	env.environment = e
	add_child(env)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 14)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#0d0f15")
	fm.roughness = 0.6
	fm.metallic = 0.3
	floor.material_override = fm
	add_child(floor)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 20, 0)
	key.light_color = Color("#ffe2b8")
	key.light_energy = 0.55
	add_child(key)
	cam = Camera3D.new()
	cam.fov = 38
	cam.position = Vector3(0, 2.6, 9.0)
	add_child(cam)
	cam.look_at(Vector3(0, 0.9, 0))
	for i in 8:
		var root := Node3D.new()
		root.position = Vector3((i - 3.5) * 1.55, 0, -absf(i - 3.5) * 0.25)
		add_child(root)
		var ped := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.55
		cyl.bottom_radius = 0.6
		cyl.height = 0.12
		ped.mesh = cyl
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color("#14171f")
		mm.metallic = 0.6
		mm.roughness = 0.35
		ped.material_override = mm
		ped.position.y = 0.06
		root.add_child(ped)
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.55
		t.outer_radius = 0.6
		ring.mesh = t
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.albedo_color = Color(SEAT_COLORS[i], 0.85)
		ring.material_override = rm
		ring.position.y = 0.13
		root.add_child(ring)
		var spot := SpotLight3D.new()
		spot.position = Vector3(0, 3.6, 0.8)
		spot.light_color = Color(SEAT_COLORS[i]).lerp(Color.WHITE, 0.6)
		spot.light_energy = 0.0
		spot.spot_angle = 26
		spot.spot_range = 6
		root.add_child(spot)
		spot.rotation_degrees = Vector3(-74, 0, 0)
		var tag := Label3D.new()
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = Vector3(0, 2.25, 0)
		tag.font = UI.display
		tag.font_size = 44
		tag.pixel_size = 0.004
		tag.outline_size = 8
		tag.outline_modulate = Color(0, 0, 0, 0.8)
		root.add_child(tag)
		pads.append({"root": root, "soldier": null, "op": -1, "tag": tag, "spot": spot, "ring": ring})

func _dock() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.glass(18, 16, UI.LINE, Color(0.03, 0.035, 0.055, 0.9)))
	p.anchor_top = 1.0
	p.anchor_right = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = 14
	p.offset_right = -14
	p.offset_top = -176
	p.offset_bottom = -12
	ui.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	p.add_child(h)
	dock_inv = _cell(h, "INVITE", 0.9)
	dock_night = _cell(h, "THE NIGHT", 1.2)
	dock_set = _cell(h, "NIGHT SETTINGS", 1.1)

func _cell(row: HBoxContainer, title: String, ratio: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = ratio
	v.add_theme_constant_override("separation", 8)
	v.add_child(UI.label(title, 10, UI.DIM, UI.mono))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	row.add_child(v)
	return body

func _clear(c: Node) -> void:
	for k in c.get_children():
		k.queue_free()

func _on_room(r: Dictionary) -> void:
	if int(r["id"]) != Game.room_id or leaving:
		return
	room = r
	var st := int(r["status"])
	var me := Rooms.my_seat(r)
	if st >= 1 and st <= 3 and me >= 0:
		Game.practice = false
		Curtain.go("res://scenes/night.tscn")
		return
	var code := int(r["private_code"])
	var seated := 0
	for i in 8:
		var s: Dictionary = r["seats"][i]
		var pad: Dictionary = pads[i]
		var n := int(r["max_players"])
		var inside := i < n
		pad["root"].visible = inside
		var gap := minf(1.7, 11.0 / maxf(1.0, n))
		pad["root"].position = Vector3((i - (n - 1) / 2.0) * gap, 0, -absf(i - (n - 1) / 2.0) * 0.18)
		if not s["empty"]:
			seated += 1
		var op := -1 if s["empty"] else _op_of(s, i)
		if op != pad["op"]:
			if pad["soldier"]:
				pad["soldier"].queue_free()
				pad["soldier"] = null
			if op >= 0:
				var so := Node3D.new()
				so.set_script(Soldier)
				pad["root"].add_child(so)
				var lk: Dictionary = Game.decode_look(s["look"], i)
				so.setup(op, int(lk["outfit"]))
				so.glow = 1.0
				so.set_look(int(lk["finish"]), [lk["pistol"], lk["long"], lk["long"], lk["long"], lk["long"], lk["long"], lk["long"], lk["long"]])
				so.set_gun(3)
				so.position.y = 0.12
				so.rotation.y = PI
				pad["soldier"] = so
			pad["op"] = op
		pad["spot"].light_energy = 9.0 if op >= 0 else 0.0
		var nm: String = "OPEN SEAT" if s["empty"] else (s["name"] if s["name"] != "" else ("BOT" if s["bot"] else "PLAYER"))
		pad["tag"].text = nm + ("\nHOST" if s["key"] == r["host"] and not s["empty"] else "")
		pad["tag"].modulate = UI.GOLD if i == me else (Color(SEAT_COLORS[i], 0.7) if s["empty"] else UI.FG)
	info.text = "ROOM %d · %s · NIGHT %d%s" % [Game.room_id, STATUS[st], int(r["match_no"]) + 1, ("  ·  CODE %06d" % code) if code > 0 else ""]
	_fill_dock(r, st, me, seated, code)

func _op_of(s: Dictionary, seat: int) -> int:
	return int(Game.decode_look(s["look"], seat)["op"])

func _fill_dock(r: Dictionary, st: int, me: int, seated: int, code: int) -> void:
	_clear(dock_inv)
	_clear(dock_night)
	_clear(dock_set)
	var host: bool = r["host"] == Net.pubkey()
	# invite
	if code > 0:
		dock_inv.add_child(UI.label("%03d-%03d" % [code / 1000, code % 1000], 30, UI.GOLD, UI.display))
		dock_inv.add_child(UI.label("share this code with friends", 11, UI.DIM))
	else:
		dock_inv.add_child(UI.label("ROOM %d · PUBLIC" % Game.room_id, 18, UI.FG, UI.display))
		dock_inv.add_child(UI.label("anyone can join from Play now", 11, UI.DIM))
	var share := UI.chip("friends", " SHARE", UI.FG, UI.LINE, func():
		DisplayServer.clipboard_set("Join my BLACKOUT room%s: playblackout.fun" % ((" — code %06d" % code) if code > 0 else "")))
	dock_inv.add_child(share)
	# the night
	var dots := HBoxContainer.new()
	dots.add_theme_constant_override("separation", 6)
	for i in int(r["max_players"]):
		var d := ColorRect.new()
		d.custom_minimum_size = Vector2(12, 12)
		d.color = UI.GOLD if not r["seats"][i]["empty"] else Color(1, 1, 1, 0.12)
		dots.add_child(d)
	var lbl := UI.label("  %d / %d seated · bots fill the rest" % [seated, int(r["max_players"])], 11, UI.DIM, UI.mono)
	dots.add_child(lbl)
	if st == 0 and int(r["stake"]) > 0:
		var due := int(r["start_slot"])
		dock_night.add_child(UI.label("STAKED · %.2f SOL · POT %.3f" % [float(r["stake"]) / 1e9, float(r["pot"]) / 1e9], 16, UI.GOLD, UI.display))
		dock_night.add_child(UI.label("starts when the timer runs out" if due > 0 else "waiting for a second staker", 12, UI.DIM))
	elif st == 0:
		var b: Button
		if host:
			b = UI.play_button("START THE NIGHT", "you're the host", func(): _send(["start", Game.room_id, int(room["max_players"])]))
		else:
			b = UI.play_button("ASK TO START", "the host starts the night", func(): _send(["ask_start", Game.room_id]))
		b.custom_minimum_size = Vector2(0, 64)
		dock_night.add_child(b)
		if "--online-test" in OS.get_cmdline_user_args() and not has_meta("asked"):
			set_meta("asked", true)
			print("LOBBY room ", Game.room_id, " host ", host)
			await get_tree().create_timer(3.0).timeout
			get_viewport().get_texture().get_image().save_png("user://lobby.png")
			print("LOBBYSHOT")
			get_tree().quit()
	else:
		dock_night.add_child(UI.label("The lights are on. This room reopens in a moment.", 13, UI.DIM))
	dock_night.add_child(dots)
	# settings
	var lvl := (int(r["cfg"]) >> 9) & 3
	var meadow := (int(r["cfg"]) >> 18) & 1
	var duos := (int(r["cfg"]) >> 16) & 1
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	dock_set.add_child(grid)
	var can := host and st == 0 and int(r["stake"]) == 0
	_setting(grid, "SEATS", str(int(r["max_players"])), can, func(): _send(["set_size", Game.room_id, 2 + (int(room["max_players"]) - 1) % 7]))
	_setting(grid, "BOTS", BOTS[lvl], can, func(): _send(["set_bots", Game.room_id, (lvl + 1) % 3]))
	_setting(grid, "MODE", "DUOS" if duos else "SOLO", can, func(): _send(["set_mode", Game.room_id, 1 - duos, meadow]))
	_setting(grid, "MAP", "MEADOW" if meadow else "YARD", can, func(): _send(["set_mode", Game.room_id, duos, 1 - meadow]))
	if not can:
		dock_set.add_child(UI.label("host decides" if int(r["stake"]) == 0 else "staked tables are fixed", 10, UI.DIM, UI.mono))

func _setting(grid: GridContainer, name: String, value: String, enabled: bool, on: Callable) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not enabled
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 40)
	for s in ["normal", "hover", "focus", "pressed", "disabled"]:
		b.add_theme_stylebox_override(s, UI.glass(10, 8))
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -10
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var n := UI.label(name, 10, UI.DIM, UI.mono)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(n)
	var v := UI.label(value, 14, UI.FG if enabled else UI.DIM, UI.semi)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	b.pressed.connect(on)
	UI.pressable(b)
	grid.add_child(b)

func _send(ix: Array) -> void:
	var r: Array = await Net.send([ix])
	if not r[0]:
		UI.toast(ui, "Didn't go through: " + str(r[1]).substr(0, 90))

func _process(dt: float) -> void:
	for p in pads:
		if p["soldier"]:
			p["soldier"].animate(dt, 0, false, true)
	var now := Time.get_ticks_msec() / 1000.0
	if not room.is_empty() and int(room["status"]) in [0, 5] and now - last_beat > 8.0 and Rooms.my_seat(room) >= 0:
		last_beat = now
		Net.fire([["heartbeat", Game.room_id]])
		var due := int(room["start_slot"])
		if int(room["status"]) == 0 and int(room["stake"]) > 0 and due > 0 and Time.get_unix_time_from_system() >= due + 1 + Rooms.my_seat(room) * 1.5:
			Net.fire([["start", Game.room_id, 0]])

func _leave() -> void:
	leaving = true
	var seat := Rooms.my_seat(room) if not room.is_empty() else -1
	if seat >= 0:
		Net.fire([["leave", Game.room_id, seat]])
	Net.core.unwatch()
	Net.watching = -1
	Game.room_id = -1
	Curtain.go("res://scenes/home.tscn")
