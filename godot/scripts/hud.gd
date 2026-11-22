## The night's HUD: alive / killed, health and armour, ammo, the clock, the kill feed, and the
## lights-on verdict at the end.
extends Control

const WEAPONS := ["VESPER", "HORNET", "MAUL", "KESTREL", "TALON", "LANCE", "BULWARK", "WHISPER"]
const COUNTDOWN := 60
const MATCH := 6000

@onready var results: PanelContainer = $Results
@onready var results_l: Label = $Results/V/Text

## the zone's three shrinks (reveal, start, end), ticks after the night goes live (web sim.ts)
const ZONES := [[222, 1111, 2000], [2000, 2666, 3555], [3555, 4000, 4888]]

var alive_n: Label
var kill_n: Label
var net_l: Label
var clock_l: Label
var zone_l: Label
var ammo_l: Label
var gun_l: Label
var pips: HBoxContainer
var hp_fill: ColorRect
var hp_n: Label
var feed_v: VBoxContainer
var compass: Control
var cross: Control
var heading := 0.0
var last_feed := -1

func _ready() -> void:
	for n in ["Top", "Clock", "Bottom", "Feed"]:
		if has_node(n):
			get_node(n).visible = false
	_top_left()
	_compass()
	_bottom()
	_cross()
	feed_v = VBoxContainer.new()
	# under the clock, clear of the minimap and the right-hand buttons
	feed_v.anchor_left = 0.5
	feed_v.anchor_right = 0.5
	feed_v.offset_left = -170
	feed_v.offset_right = 170
	feed_v.offset_top = 150
	feed_v.alignment = BoxContainer.ALIGNMENT_BEGIN
	feed_v.add_theme_constant_override("separation", 3)
	feed_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(feed_v)

func _chip_box() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(0.03, 0.035, 0.055, 0.78), UI.LINE, 10, 10))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _top_left() -> void:
	var v := VBoxContainer.new()
	v.position = Vector2(14, 10)
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var counts := _chip_box()
	v.add_child(counts)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	counts.add_child(h)
	alive_n = UI.label("8", 22, UI.FG, UI.display)
	h.add_child(alive_n)
	h.add_child(_vcenter(UI.label("ALIVE", 10, UI.DIM, UI.mono)))
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(1, 18)
	sep.color = UI.LINE
	h.add_child(_vcenter(sep))
	kill_n = UI.label("0", 22, UI.GOLD, UI.display)
	h.add_child(kill_n)
	h.add_child(_vcenter(UI.label("KILLED", 10, UI.DIM, UI.mono)))
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	v.add_child(tools)
	tools.add_child(UI.chip("map", " MAP", UI.FG, UI.LINE, func(): get_parent().toggle_map()))
	tools.add_child(UI.chip("settings", " SETTINGS", UI.FG, UI.LINE, func(): get_parent().open_settings()))
	tools.add_child(UI.chip("exit", " EXIT", UI.RED, Color(UI.RED, 0.4), func(): get_parent().exit_night()))
	net_l = UI.label("●  READY", 10, Color("#4dff9a"), UI.mono)
	var nb := _chip_box()
	nb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	nb.add_child(net_l)
	v.add_child(nb)

func _vcenter(c: Control) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c

func _compass() -> void:
	compass = Control.new()
	compass.anchor_left = 0.5
	compass.anchor_right = 0.5
	compass.offset_left = -230
	compass.offset_right = 230
	compass.offset_top = 6
	compass.offset_bottom = 44
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass.draw.connect(_draw_compass)
	add_child(compass)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color(0.03, 0.035, 0.055, 0.78), Color(UI.GOLD, 0.45), 12, 14))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.offset_left = -78
	card.offset_right = 78
	card.offset_top = 52
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 0)
	card.add_child(cv)
	clock_l = UI.label("5:00", 22, UI.GOLD, UI.display)
	clock_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(clock_l)
	zone_l = UI.label("", 9, UI.GOLD, UI.mono)
	zone_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(zone_l)

