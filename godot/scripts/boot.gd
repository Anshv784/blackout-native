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
]

var phase := 0.0
var bar: ProgressBar
var tip: Label
var logo: Control
var held := []
var started := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#020203")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	logo = Control.new()
	logo.set_anchors_preset(Control.PRESET_CENTER)
	logo.draw.connect(_draw_logo)
	add_child(logo)
	var word := UI.label("BLACKOUT", 46, UI.FG, UI.display)
	word.set_anchors_preset(Control.PRESET_CENTER)
	word.offset_left = -200
	word.offset_right = 200
	word.offset_top = 70
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.modulate.a = 0
	add_child(word)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(word, "modulate:a", 1.0, 0.6)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left = -220
	bar.offset_right = 220
	bar.offset_top = -64
	bar.offset_bottom = -58
	bar.add_theme_stylebox_override("fill", UI.box(UI.GOLD, Color(0, 0, 0, 0), 3, 0))
	bar.modulate.a = 0
	add_child(bar)
	tip = UI.label(TIPS.pick_random(), 13, UI.DIM, UI.mono)
	tip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	tip.offset_left = -400
	tip.offset_right = 400
	tip.offset_top = -46
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.modulate.a = 0
	add_child(tip)
	var t2 := create_tween()
	t2.tween_interval(1.2)
	t2.tween_property(bar, "modulate:a", 1.0, 0.3)
	t2.parallel().tween_property(tip, "modulate:a", 1.0, 0.3)
	t2.tween_callback(_start_loading)

func _start_loading() -> void:
	for p in PRELOAD:
		ResourceLoader.load_threaded_request(p)
	started = true

func _process(dt: float) -> void:
	phase += dt
	logo.queue_redraw()
	if not started:
		return
	var got := 0.0
	for p in PRELOAD:
		var prog := []
		var st := ResourceLoader.load_threaded_get_status(p, prog)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			got += 1.0
		elif st == ResourceLoader.THREAD_LOAD_IN_PROGRESS and prog.size() > 0:
			got += float(prog[0])
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			got += 1.0
	bar.value = got / PRELOAD.size() * 100.0
	if got >= PRELOAD.size() - 0.001:
		started = false
		# keep them in memory so later scenes load instantly
		for p in PRELOAD:
			if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
				held.append(ResourceLoader.load_threaded_get(p))
		Anims.get_library(1.0)
		Preloaded.keep = held
		var next := "res://scenes/home.tscn" if Game.story_seen else "res://scenes/story.tscn"
		if "--practice-test" in (OS.get_cmdline_user_args() + OS.get_cmdline_args()):
			Game.practice = true
			next = "res://scenes/night.tscn"
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.35)
		tw.tween_callback(func(): get_tree().change_scene_to_file(next))

## the lens: a gold ring around a glowing core, and the beam reaching out
func _draw_logo() -> void:
	var k := clampf(phase / 0.8, 0.0, 1.0)
	var c := Vector2.ZERO + Vector2(0, -20)
	var r := 46.0
	var beam := PackedVector2Array([c + Vector2(r * 0.9, -10), c + Vector2(r * 0.9 + 150 * k, -50 * k), c + Vector2(r * 0.9 + 150 * k, 60 * k), c + Vector2(r * 0.9, 12)])
	logo.draw_colored_polygon(beam, Color(1, 0.82, 0.4, 0.18 * k))
	logo.draw_arc(c, r, 0, TAU, 72, Color(UI.GOLD, k), 16.0, true)
	var flick := 0.85 + 0.15 * sin(phase * 9.0)
	logo.draw_circle(c, r * 0.42 * k, Color(1, 0.93, 0.78, flick * k))
