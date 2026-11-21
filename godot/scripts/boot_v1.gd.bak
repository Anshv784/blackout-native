## Opening: the BLACKOUT lens mark lights up, then the loading screen preloads everything a night
## needs (operators, animations, guns, sounds) so nothing stutters later. First launch goes to the
## story, after that straight to the lobby.
extends Control

const PRELOAD := [
	"res://assets/models/chars/anims.glb",
	"res://assets/models/chars/heraklios.glb", "res://assets/models/chars/arissa.glb", "res://assets/models/chars/ganfaul.glb",
	"res://assets/models/chars/maria.glb", "res://assets/models/chars/medea.glb", "res://assets/models/chars/vampire.glb",
	"res://assets/models/guns/pistol.glb", "res://assets/models/guns/smg.glb", "res://assets/models/guns/shotgun.glb",
	"res://assets/models/guns/rifle.glb", "res://assets/models/guns/sniper.glb", "res://assets/models/guns/lmg.glb",
	"res://assets/models/guns/crossbow.glb",
	"res://assets/sfx/shot_9mm.mp3", "res://assets/sfx/shot_308.mp3", "res://assets/sfx/shot_20g.mp3",
	"res://scenes/home.tscn", "res://scenes/night.tscn", "res://scenes/story.tscn",
]
const TIPS := [
	"A light lets you see, and lets everyone see you.",
	"Every shot is a flare. Fire only when it counts.",
	"Crouch to move silently. Go prone and you're almost invisible.",
	"The Warden sees everything. It tells no one.",
	"Footsteps and gunfire show up on your screen as pings. Listen.",
	"Crouch to move silently. Prone and you're almost invisible.",
	"In the Meadow, the grass is the only cover.",
	"Every night is provably fair: VRF picks the loot and the zone.",
]

var phase := 0.0
var bar: ProgressBar
var tip: Label
var logo: Control
var held := []
var started := false
var bgv: VideoStreamPlayer
var glow: Control
var pct: Label
var tip_t := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func(): size = get_viewport_rect().size)
	var bg := ColorRect.new()
	bg.color = Color("#020203")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# a still from the web's cinematic from the very first frame (the launch splash has it too)
	var photo := TextureRect.new()
	photo.texture = load("res://assets/loading_bg.jpg")
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.set_anchors_preset(Control.PRESET_FULL_RECT)
	photo.modulate = Color(0.42, 0.42, 0.46)
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(photo)
	# then the cinematic itself, fading in over the still
	if not "--splash-shot" in OS.get_cmdline_user_args():
		bgv = VideoStreamPlayer.new()
		bgv.stream = load("res://assets/video/lobby_loop.ogv")
		bgv.expand = true
		bgv.loop = true
		bgv.set_anchors_preset(Control.PRESET_FULL_RECT)
		bgv.modulate = Color(0.42, 0.42, 0.46, 0.0)
		bgv.stretch_mode = 2 if false else bgv.stretch_mode
		bgv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bgv)
		bgv.play()
		create_tween().tween_property(bgv, "modulate:a", 1.0, 1.2).set_delay(0.25)
	if true:
		var vig := TextureRect.new()
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.008, 0.008, 0.012, 0.0), Color(0.008, 0.008, 0.012, 0.92)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.45)
		gt.fill_to = Vector2(1.05, 1.0)
		vig.texture = gt
		vig.stretch_mode = TextureRect.STRETCH_SCALE
		vig.set_anchors_preset(Control.PRESET_FULL_RECT)
		vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(vig)
	# everything centred in one column: the lens, the word, the bar, a tip
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	center.add_child(col)
	logo = Control.new()
	logo.custom_minimum_size = Vector2(0, 0)
	logo.draw.connect(_draw_logo)
	var word := UI.wordmark(76)
	word.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(word)
	# the glow lives behind the lens-O of the wordmark
	glow = Control.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.draw.connect(_draw_glow)
	word.get_child(1).add_child(glow)
	var tag := UI.label("NOBODY CAN SEE YOU", 13, UI.GOLD, UI.mono)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(tag)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	col.add_child(gap)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(440, 5)
	bar.add_theme_stylebox_override("fill", UI.box(UI.GOLD, Color(0, 0, 0, 0), 3, 0))
	bar.add_theme_stylebox_override("background", UI.box(Color(1, 1, 1, 0.08), Color(0, 0, 0, 0), 3, 0))
	bar.modulate.a = 0
	col.add_child(bar)
	pct = UI.label("0%", 13, UI.GOLD, UI.mono)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pct.modulate.a = 0
	col.add_child(pct)
	tip = UI.label(TIPS.pick_random(), 15, Color("#c9d0e0"), UI.body)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.modulate.a = 0
	col.add_child(tip)
	var kick := UI.label("●  THE WARDEN IS WATCHING", 11, UI.DIM, UI.mono)
	kick.anchor_top = 1.0
	kick.anchor_bottom = 1.0
	kick.anchor_right = 1.0
	kick.offset_top = -40
	kick.offset_left = 24
	kick.offset_right = -24
	kick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(kick)
	if "--splash-shot" in OS.get_cmdline_user_args():
		phase = 99.0
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://assets/splash.png")
		print("SPLASH saved")
		get_tree().quit()
		return
	var t2 := create_tween()
	t2.tween_interval(0.15)
	t2.tween_property(bar, "modulate:a", 1.0, 0.3)
	t2.parallel().tween_property(tip, "modulate:a", 1.0, 0.3)
	t2.parallel().tween_property(pct, "modulate:a", 1.0, 0.3)
	t2.tween_callback(_start_loading)