## a strip of headings like the web: ticks every 15°, letters on the cardinal points
func _draw_compass() -> void:
	var w := compass.size.x
	var mid := w / 2.0
	var deg := fposmod(rad_to_deg(heading) + 90.0, 360.0)
	compass.draw_line(Vector2(0, 22), Vector2(w, 22), Color(1, 1, 1, 0.18), 1.0)
	for k in range(-6, 7):
		var a := snappedf(deg, 15.0) + k * 15.0
		var x := mid + (a - deg) * 3.2
		if x < 0 or x > w:
			continue
		var aa := int(fposmod(a, 360.0))
		var names := {0: "N", 90: "E", 180: "S", 270: "W", 45: "NE", 135: "SE", 225: "SW", 315: "NW"}
		var fade := 1.0 - absf(x - mid) / mid
		if names.has(aa):
			var t: String = names[aa]
			var tw := UI.mono.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			compass.draw_string(UI.mono, Vector2(x - tw / 2, 15), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.9 * fade))
		else:
			var t2 := str(aa)
			var tw2 := UI.mono.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			compass.draw_string(UI.mono, Vector2(x - tw2 / 2, 14), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.55 * fade))
		compass.draw_line(Vector2(x, 18), Vector2(x, 26), Color(1, 1, 1, 0.5 * fade), 1.0)
	compass.draw_colored_polygon(PackedVector2Array([Vector2(mid - 5, 32), Vector2(mid + 5, 32), Vector2(mid, 26)]), Color.WHITE)
	var hd := str(int(deg))
	var hw := UI.mono.get_string_size(hd, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	compass.draw_string(UI.mono, Vector2(mid - hw / 2, 44), hd, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

func _bottom() -> void:
	var v := VBoxContainer.new()
	v.anchor_left = 0.5
	v.anchor_right = 0.5
	v.anchor_top = 1.0
	v.anchor_bottom = 1.0
	v.offset_left = -170
	v.offset_right = 170
	v.offset_top = -96
	v.offset_bottom = -8
	v.alignment = BoxContainer.ALIGNMENT_END
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	var card := _chip_box()
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.custom_minimum_size = Vector2(150, 0)
	v.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 3)
	card.add_child(cv)
	var top := HBoxContainer.new()
	cv.add_child(top)
	gun_l = UI.label("VESPER", 11, UI.DIM, UI.mono)
	gun_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_vcenter(gun_l))
	ammo_l = UI.label("10", 22, UI.FG, UI.display)
	top.add_child(ammo_l)
	pips = HBoxContainer.new()
	pips.add_theme_constant_override("separation", 2)
	cv.add_child(pips)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	v.add_child(bar)
	bar.add_child(_vcenter(UI.label("+", 16, UI.FG, UI.display)))
	var track := Panel.new()
	track.custom_minimum_size = Vector2(0, 12)
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.1), Color(0, 0, 0, 0), 3, 0))
	bar.add_child(track)
	hp_fill = ColorRect.new()
	hp_fill.color = Color("#eef1f6")
	hp_fill.anchor_bottom = 1.0
	hp_fill.anchor_right = 1.0
	track.add_child(hp_fill)
	hp_n = UI.label("100", 12, UI.FG, UI.mono)
	bar.add_child(_vcenter(hp_n))

func _cross() -> void:
	cross = Control.new()
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.draw.connect(func():
		var c := UI.GOLD
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			cross.draw_line(d * 6.0, d * 15.0, c, 2.0, true)
		cross.draw_circle(Vector2.ZERO, 2.2, c))
	add_child(cross)

func update(v: Dictionary) -> void:
	heading = get_parent().cam_yaw
	compass.queue_redraw()
	alive_n.text = str(int(v.get("alive_count", 0)))
	kill_n.text = str(int(v["kills"]))
	var t: int = int(v["tick"])
	var live := t - COUNTDOWN
	if live < 0:
		clock_l.text = "0:%02d" % ceili(-live / 20.0)
		zone_l.text = "DROPPING IN"
	else:
		var left := maxi(0, MATCH - live) / 20
		clock_l.text = "%d:%02d" % [left / 60, left % 60]
		zone_l.text = _zone_text(live)
	var me: Dictionary = v["me"]
	var hp := int(me["hp"])
	hp_fill.anchor_right = clampf(hp / 100.0, 0.0, 1.0)
	hp_fill.color = Color("#eef1f6") if hp > 35 else Color("#ff5d73")
	hp_n.text = str(hp)
	var w: int = int(me["weapon"])
	gun_l.text = WEAPONS[w % 8]
	var reloading := int(me["reload"]) > 0
	var mag := int(me["mag"])
	ammo_l.text = "··" if reloading else str(mag)
	if pips.get_child_count() != mini(mag, 30) or reloading:
		for c in pips.get_children():
			c.queue_free()
		for i in mini(mag, 30):
			var p := ColorRect.new()
			p.custom_minimum_size = Vector2(5, 6)
			p.color = Color(1, 0.82, 0.4, 0.9) if not reloading else Color(1, 1, 1, 0.2)
			pips.add_child(p)
	var f: Array = v.get("feed", [])
	if f.size() != last_feed:
		last_feed = f.size()
		for c in feed_v.get_children():
			c.queue_free()
		var night: Node = get_parent()
		for i in range(maxi(0, f.size() - 4), f.size()):
			var k: Vector4 = f[i]
			var row := _chip_box()
			row.size_flags_horizontal = Control.SIZE_SHRINK_END
			row.add_child(UI.label("%s  ✕  %s" % [night.seat_name(int(k.y)), night.seat_name(int(k.z))], 11, UI.FG, UI.mono))
			feed_v.add_child(row)

func set_net(text: String, ok: bool) -> void:
	net_l.text = "●  " + text
	net_l.add_theme_color_override("font_color", Color("#4dff9a") if ok else UI.RED)

