## The night's HUD: alive / killed, health and armour, ammo, the clock, the kill feed, and the
## lights-on verdict at the end.
extends Control

const WEAPONS := ["VESPER", "HORNET", "MAUL", "KESTREL", "TALON", "LANCE", "BULWARK", "WHISPER"]
const COUNTDOWN := 60
const MATCH := 6000

@onready var alive_l: Label = $Top/Alive
@onready var kills_l: Label = $Top/Kills
@onready var clock_l: Label = $Clock
@onready var hp_bar: ProgressBar = $Bottom/Hp
@onready var ammo_l: Label = $Bottom/Ammo
@onready var feed_l: Label = $Feed
@onready var results: PanelContainer = $Results
@onready var results_l: Label = $Results/V/Text

func update(v: Dictionary) -> void:
	alive_l.text = "%d ALIVE" % int(v.get("alive_count", 0))
	kills_l.text = "%d KILLED" % int(v["kills"])
	var t: int = int(v["tick"])
	if t < COUNTDOWN:
		clock_l.text = "DROP IN %d" % ceili((COUNTDOWN - t) / 20.0)
	else:
		var left := maxi(0, MATCH - (t - COUNTDOWN)) / 20
		clock_l.text = "%d:%02d" % [left / 60, left % 60]
	var me: Dictionary = v["me"]
	hp_bar.value = int(me["hp"])
	var w: int = int(me["weapon"])
	ammo_l.text = "%s  %s" % [WEAPONS[w % 8], "RELOADING" if int(me["reload"]) > 0 else str(int(me["mag"]))]
	var lines := []
	var f: Array = v.get("feed", [])
	for i in range(maxi(0, f.size() - 3), f.size()):
		var k: Vector4 = f[i]
		var night: Node = get_parent()
		lines.append("%s ✕ %s" % [night.seat_name(int(k.y)), night.seat_name(int(k.z))])
	feed_l.text = "\n".join(lines)

func show_results(rows: Array) -> void:
	rows.sort_custom(func(a, b): return int(a["place"]) < int(b["place"]))
	var out := []
	for r in rows:
		var who: String = r.get("name", "YOU" if int(r["seat"]) == 0 else "BOT %d" % int(r["seat"]))
		out.append("#%d   %s   %d kills" % [int(r["place"]), who, int(r["kills"])])
	results_l.text = "LIGHTS ON\n\n" + "\n".join(out)
	results.visible = true
	if not Game.practice and Game.room_id >= 0 and not results.has_meta("verify"):
		results.set_meta("verify", true)
		var vb := UI.button("VERIFY THE NIGHT", "gold", 14, _verify)
		$Results/V.add_child(vb)
		$Results/V.move_child(vb, 1)

func _verify() -> void:
	results_l.text += "\n\nChecking against the revealed seed…"
	var r: Array = await Net.req("verify", [Game.room_id])
	if not r[0]:
		results_l.text += "\n" + str(r[1])
		return
	var d: Dictionary = JSON.parse_string(r[1])
	results_l.text += "\n%s Zone and opening circle re-derived from seed %s…  with the program's own code" % ["✓ MATCH." if d["ok"] else "✗ MISMATCH.", str(d["seed"]).substr(0, 12)]

func _on_again_pressed() -> void:
	if Game.practice:
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file("res://scenes/room.tscn")

func _on_home_pressed() -> void:
	if not Game.practice and Game.room_id >= 0:
		Net.core.unwatch()
	get_tree().change_scene_to_file("res://scenes/home.tscn")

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
