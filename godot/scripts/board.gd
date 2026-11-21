## The staked leaderboard, read from the chain (board3 on devnet), laid out like the web's
## (app/src/ui/Board.tsx) for a phone held sideways: the podium and the board's numbers on the
## left, the full table on the right, and where you stand along the bottom.
extends Control

const MEDAL := [Color("#ffd166"), Color("#cfd8e6"), Color("#d98c5f")]
const ADJ := ["SILENT", "HOLLOW", "NIGHT", "STATIC", "LOW", "COLD", "PALE", "DARK", "QUIET", "BLIND", "ASH", "IRON", "GREY", "LAST", "GHOST", "DEEP"]
const NOUN := ["FOX", "MOTH", "OWL", "LYNX", "CROW", "VIPER", "WOLF", "HARE", "RAVEN", "BAT", "HOUND", "ADDER", "SHRIKE", "JACKAL", "MANTIS", "SHADE"]

var left: VBoxContainer
var table: VBoxContainer
var foot: HBoxContainer

## the web's aliasFor: a stable callsign from a key (FNV-1a)
static func alias_for(key: String) -> String:
	var h := 2166136261
	for c in key.to_utf8_buffer():
		h = ((h ^ c) * 16777619) & 0xffffffff
	return "%s %s" % [ADJ[h % ADJ.size()], NOUN[(h >> 8) % NOUN.size()]]

static func short(k: String) -> String:
	return k.substr(0, 4) + "…" + k.substr(k.length() - 4)

func _ready() -> void:
	var v := Screen.frame(self, "LEADERBOARD", "STAKED NIGHTS ONLY · HUMANS ONLY · SETTLED ON SOLANA (DEVNET)")
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)
	left = VBoxContainer.new()
	left.custom_minimum_size = Vector2(560, 0)
	left.add_theme_constant_override("separation", 14)
	row.add_child(left)
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	right.add_child(rv)
	rv.add_child(_head_row())
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(sc)
	table = VBoxContainer.new()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.add_theme_constant_override("separation", 4)
	sc.add_child(table)
	foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	v.add_child(foot)
	var loading := UI.label("Reading the board from Solana…", 14, UI.DIM)
	table.add_child(loading)
	_load()

func _load() -> void:
	var r: Array = await Net.req("board", [])
	if not is_inside_tree():
		return
	for c in table.get_children():
		c.queue_free()
	if not r[0]:
		table.add_child(UI.label("Couldn't reach Solana devnet. Try again in a moment.", 14, UI.RED))
		return
	var rows: Array = r[1]
	var mine := {Net.pubkey(): true}
	if Wallet.address != "":
		mine[Wallet.address] = true
	_left(rows, mine)
	var my_idx := -1
	for i in rows.size():
		var e: Dictionary = rows[i]
		if mine.has(e["key"]):
			my_idx = i
		table.add_child(_row(i, e, mine.has(e["key"])))
	if rows.is_empty():
		var l := UI.label("Nobody on the board yet. Win a staked night to take #1, and the pot.", 14, UI.DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		table.add_child(l)
	_foot(rows, my_idx)

func _name(e: Dictionary) -> String:
	return e["name"] if String(e["name"]) != "" else alias_for(e["key"])

# ------------------------------------------------------------------ left: numbers + podium

func _left(rows: Array, mine: Dictionary) -> void:
	var won := 0.0
	var nights := 0
	for e in rows:
		won += float(e["earned"]) / 1e9
		nights += int(e["games"])
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 10)
	left.add_child(stats)
	for s in [[str(rows.size()) if rows.size() > 0 else "—", "STAKERS RANKED"], ["%.2f" % won if won > 0 else "—", "SOL WON"], [str(nights) if nights > 0 else "—", "SEATS PLAYED"]]:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pv := VBoxContainer.new()
		pv.add_theme_constant_override("separation", 0)
		p.add_child(pv)
		pv.add_child(UI.label(s[0], 26, UI.FG, UI.display))
		pv.add_child(UI.label(s[1], 10, UI.DIM, UI.mono))
		stats.add_child(p)
	# only winners stand on the podium
	var podium := rows.filter(func(e): return int(e["wins"]) > 0 or int(e["earned"]) > 0).slice(0, 3)
	var pod := HBoxContainer.new()
	pod.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pod.alignment = BoxContainer.ALIGNMENT_CENTER
	pod.add_theme_constant_override("separation", 10)
	left.add_child(pod)
	for i in [1, 0, 2]:
		pod.add_child(_pod(i, podium[i] if i < podium.size() else {}, i < podium.size() and mine.has(podium[i]["key"])))
	if podium.is_empty():
		var t := UI.label("The throne is empty. The first winner takes #1, and the pot.", 13, UI.DIM)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		left.add_child(t)

