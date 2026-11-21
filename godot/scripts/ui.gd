## BLACKOUT's look for native screens: colours, fonts and small builders, so every menu matches.
extends Node

const BG := Color("#05060a")
const CARD := Color("#0e1119")
const LINE := Color("#222838")
const FG := Color("#eef1f6")
const DIM := Color("#8a93a8")
const GOLD := Color("#ffd166")
const RED := Color("#ff5d73")
const VIOLET := Color("#c77dff")

var display: Font = load("res://assets/fonts/ChakraPetch-Bold.ttf")
var semi: Font = load("res://assets/fonts/ChakraPetch-SemiBold.ttf")
var body: Font = load("res://assets/fonts/ChakraPetch-Regular.ttf")
var mono: Font = load("res://assets/fonts/JetBrainsMono.ttf")
var theme := Theme.new()

func _ready() -> void:
	theme.default_font = body
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", FG)
	for kind in ["normal", "hover", "pressed", "disabled", "focus"]:
		theme.set_stylebox(kind, "Button", box(CARD if kind != "pressed" else Color("#171b27"), LINE, 12))
	theme.set_color("font_color", "Button", FG)
	theme.set_color("font_pressed_color", "Button", GOLD)
	theme.set_font("font", "Button", semi)
	theme.set_stylebox("normal", "LineEdit", box(Color("#0a0c13"), LINE, 12))
	theme.set_stylebox("focus", "LineEdit", box(Color("#0a0c13"), GOLD, 12))
	theme.set_font("font", "LineEdit", mono)
	theme.set_stylebox("panel", "PanelContainer", box(CARD, LINE, 16))
	theme.set_stylebox("background", "ProgressBar", box(Color(1, 1, 1, 0.1), Color(0, 0, 0, 0), 4))
	theme.set_stylebox("fill", "ProgressBar", box(Color("#eef1f6"), Color(0, 0, 0, 0), 4))
	get_tree().root.theme = theme

func box(bg: Color, border: Color, radius := 12, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1 if border.a > 0 else 0)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	s.anti_aliasing = true
	return s

func label(text: String, size := 16, color := FG, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	return l

## kind: "primary" (gold), "gold" (outlined), "ghost", "danger"
func button(text: String, kind := "ghost", size := 15, on_press := Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	var bg := CARD
	var edge := LINE
	var fg := FG
	match kind:
		"primary":
			bg = GOLD
			edge = GOLD
			fg = Color("#141006")
		"gold":
			edge = Color(GOLD, 0.55)
			fg = GOLD
		"danger":
			edge = Color(RED, 0.5)
			fg = RED
	for st in ["normal", "hover", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, box(bg, edge, 14, 18))
	b.add_theme_stylebox_override("pressed", box(bg.lightened(0.12) if kind == "primary" else Color("#1a1f2d"), GOLD, 14, 18))
	for c in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_font_override("font", display if kind == "primary" else semi)
	if on_press.is_valid():
		b.pressed.connect(func():
			if Settings.haptics: Input.vibrate_handheld(10)
			on_press.call())
	# instant feedback: shrink a touch while pressed
	b.button_down.connect(func(): b.pivot_offset = b.size / 2; b.scale = Vector2(0.97, 0.97))
	b.button_up.connect(func(): b.scale = Vector2.ONE)
	return b

func toast(parent: Node, text: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color("#1c2130"), LINE, 12, 16))
	p.add_child(label(text, 14))
	p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	p.position.y -= 70
	parent.add_child(p)
	p.reset_size()
	p.position.x = (parent.get_viewport().get_visible_rect().size.x - p.size.x) / 2.0
	p.position.y = parent.get_viewport().get_visible_rect().size.y - 90
	var t := p.create_tween()
	t.tween_interval(3.0)
	t.tween_property(p, "modulate:a", 0.0, 0.4)
	t.tween_callback(p.queue_free)
