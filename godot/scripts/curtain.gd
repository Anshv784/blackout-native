## A curtain over scene changes: the exact launch image stays on top while the next scene builds,
## then fades once that scene has drawn its first frame. So you never see black between screens.
extends CanvasLayer

var rect: TextureRect
var bg: ColorRect

func _ready() -> void:
	layer = 100
	bg = ColorRect.new()
	bg.color = Color("#020203")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	rect = TextureRect.new()
	rect.texture = load("res://assets/splash.png")
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	visible = false

## close the curtain, change scene behind it, open it after the new scene's first frames
func go(path: String) -> void:
	visible = true
	bg.modulate.a = 1.0
	rect.modulate.a = 1.0
	await get_tree().process_frame
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var t := create_tween().set_parallel()
	t.tween_property(bg, "modulate:a", 0.0, 0.45)
	t.tween_property(rect, "modulate:a", 0.0, 0.3)
	await t.finished
	visible = false
