## The staked leaderboard, read from the chain (board3 on devnet).
extends Control

func _ready() -> void:
	var v := Screen.frame(self, "LEADERBOARD")
	v.add_child(UI.label("STAKED NIGHTS ONLY · HUMANS ONLY · SETTLED ON SOLANA (DEVNET)", 10, UI.DIM, UI.mono))
	var list := Screen.scroll(v)
	var loading := UI.label("Loading…", 14, UI.DIM)
	list.add_child(loading)
	var r: Array = await Net.req("board", [])
	loading.queue_free()
	if not r[0]:
		list.add_child(UI.label("Couldn't load the board: " + str(r[1]).substr(0, 80), 13, UI.RED))
		return
	if r[1].is_empty():
		list.add_child(UI.label("Nobody on the board yet. Win a staked night to be first.", 14, UI.DIM))
	var i := 0
	for e in r[1]:
		i += 1
		var row := PanelContainer.new()
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		row.add_child(h)
		h.add_child(UI.label("%2d" % i, 16, UI.GOLD if i <= 3 else UI.DIM, UI.display))
		var nm: String = e["name"] if e["name"] != "" else (e["key"].substr(0, 4) + "…" + e["key"].substr(e["key"].length() - 4))
		var n := UI.label(nm, 15, UI.FG, UI.semi)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		h.add_child(UI.label("%dW · %dK · %d nights · %.3f SOL" % [e["wins"], e["kills"], e["games"], float(e["earned"]) / 1e9], 13, UI.DIM, UI.mono))
		list.add_child(row)
