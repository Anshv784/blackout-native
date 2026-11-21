## The story, before your first night (and from Home → Story): Dusk's voice over a cinematic in the
## real Yard and Meadow. Same script and recordings as the web intro. Skippable.
extends Node3D

const Soldier := preload("res://scripts/soldier.gd")
const Yard := preload("res://scripts/yard.gd")

## [at, to, kind, text, sub, voice]
const LINES := [
	[0.4, 3.2, "card", "03:12", "THE GRID FAILS", ""],
	[6.6, 9.4, "name", "DUSK", "the one telling this", ""],
	[13.4, 16.2, "name", "NYX", "the hunter", ""],
	[22.2, 25.0, "name", "WRAITH", "the loud one", ""],
	[33.4, 36.4, "card", "THE MEADOW", "NO WALLS · ONLY GRASS", ""],
	[41.7, 44.3, "name", "VEX", "the quiet one", ""],
	[3.6, 7.29, "say", "Eight of us woke up in the Yard. No lights. One way out.", "", "01"],
	[9.6, 15.48, "say", "My first mistake was the torch. A light lets you see... and lets everyone see you.", "", "02"],
	[15.4, 20.07, "say", "Nyx had already learned that. Anything his light touched was his.", "", "03"],
	[19.9, 23.36, "say", "So I stayed in the dark. And it passed me by.", "", "04"],
	[23.2, 24.94, "say", "Wraith never learned.", "", "05"],
	[25.2, 27.18, "say", "Every shot is a flare.", "", "06"],
	[27.4, 29.1, "say", "Nyx didn't miss.", "", "07"],
	[29.8, 33.49, "say", "Above us, the Warden sees everything. It tells no one.", "", "08"],
	[33.7, 39.72, "say", "The circle didn't care about walls. It pushed the last of us out of the Yard... into the Meadow.", "", "09"],
	[40.2, 42.69, "say", "Out here, the grass is the only cover.", "", "10"],
	[42.4, 44.33, "say", "Gloom kept his torch on.", "", "11"],
	[44.3, 47.2, "say", "Vex didn't need a light. Or a sound.", "", "12"],
	[46.95, 48.93, "say", "So I answered with a grenade.", "", "13"],
	[49.0, 52.04, "say", "And took his bow. Silent. No flash.", "", "14"],
	[51.9, 54.94, "say", "The Warden drew the last circle around the bridge.", "", "15"],
	[55.3, 58.58, "say", "Nyx was still out there... still trusting his light.", "", "16"],
	[59.4, 60.63, "say", "One bolt.", "", "17"],
	[62.0, 66.76, "say", "No flash. No sound. Eight walked in... one walks out.", "", "18"],
]
const END := 69.5

## camera shots: [from, to, map, cam_from, cam_to, look_from, look_to] (map tiles, y up)
const SHOTS := [
	[0.0, 6.6, 0, Vector3(24, 26, 44), Vector3(24, 14, 34), Vector3(24, 0, 22), Vector3(22, 0, 21)],
	[6.6, 13.4, 0, Vector3(24.5, 1.6, 24.5), Vector3(23.2, 1.5, 23.2), Vector3(21.5, 1.2, 21.5), Vector3(21.5, 1.3, 21.5)],
	[13.4, 19.9, 0, Vector3(28.5, 0.9, 17.5), Vector3(27.5, 1.2, 16.5), Vector3(25.5, 1.3, 14.5), Vector3(25.5, 1.3, 14.5)],
	[19.9, 23.2, 0, Vector3(19.5, 0.8, 23.5), Vector3(19.8, 0.9, 23.2), Vector3(21.5, 0.8, 21.5), Vector3(23.5, 1.0, 18.5)],
	[23.2, 29.8, 0, Vector3(30, 2.2, 26), Vector3(31, 2.0, 25), Vector3(33.5, 1.2, 22.5), Vector3(33.5, 0.6, 22.5)],
	[29.8, 33.6, 0, Vector3(24, 40, 26), Vector3(24, 44, 25), Vector3(24, 0, 24), Vector3(24, 0, 24)],
	[33.6, 41.7, 1, Vector3(8, 3.0, 40), Vector3(18, 2.6, 34), Vector3(24, 0.5, 24), Vector3(24, 0.5, 24)],
	[41.7, 49.0, 1, Vector3(26, 0.7, 29), Vector3(25.2, 0.8, 28.2), Vector3(23, 0.4, 24.5), Vector3(23.3, 0.9, 23.5)],
	[49.0, 55.3, 1, Vector3(27, 1.4, 21), Vector3(26, 1.6, 20), Vector3(23.5, 1.1, 23.5), Vector3(23.5, 1.2, 23.5)],
	[55.3, 62.0, 1, Vector3(36, 1.3, 16), Vector3(34.5, 1.2, 15), Vector3(31, 1.2, 12), Vector3(31, 0.6, 12)],
	[62.0, END, 1, Vector3(24, 1.6, 27), Vector3(24, 9, 33), Vector3(23.5, 1.2, 23.5), Vector3(23.5, 0.8, 21)],
]