var next_i := 0
func _start_loading() -> void:
	started = true

func _process(dt: float) -> void:
	phase += dt
	if glow: glow.queue_redraw()
	if pct:
		pct.text = "%d%%" % int(bar.value)
	tip_t += dt
	if tip_t > 2.6 and tip:
		tip_t = 0.0
		var tw := create_tween()
		tw.tween_property(tip, "modulate:a", 0.0, 0.2)
		tw.tween_callback(func(): tip.text = TIPS[(TIPS.find(tip.text) + 1) % TIPS.size()])
		tw.tween_property(tip, "modulate:a", 1.0, 0.25)
	if not started:
		return
	# one resource per frame, in order: the bar moves and nothing waits on a background thread
	if next_i < PRELOAD.size():
		held.append(load(PRELOAD[next_i]))
		next_i += 1
		bar.value = float(next_i) / (PRELOAD.size() + 1) * 100.0
		return
	started = false
	Anims.get_library(1.0)
	bar.value = 100.0
	Preloaded.keep = held
	var next := "res://scenes/home.tscn" if Game.story_seen else "res://scenes/story.tscn"
	if "--practice-test" in (OS.get_cmdline_user_args() + OS.get_cmdline_args()):
		Game.practice = true
		next = "res://scenes/night.tscn"
	# the bar and tip step aside, then the curtain (this same picture) carries us into the next scene
	var tw := create_tween().set_parallel()
	tw.tween_property(bar, "modulate:a", 0.0, 0.2)
	tw.tween_property(tip, "modulate:a", 0.0, 0.2)
	tw.tween_property(pct, "modulate:a", 0.0, 0.2)
	await tw.finished
	Curtain.go(next)

## the lens: a gold ring around a glowing core, and the beam reaching out
func _draw_logo() -> void:
	# the torch catching: two quick stutters, then a steady glow that breathes
	var flick := 1.0
	if phase < 0.9:
		flick = 0.35 if (phase > 0.18 and phase < 0.26) or (phase > 0.42 and phase < 0.47) else 1.0
	else:
		flick = 0.9 + 0.1 * sin(phase * 3.0)
	var c := Vector2(58, 65) # lens + beam centred over the word
	var r := 46.0
	var beam := PackedVector2Array([c + Vector2(r * 0.9, -10), c + Vector2(r * 0.9 + 150, -50), c + Vector2(r * 0.9 + 150, 60), c + Vector2(r * 0.9, 12)])
	logo.draw_colored_polygon(beam, Color(1, 0.82, 0.4, 0.18 * flick))
	logo.draw_arc(c, r, 0, TAU, 72, UI.GOLD, 16.0, true)
	logo.draw_circle(c, r * 0.42, Color(1, 0.93, 0.78, flick))

## a warm halo behind the lens, flickering on like a torch then breathing
func _draw_glow() -> void:
	var flick := 1.0
	if phase < 0.9:
		flick = 0.35 if (phase > 0.18 and phase < 0.26) or (phase > 0.42 and phase < 0.47) else 1.0
	else:
		flick = 0.85 + 0.15 * sin(phase * 3.0)
	var c := Vector2(76 * 0.41, 76 * 0.62)
	for i in 18:
		var r := 20.0 + i * 3.6
		glow.draw_circle(c, r, Color(1, 0.82, 0.4, 0.018 * flick))
