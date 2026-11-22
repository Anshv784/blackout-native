## Player settings, saved on the device (user://settings.json): look sensitivity, haptics, and the
## touch button layout (same model as the web editor: x, y as screen fractions, size, hidden).
extends Node

var sens := 36.0
var haptics := true
var invert_y := false
var opacity := 0.9
var scale := 1.0
var stick := 1.0
var volume := 0.8
## id -> {x, y, s, hide}
var spots := {}

const PATH := "user://settings.json"

func _ready() -> void:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	sens = d.get("sens", sens)
	haptics = d.get("haptics", haptics)
	opacity = d.get("opacity", opacity)
	scale = d.get("scale", scale)
	stick = d.get("stick", stick)
	invert_y = d.get("invert_y", invert_y)
	volume = d.get("volume", volume)
	(func(): Sfx.volume = volume).call_deferred()
	spots = d.get("spots", {})

func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"sens": sens, "haptics": haptics, "opacity": opacity, "scale": scale, "stick": stick, "spots": spots, "invert_y": invert_y, "volume": volume}))

func reset_layout() -> void:
	spots = {}
	opacity = 0.9
	scale = 1.0
	stick = 1.0
	save()