func _pod(i: int, e: Dictionary, me: bool) -> Control:
	var col: Color = MEDAL[i]
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_SHRINK_END
	p.custom_minimum_size = Vector2(0, [250, 210, 190][i])
	var sb := UI.glass(16, 12, Color(col, 0.7 if not e.is_empty() else 0.2), Color(0.03, 0.035, 0.055, 0.9))
	sb.set_border_width_all(2 if i == 0 else 1)
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var crest := Control.new()
	crest.custom_minimum_size = Vector2(0, 64 if i == 0 else 54)
	var dim := e.is_empty()
	crest.draw.connect(func():
		var c := Vector2(crest.size.x / 2, crest.size.y / 2)
		var r := crest.size.y * 0.42
		var cc := Color(col, 0.35) if dim else col
		# a medal: a shield-ish hexagon with the rank inside
		var pts := PackedVector2Array()
		for k in 6:
			var a := -PI / 2 + k * TAU / 6
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		crest.draw_colored_polygon(pts, Color(cc, 0.16))
		pts.append(pts[0])
		crest.draw_polyline(pts, cc, 2.5, true)
		var t: String = ["I", "II", "III"][i]
		var fs := 24 if i == 0 else 20
		var w := UI.display.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		crest.draw_string(UI.display, c + Vector2(-w / 2, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, cc))
	v.add_child(crest)
	var nm := UI.label("?" if dim else _name(e), 16 if i == 0 else 14, UI.FG if not dim else UI.DIM, UI.display)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	v.add_child(nm)
	var k := UI.label("unclaimed" if dim else short(e["key"]), 10, UI.DIM, UI.mono)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(k)
	if not dim:
		var st := UI.label("%d %s · %.2f SOL" % [int(e["wins"]), "win" if int(e["wins"]) == 1 else "wins", float(e["earned"]) / 1e9], 12, col, UI.mono)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(st)
	if me:
		var y := UI.label("YOU", 11, Color("#141006"), UI.display)
		y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		y.add_theme_stylebox_override("normal", UI.box(UI.GOLD, Color(0, 0, 0, 0), 4, 2))
		v.add_child(y)
	return p

# ------------------------------------------------------------------ right: the table

const COLS := [["#", 44], ["SURVIVOR", -1], ["WINS", 64], ["SOL WON", 90], ["KILLS", 64], ["NIGHTS", 70], ["WIN RATE", 130]]

func _cell(text: String, w: int, size: int, color: Color, font: Font, align := HORIZONTAL_ALIGNMENT_RIGHT) -> Label:
	var l := UI.label(text, size, color, font)
	if w > 0:
		l.custom_minimum_size = Vector2(w, 0)
	else:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		align = HORIZONTAL_ALIGNMENT_LEFT
	l.horizontal_alignment = align
	l.clip_text = true
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

func _head_row() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_child(h)
	for c in COLS:
		h.add_child(_cell(c[0], c[1], 10, UI.DIM, UI.mono, HORIZONTAL_ALIGNMENT_LEFT if c[0] == "#" else HORIZONTAL_ALIGNMENT_RIGHT))
	return pad

func _row(i: int, e: Dictionary, me: bool) -> Control:
	var p := PanelContainer.new()
	var bg := Color(1, 0.82, 0.4, 0.1) if me else (Color(1, 1, 1, 0.035) if i % 2 == 0 else Color(1, 1, 1, 0.015))
	p.add_theme_stylebox_override("panel", UI.box(bg, Color(UI.GOLD, 0.6) if me else Color(0, 0, 0, 0), 10, 10))
	p.custom_minimum_size = Vector2(0, 52)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	h.add_child(_cell(str(i + 1), 44, 18, MEDAL[i] if i < 3 else UI.DIM, UI.display, HORIZONTAL_ALIGNMENT_LEFT))
	var nv := VBoxContainer.new()
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nv.add_theme_constant_override("separation", -2)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var nm := UI.label(_name(e), 15, UI.FG, UI.semi)
	top.add_child(nm)
	if me:
		top.add_child(UI.label("YOU", 10, UI.GOLD, UI.mono))
	nv.add_child(top)
	nv.add_child(UI.label(short(e["key"]), 10, UI.DIM, UI.mono))
	h.add_child(nv)
	var games := int(e["games"])
	var rate := roundi(100.0 * int(e["wins"]) / games) if games > 0 else 0
	h.add_child(_cell(str(int(e["wins"])), 64, 15, UI.FG, UI.display))
	h.add_child(_cell("%.2f" % (float(e["earned"]) / 1e9), 90, 15, UI.GOLD, UI.display))
	h.add_child(_cell(str(int(e["kills"])), 64, 14, UI.FG, UI.mono))
	h.add_child(_cell(str(games), 70, 14, UI.FG, UI.mono))
	var rc := HBoxContainer.new()
	rc.custom_minimum_size = Vector2(130, 0)
	rc.add_theme_constant_override("separation", 8)
	var track := Panel.new()
	track.custom_minimum_size = Vector2(70, 6)
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.1), Color(0, 0, 0, 0), 3, 0))
	var fill := Panel.new()
	fill.add_theme_stylebox_override("panel", UI.box(UI.GOLD, Color(0, 0, 0, 0), 3, 0))
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(rate / 100.0, 0.0, 1.0)
	track.add_child(fill)
	rc.add_child(track)
	rc.add_child(_cell("%d%%" % rate, 50, 12, UI.DIM, UI.mono))
	h.add_child(rc)
	return p

# ------------------------------------------------------------------ foot: where you stand

func _foot(rows: Array, my_idx: int) -> void:
	var t := UI.label("", 14, UI.FG, UI.body)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if my_idx < 0:
		t.text = ("You're not on the board yet. Win a staked night to get on it." if rows.size() > 0 else "Be the first.")
	else:
		t.text = "You're #%d of %d." % [my_idx + 1, rows.size()]
	foot.add_child(t)
	var b := UI.button("PLAY A STAKED NIGHT" if my_idx < 0 else "CLIMB HIGHER", "primary", 15, func():
		Curtain.go("res://scenes/stakes.tscn" if my_idx < 0 else "res://scenes/home.tscn"))
	b.custom_minimum_size = Vector2(260, 50)
	foot.add_child(b)
