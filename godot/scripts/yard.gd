## The level, built from the program's own map table (BlackoutMap, Rust): one draw call for all
## walls (MultiMesh), a floor, the lamp posts and the night's fog. Mobile-friendly by design.
extends Node3D

@export var map_id := 0

const WALL_H := 1.25

func _ready() -> void:
	build()

func build() -> void:
	for c in get_children():
		c.queue_free()
	var w := BlackoutMap.width()
	var h := BlackoutMap.height()

	# floor
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, h)
	floor.mesh = pm
	floor.position = Vector3(w / 2.0, 0, h / 2.0)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#1b1d22") if map_id == 0 else Color("#1a2116")
	fm.roughness = 0.9
	floor.material_override = fm
	add_child(floor)

	# walls: every tile one instance, heights vary a little for the skyline
	var tiles: Array = BlackoutMap.wall_tiles(map_id)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 1)
	mm.mesh = box
	mm.instance_count = tiles.size()
	for i in tiles.size():
		var t: Vector2i = tiles[i]
		var edge := t.x == 0 or t.y == 0 or t.x == w - 1 or t.y == h - 1
		var hh := 2.6 if edge else WALL_H + float((t.x * 73 + t.y * 151) % 4) * 0.35
		var xf := Transform3D(Basis.from_scale(Vector3(1, hh, 1)), Vector3(t.x + 0.5, hh / 2.0, t.y + 0.5))
		mm.set_instance_transform(i, xf)
		var tone := 0.16 + float((t.x * 31 + t.y * 17) % 5) * 0.02
		mm.set_instance_color(i, Color(tone, tone * 1.02, tone * 1.08))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var wm := StandardMaterial3D.new()
	wm.vertex_color_use_as_albedo = true
	wm.roughness = 0.85
	mmi.material_override = wm
	add_child(mmi)

	# lamp posts: dim pools of light (few lights: phones pay per light)
	for l in BlackoutMap.lamps(map_id):
		var post := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.08
		cm.height = 4.0
		post.mesh = cm
		post.position = Vector3(l.x + 0.5, 2.0, l.y + 0.5)
		add_child(post)
		var light := OmniLight3D.new()
		light.position = Vector3(l.x + 0.5, 3.9, l.y + 0.5)
		light.light_color = Color("#ffcf8a")
		light.light_energy = 1.4
		light.omni_range = 6.5
		light.omni_attenuation = 1.6
		add_child(light)
