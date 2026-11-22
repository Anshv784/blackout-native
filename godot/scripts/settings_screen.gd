## Settings: look sensitivity, vibration, and the button layout editor.
extends Control

func _ready() -> void:
	var v := Screen.frame(self, "SETTINGS")
	var list := Screen.scroll(v)
	var edit := UI.button("EDIT BUTTON LAYOUT  ·  move, resize or hide every button", "gold", 15, func(): Curtain.go("res://scenes/layout_editor.tscn"))
	edit.custom_minimum_size = Vector2(0, 58)
	list.add_child(edit)
	list.add_child(_slider("Look sensitivity", Settings.sens, 8, 120, 1, func(x): Settings.sens = x; Settings.save()))
	list.add_child(_slider("Sound volume", Settings.volume * 100.0, 0, 100, 5, func(x):
		Settings.volume = x / 100.0
		Sfx.volume = Settings.volume
		Settings.save()))
	list.add_child(_toggle("Vibration (hits and buttons)", Settings.haptics, func(on): Settings.haptics = on; Settings.save()))
	list.add_child(_toggle("Invert vertical look", Settings.invert_y, func(on): Settings.invert_y = on; Settings.save()))
	list.add_child(UI.label("Session key (this phone): " + Net.pubkey(), 11, UI.DIM, UI.mono))
	list.add_child(UI.label("Network: Solana devnet · MagicBlock devnet TEE", 11, UI.DIM, UI.mono))

func _slider(name: String, value: float, lo: float, hi: float, step: float, on: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := UI.label(name, 15)
	l.custom_minimum_size = Vector2(200, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(0, 40)
	var n := UI.label(str(int(value)), 14, UI.GOLD, UI.mono)
	n.custom_minimum_size = Vector2(50, 0)
	s.value_changed.connect(func(x): n.text = str(int(x)); on.call(x))
	row.add_child(s)
	row.add_child(n)
	return row

func _toggle(name: String, on: bool, cb: Callable) -> Control:
	var c := CheckButton.new()
	c.text = name
	c.button_pressed = on
	c.add_theme_font_size_override("font_size", 15)
	c.toggled.connect(cb)
	return c
