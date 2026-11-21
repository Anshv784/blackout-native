## The lobby: who's seated, the host's controls (seats, bots, map, start), the room code for
## private rooms. Keeps your seat alive with a heartbeat; when the night starts it hands over to
## the night scene, online.
extends Control

const STATUS := ["LOBBY", "SEEDING", "COUNTDOWN", "LIVE", "ENDED", "LIGHTS ON"]
const BOTS := ["NORMAL", "EASY", "HARD"]

var room: Dictionary = {}
var seats_box: HBoxContainer
var title: Label
var info: Label
var controls: HBoxContainer
var start_b: Button
var last_beat := 0.0
var leaving := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 18
	v.offset_right = -18
	v.offset_top = 12
	v.offset_bottom = -12
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	head.add_child(UI.button("← LEAVE", "danger", 12, _leave))
	title = UI.label("ROOM %d" % Game.room_id, 22, UI.FG, UI.display)
	head.add_child(title)
	info = UI.label("", 12, UI.DIM, UI.mono)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(info)
	seats_box = HBoxContainer.new()
	seats_box.add_theme_constant_override("separation", 8)
	seats_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(seats_box)
	controls = HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	v.add_child(controls)
	Net.room_changed.connect(_on_room)
	Net.watch_room_for(Game.room_id)
	var r: Array = await Net.req("rooms", [Game.room_id])
	if r[0] and r[1].size() > 0:
		_on_room(r[1][0])

func _on_room(r: Dictionary) -> void:
	if int(r["id"]) != Game.room_id or leaving:
		return
	room = r
	var st := int(r["status"])
	print("room event status ", st, " tick ", r["tick"])
	var me := Rooms.my_seat(r)
	if st >= 1 and st <= 3 and me >= 0:
		Game.practice = false
		get_tree().change_scene_to_file("res://scenes/night.tscn")
		return
	var code := int(r["private_code"])
	info.text = "%s · NIGHT %d%s" % [STATUS[st], int(r["match_no"]) + 1, ("  ·  CODE %06d" % code) if code > 0 else ""]
	for c in seats_box.get_children():
		c.queue_free()
	for i in int(r["max_players"]):
		var s: Dictionary = r["seats"][i]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mine := i == me
		card.add_theme_stylebox_override("panel", UI.box(Color("#121624") if not s["empty"] else UI.CARD, UI.GOLD if mine else UI.LINE, 14))
		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(cv)
		var nm: String = "OPEN SEAT" if s["empty"] else (s["name"] if s["name"] != "" else "PLAYER")
		cv.add_child(UI.label("SEAT %d" % (i + 1), 9, UI.DIM, UI.mono))
		cv.add_child(UI.label(nm, 15, UI.GOLD if mine else (UI.DIM if s["empty"] else UI.FG), UI.display))
		if s["key"] == r["host"] and not s["empty"]:
			cv.add_child(UI.label("HOST", 9, UI.VIOLET, UI.mono))
		seats_box.add_child(card)
	for c in controls.get_children():
		c.queue_free()
	var host: bool = r["host"] == Net.pubkey()
	if st == 0 and int(r["stake"]) > 0:
		var due := int(r["start_slot"])
		controls.add_child(UI.label("STAKED TABLE · %.2f SOL · pot %.3f SOL · %s" % [float(r["stake"]) / 1e9, float(r["pot"]) / 1e9, "starts when the timer runs out" if due > 0 else "waiting for a second staker"], 13, UI.GOLD, UI.mono))
	elif st == 0:
		if host:
			controls.add_child(UI.button("SEATS −", "ghost", 12, func(): _send(["set_size", Game.room_id, maxi(2, int(room["max_players"]) - 1)])))
			controls.add_child(UI.button("SEATS +", "ghost", 12, func(): _send(["set_size", Game.room_id, mini(8, int(room["max_players"]) + 1)])))
			var lvl := (int(r["cfg"]) >> 9) & 3
			controls.add_child(UI.button("BOTS " + BOTS[lvl], "ghost", 12, func(): _send(["set_bots", Game.room_id, (lvl + 1) % 3])))
			var meadow := (int(r["cfg"]) >> 18) & 1
			controls.add_child(UI.button("MAP " + ("MEADOW" if meadow else "YARD"), "ghost", 12, func(): _send(["set_mode", Game.room_id, (int(room["cfg"]) >> 16) & 1, 1 - meadow])))
			start_b = UI.button("START THE NIGHT", "primary", 18, func(): _send(["start", Game.room_id, int(room["max_players"])]))
		else:
			start_b = UI.button("ASK HOST TO START", "gold", 15, func(): _send(["ask_start", Game.room_id]))
		if "--online-test" in OS.get_cmdline_user_args() and not get_meta("asked", false):
			set_meta("asked", true)
			get_viewport().get_texture().get_image().save_png("user://lobby.png")
			print("LOBBY room ", Game.room_id, " host ", host, " seats ", int(r["max_players"]))
			start_b.pressed.emit()
		start_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		start_b.custom_minimum_size = Vector2(0, 56)
		controls.add_child(start_b)
	elif st >= 4:
		controls.add_child(UI.label("The lights are on. This room reopens in a moment.", 13, UI.DIM))

func _send(ix: Array) -> void:
	var r: Array = await Net.send([ix])
	print("send ", ix[0], " -> ", r)
	if not r[0]:
		UI.toast(self, "Didn't go through: " + str(r[1]).substr(0, 90))

func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if not room.is_empty() and int(room["status"]) in [0, 5] and now - last_beat > 8.0 and Rooms.my_seat(room) >= 0:
		last_beat = now
		Net.fire([["heartbeat", Game.room_id]])
		# a staked table has no host: seated players start it once its timer is up (staggered)
		var due := int(room["start_slot"])
		if int(room["status"]) == 0 and int(room["stake"]) > 0 and due > 0 and Time.get_unix_time_from_system() >= due + 1 + Rooms.my_seat(room) * 1.5:
			Net.fire([["start", Game.room_id, 0]])

func _leave() -> void:
	leaving = true
	var seat := Rooms.my_seat(room) if not room.is_empty() else -1
	if seat >= 0:
		Net.fire([["leave", Game.room_id, seat]])
	Net.core.unwatch()
	Game.room_id = -1
	get_tree().change_scene_to_file("res://scenes/home.tscn")
