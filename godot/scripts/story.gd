## The story, before your first night (and from Home → Story): the web's own cinematic (recorded
## from the web game) with Dusk's voice and the subtitles on top, timed to the video. Skippable.
extends Control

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
const END := 68.5

var video: VideoStreamPlayer
var voice := AudioStreamPlayer.new()
var sub_l: Label
var card_l: Label
var card_sub: Label
var title: Label
var shown := {}
var done := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	var bg := ColorRect.new()
	bg.color = Color("#020203")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	video = VideoStreamPlayer.new()
	video.stream = load("res://assets/video/story.ogv")
	video.expand = true
	video.set_anchors_preset(Control.PRESET_FULL_RECT)
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(video)
	video.finished.connect(_finish)
	add_child(voice)
	_ui()
	Sfx.ambience(true)
	video.play()

func _ui() -> void:
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color(0, 0, 0, 0)
	add_child(shade)
	sub_l = UI.label("", 22, Color("#eef1f6"), UI.body)
	sub_l.anchor_top = 1.0
	sub_l.anchor_bottom = 1.0
	sub_l.anchor_right = 1.0
	sub_l.offset_top = -104
	sub_l.offset_bottom = -34
	sub_l.offset_left = 140
	sub_l.offset_right = -140
	sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_l.add_theme_color_override("font_shadow_color", Color.BLACK)
	sub_l.add_theme_constant_override("shadow_offset_y", 2)
	sub_l.add_theme_constant_override("shadow_outline_size", 6)
	add_child(sub_l)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -360
	box.offset_right = 360
	box.offset_top = -70
	box.offset_bottom = 70
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	card_l = UI.label("", 64, UI.FG, UI.display)
	card_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	card_l.add_theme_constant_override("shadow_outline_size", 10)
	box.add_child(card_l)
	card_sub = UI.label("", 16, UI.GOLD, UI.mono)
	card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(card_sub)
	title = UI.label("", 0)
	add_child(title)
	var end_mark := UI.wordmark(84)
	end_mark.set_anchors_preset(Control.PRESET_CENTER)
	end_mark.offset_left = -260
	end_mark.offset_top = -50
	end_mark.modulate.a = 0
	end_mark.name = "EndMark"
	add_child(end_mark)
	var skip := UI.chip("", "SKIP  ›", UI.FG, UI.LINE, _finish)
	skip.add_theme_font_size_override("font_size", 15)
	skip.custom_minimum_size = Vector2(110, 44)
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -134
	skip.offset_right = -24
	skip.offset_top = 18
	add_child(skip)

func _process(_dt: float) -> void:
	if done:
		return
	var t := video.stream_position
	var say := ""
	var card := ["", ""]
	for L in LINES:
		if t >= L[0] and t < L[1]:
			if L[2] == "say":
				say = L[3]
			else:
				card = [L[3], L[4]]
		if L[2] == "say" and t >= L[0] and t < L[1] and not shown.has(L[5]):
			shown[L[5]] = true
			voice.stream = load("res://assets/story/%s.mp3" % L[5])
			voice.play()
	sub_l.text = say
	card_l.text = card[0]
	card_sub.text = card[1]
	$EndMark.modulate.a = clampf((t - 64.5) / 2.0, 0.0, 1.0)
	if t >= END:
		_finish()

func _finish() -> void:
	if done:
		return
	done = true
	voice.stop()
	Game.story_seen = true
	Game.save()
	Curtain.go("res://scenes/home.tscn")
