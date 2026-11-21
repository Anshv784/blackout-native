## Who you are on this phone: callsign, operator, the room you're in. Saved in user://profile.json.
extends Node

const NAMES_A := ["COLD", "PALE", "QUIET", "HOLLOW", "GREY", "STILL", "ASH", "LOW"]
const NAMES_B := ["VIPER", "FOX", "LYNX", "RAVEN", "WOLF", "HARE", "BAT", "OWL"]

var callsign := ""
var operator := 0
var outfit := 0
var emote := 3
var map_choice := 0
var bots := 0
var room_id := -1
var room_code := 0
var practice := false
var story_seen := false
var nights := 0 # nights played on this phone (for the level badge)

const PATH := "user://profile.json"

func _ready() -> void:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if typeof(d) == TYPE_DICTIONARY:
			callsign = d.get("callsign", "")
			operator = int(d.get("operator", 0))
			emote = int(d.get("emote", 3))
			story_seen = bool(d.get("story_seen", false))
			nights = int(d.get("nights", 0))
	if callsign == "":
		callsign = NAMES_A.pick_random() + NAMES_B.pick_random()
		save()

func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"callsign": callsign, "operator": operator, "emote": emote, "story_seen": story_seen, "nights": nights}))

## the three look bytes the program stores with your seat (same packing as the web's encodeLook)
func look_bytes() -> PackedByteArray:
	var b13 := 0xc0 | ((operator & 7) << 3) | (outfit & 7)
	var b14 := ((emote & 7) << 2)
	return PackedByteArray([b13, b14, 0])