var t := -0.3
var yard: Node3D
var cam: Camera3D
var actors := {}
var shown := {}
var voice := AudioStreamPlayer.new()
var sub_l: Label
var card_l: Label
var card_sub: Label
var title: Label
var map_now := -1
var done := false

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#020203")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#1a2240")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.fog_enabled = true
	e.fog_light_color = Color("#020203")
	e.fog_density = 0.05
	env.environment = e
	add_child(env)
	yard = Node3D.new()
	yard.set_script(Yard)
	add_child(yard)
	cam = Camera3D.new()
	cam.fov = 48
	add_child(cam)
	add_child(voice)
	# the cast: Dusk (you), Nyx, Wraith, Gloom, Vex
	for a in [["dusk", 0], ["nyx", 2], ["wraith", 1], ["gloom", 3], ["vex", 4]]:
		var s := Node3D.new()
		s.set_script(Soldier)
		add_child(s)
		s.setup(a[1])
		s.set_gun(4 if a[0] == "nyx" else 3)
		s.visible = false
		actors[a[0]] = s
	_ui()
	Sfx.ambience(true)

func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	sub_l = UI.label("", 20, Color("#eef1f6"), UI.body)
	sub_l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sub_l.offset_top = -96
	sub_l.offset_bottom = -36
	sub_l.offset_left = 120
	sub_l.offset_right = -120
	sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_l.add_theme_color_override("font_shadow_color", Color.BLACK)
	sub_l.add_theme_constant_override("shadow_offset_y", 2)
	ui.add_child(sub_l)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -300
	box.offset_right = 300
	box.offset_top = -60
	box.offset_bottom = 60
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(box)
	card_l = UI.label("", 56, UI.FG, UI.display)
	card_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(card_l)
	card_sub = UI.label("", 14, UI.GOLD, UI.mono)
	card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(card_sub)
	title = UI.label("BLACKOUT", 84, UI.FG, UI.display)
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.offset_left = -400
	title.offset_right = 400
	title.offset_top = -60
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate.a = 0
	ui.add_child(title)
	var skip := UI.button("SKIP  ›", "ghost", 13, _finish)
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.position = Vector2(-120, 14)
	ui.add_child(skip)

func _process(dt: float) -> void:
	if done:
		return
	t += dt
	_camera()
	_cast()
	_lines()
	if t >= END:
		_finish()
	if "--shot" in OS.get_cmdline_user_args():
		for at in [8.0, 15.0, 26.0, 37.0, 45.0, 66.0]:
			if t >= at and not shown.has("shot%d" % at):
				shown["shot%d" % at] = true
				get_viewport().get_texture().get_image().save_png("user://story_%d.png" % int(at))
				print("STORYSHOT ", at)
				if at == 66.0: get_tree().quit()

func _shot() -> Array:
	for s in SHOTS:
		if t >= s[0] and t < s[1]:
			return s
	return SHOTS[-1]

func _camera() -> void:
	var s := _shot()
	if int(s[2]) != map_now:
		map_now = int(s[2])
		yard.map_id = map_now
		yard.build()
	var k := smoothstep(float(s[0]), float(s[1]), t)
	var look := (s[5] as Vector3).lerp(s[6], k)
	var want := (s[3] as Vector3).lerp(s[4], k)
	cam.position = _clear(look + Vector3(0, 0.3, 0), want)
	cam.look_at(look)
	yard.light_near(cam.position)

func _place(name: String, x: float, z: float, face: float, show := true) -> Node3D:
	var a: Node3D = actors[name]
	a.position = Vector3(x, 0, z)
	a.rotation.y = -face - PI / 2.0
	a.visible = show
	return a