func _zone_text(live: int) -> String:
	for z in ZONES:
		if live < z[1]:
			return "ZONE CLOSES IN %d:%02d" % [(z[1] - live) / 20 / 60, (z[1] - live) / 20 % 60]
		if live < z[2]:
			return "ZONE CLOSING"
	return "FINAL CIRCLE"

## the lights-on verdict, like the web's: a dim screen, the winner up top, every seat ranked
func show_results(rows: Array) -> void:
	Game.nights += 1
	Game.save()
	rows.sort_custom(func(a, b): return int(a["place"]) < int(b["place"]))
	if has_node("Touch"):
		$Touch.visible = false
	results.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.008, 0.01, 0.016, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.glass(18, 22, Color(UI.GOLD, 0.35), Color(0.035, 0.04, 0.065, 0.96)))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -300
	card.offset_right = 300
	card.offset_top = -230
	card.offset_bottom = 230
	add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	v.add_child(UI.label("THE LIGHTS ARE ON", 11, UI.GOLD, UI.mono))
	var me_row: Dictionary = {}
	for r in rows:
		if r.get("name", "") == "YOU" or (Game.practice and int(r["seat"]) == 0):
			me_row = r
	var place := int(me_row.get("place", 0))
	# the service record (web: game/career.ts)
	var c: Dictionary = Game.career
	c["nights"] = int(c["nights"]) + 1
	c["kills"] = int(c["kills"]) + int(me_row.get("kills", 0))
	if place == 1:
		c["wins"] = int(c["wins"]) + 1
	elif place > 1:
		c["deaths"] = int(c["deaths"]) + 1
	if place > 0 and (int(c["best"]) == 0 or place < int(c["best"])):
		c["best"] = place
	Game.save()
	var head := "YOU WON THE NIGHT" if place == 1 else ("YOU PLACED #%d" % place if place > 0 else "NIGHT OVER")
	v.add_child(UI.label(head, 34, UI.FG if place != 1 else UI.GOLD, UI.display))
	v.add_child(UI.label("%d kills · %d players" % [int(me_row.get("kills", 0)), rows.size()], 12, UI.DIM, UI.mono))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(list)
	for r in rows:
		var who: String = r.get("name", "YOU" if int(r["seat"]) == 0 else "BOT %d" % int(r["seat"]))
		var mine := who == "YOU"
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UI.box(Color(1, 0.82, 0.4, 0.1) if mine else Color(1, 1, 1, 0.03), Color(UI.GOLD, 0.5) if mine else Color(0, 0, 0, 0), 8, 10))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		row.add_child(h)
		var pl := int(r["place"])
		h.add_child(UI.label("#%d" % pl, 15, UI.GOLD if pl <= 3 else UI.DIM, UI.display))
		var n := UI.label(who, 14, UI.GOLD if mine else UI.FG, UI.semi)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		h.add_child(UI.label("%d KILLS" % int(r["kills"]), 11, UI.DIM, UI.mono))
		list.add_child(row)
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 8)
	v.add_child(acts)
	var home := UI.button("HOME", "ghost", 14, _on_home_pressed)
	home.custom_minimum_size = Vector2(120, 52)
	acts.add_child(home)
	if not Game.practice and Game.room_id >= 0:
		var ver := UI.button("VERIFY", "gold", 14, func(): _verify_into(v))
		ver.custom_minimum_size = Vector2(120, 52)
		acts.add_child(ver)
	var again := UI.play_button("PLAY AGAIN", "practice" if Game.practice else "back to the room", _on_again_pressed)
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.custom_minimum_size = Vector2(0, 52)
	acts.add_child(again)

func _verify_into(v: VBoxContainer) -> void:
	var l := UI.label("Checking against the revealed seed…", 12, UI.DIM, UI.mono)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var r: Array = await Net.req("verify", [Game.room_id])
	if not r[0]:
		l.text = str(r[1])
		return
	var d: Dictionary = JSON.parse_string(r[1])
	l.text = "%s  zone + opening circle re-derived from seed %s… with the program's own code" % ["✓ MATCH" if d["ok"] else "✗ MISMATCH", str(d["seed"]).substr(0, 12)]
	l.add_theme_color_override("font_color", Color("#4dff9a") if d["ok"] else UI.RED)

func _on_again_pressed() -> void:
	if Game.practice:
		get_tree().reload_current_scene()
	else:
		Curtain.go("res://scenes/room.tscn")

func _on_home_pressed() -> void:
	if not Game.practice and Game.room_id >= 0:
		Net.core.unwatch()
		Net.watching = -1
	Sfx.ambience(false)
	Curtain.go("res://scenes/home.tscn")

var hurt_rect: ColorRect
func hurt() -> void:
	if hurt_rect == null:
		hurt_rect = ColorRect.new()
		hurt_rect.color = Color(0.7, 0.02, 0.02, 0.0)
		hurt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		hurt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hurt_rect)
		move_child(hurt_rect, 0)
	hurt_rect.color.a = 0.32
	var t := hurt_rect.create_tween()
	t.tween_property(hurt_rect, "color:a", 0.0, 0.45)
