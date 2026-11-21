## How BLACKOUT works, short.
extends Control

const POINTS := [
	["Sealed positions", "Every position lives in a sealed account inside MagicBlock's TEE rollup. You only receive what your own flashlight hits."],
	["20 ticks a second, on-chain", "Each night runs at 20 ticks a second inside a MagicBlock Private Ephemeral Rollup. No game server."],
	["Provably fair", "VRF picks the loot and the zone. After the night, the lights come on and anyone can replay and verify it."],
	["Same rules everywhere", "This app runs the program's own Rust rules: your practice nights and the chain can't disagree."],
	["Free to play", "Free nights are gasless: a session key on this phone signs your moves. Staked nights need a wallet."],
]

func _ready() -> void:
	var v := Screen.frame(self, "HOW IT WORKS")
	var list := Screen.scroll(v)
	for p in POINTS:
		var card := PanelContainer.new()
		var cv := VBoxContainer.new()
		card.add_child(cv)
		cv.add_child(UI.label(p[0], 17, UI.GOLD, UI.display))
		var body := UI.label(p[1], 14, Color("#b9c1d6"))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(body)
		list.add_child(card)