func _cast() -> void:
	for a in actors.values():
		a.visible = false
	var dt := get_process_delta_time()
	if t >= 6.6 and t < 13.4:
		var d := _place("dusk", 21.5, 21.5, PI * 0.25)
		d.animate(dt, 0, false, true)
		_torch(d, t > 9.6)
	elif t >= 13.4 and t < 19.9:
		var n := _place("nyx", 25.5, 14.5, PI * 0.5 + sin(t * 0.9) * 0.8)
		n.animate(dt, 0, false, true)
		_torch(n, true)
	elif t >= 19.9 and t < 23.2:
		var d := _place("dusk", 21.5, 21.5, PI * 1.2)
		d.animate(dt, 1, false, true)
		_torch(d, false)
		var n := _place("nyx", 23.5 + (t - 19.9) * 0.4, 18.0, PI * 0.5)
		n.animate(dt, 0, false, true)
		_torch(n, true)
	elif t >= 23.2 and t < 29.8:
		var w := _place("wraith", 33.5, 22.5, PI * 0.9)
		w.animate(dt, 0, false, t < 27.4)
		if t > 25.2 and t < 27.3 and fmod(t, 0.33) < dt * 1.5:
			Sfx.shot(3, 4.0)
			_burst(w.position + Vector3(0, 1.3, 0))
		if t >= 27.4 and not shown.has("wraith_hit"):
			shown["wraith_hit"] = true
			Sfx.shot(4, 8.0)
	elif t >= 41.7 and t < 49.0:
		var v := _place("vex", 23.0, 24.5, PI * 1.8)
		v.animate(dt, 2, false, true)
		var g := _place("gloom", 26.0 + (t - 41.7) * 0.15, 21.0, PI * 0.8)
		g.animate(dt, 0, false, t < 47.6)
		_torch(g, t < 47.6)
		if t >= 47.4 and not shown.has("nade"):
			shown["nade"] = true
			Sfx.play("hit_bass1", 1.0)
			_burst(g.position + Vector3(0, 0.8, 0), 14.0)
	elif t >= 49.0 and t < 55.3:
		var d := _place("dusk", 23.5, 23.5, PI * 1.6)
		d.set_gun(7)
		d.animate(dt, 1, false, true)
		_torch(d, false)
	elif t >= 55.3 and t < 62.0:
		var n := _place("nyx", 31.0, 12.0, PI * 0.7 + sin(t) * 0.5)
		n.animate(dt, 0, false, t < 59.6)
		_torch(n, t < 59.6)
		if t >= 59.4 and not shown.has("bolt"):
			shown["bolt"] = true
			Sfx.play("dry_fire", 0.8, 0.6)
	elif t >= 62.0:
		var d := _place("dusk", 23.5, 23.5 - (t - 62.0) * 0.45, PI * 1.5)
		d.animate(dt, 0, false, true)
		_torch(d, false)
		title.modulate.a = clampf((t - 64.5) / 2.0, 0.0, 1.0)

## a soldier's torch (a spot light on them, made once)
func _torch(a: Node3D, on: bool) -> void:
	var l: SpotLight3D = a.get_node_or_null("Torch")
	if l == null:
		l = SpotLight3D.new()
		l.name = "Torch"
		l.position = Vector3(0.2, 1.4, -0.2)
		l.light_energy = 6.0
		l.spot_range = 14.0
		l.spot_angle = 24.0
		l.light_color = Color(0.92, 0.95, 1.0)
		a.add_child(l)
	l.visible = on

func _burst(p: Vector3, energy := 8.0) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = Color("#ffcf7a")
	l.omni_range = 9.0
	l.light_energy = energy
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.18)
	tw.tween_callback(l.queue_free)

func _lines() -> void:
	var say := ""
	var card := ["", ""]
	for L in LINES:
		if t >= L[0] and t < L[1]:
			if L[2] == "say":
				say = L[3]
			else:
				card = [L[3], L[4]]
		if L[2] == "say" and t >= L[0] and not shown.has(L[5]):
			shown[L[5]] = true
			voice.stream = load("res://assets/story/%s.mp3" % L[5])
			voice.play()
	sub_l.text = say
	card_l.text = card[0]
	card_sub.text = card[1]

func _finish() -> void:
	if done:
		return
	done = true
	voice.stop()
	Game.story_seen = true
	Game.save()
	get_tree().change_scene_to_file("res://scenes/home.tscn")

## keep the camera out of walls: walk from the subject towards the wanted spot, stop before a wall
func _clear(from: Vector3, to: Vector3) -> Vector3:
	var d := to - from
	var steps := int(d.length() / 0.12) + 1
	for i in range(1, steps + 1):
		var p := from + d * (float(i) / steps)
		if p.y < 2.8 and BlackoutMap.is_wall(map_now, int(floor(p.x)), int(floor(p.z))):
			return from + d * maxf(0.0, float(i - 2) / steps)
	return to
