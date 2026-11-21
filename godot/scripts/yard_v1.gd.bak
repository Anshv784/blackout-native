## The level, built from the program's own map table (BlackoutMap, Rust): one draw call for all
## walls (MultiMesh), a floor, the lamp posts and the night's fog. Mobile-friendly by design.
extends Node3D

@export var map_id := 0
## every lamp's light; only the few nearest the camera are switched on (phones pay per light)
var lamp_lights: Array[OmniLight3D] = []
const LIT_LAMPS := 3

## call every frame with where you are: keeps the nearest lamps lit, the rest dark (their pools
## on the ground still glow, so the map reads the same)
func light_near(p: Vector3) -> void:
	if lamp_lights.is_empty():
		return
	var by := lamp_lights.duplicate()
	by.sort_custom(func(a, b): return a.position.distance_squared_to(p) < b.position.distance_squared_to(p))
	for i in by.size():
		by[i].visible = i < LIT_LAMPS

const WALL_H := 1.25

func _ready() -> void:
	# the scene that owns the yard calls build() once it knows the map
	pass

func build() -> void:
	lamp_lights.clear()
	for c in get_children():
		c.queue_free()
	var w := BlackoutMap.width()
	var h := BlackoutMap.height()

	# floor and walls in 8x8-tile chunks: phones light each object with only a few lights, so
	# small chunks let every part of the map pick up its nearest lamps
	var fm := _floor_material(w, h)
	var wm := StandardMaterial3D.new()
	wm.vertex_color_use_as_albedo = true
	wm.roughness = 0.8
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 1)
	var tiles: Array = BlackoutMap.wall_tiles(map_id)
	const C := 8
	for cy in range(0, h, C):
		for cx in range(0, w, C):
			var floor := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(C, C)
			floor.mesh = pm
			floor.position = Vector3(cx + C / 2.0, 0, cy + C / 2.0)
			floor.material_override = fm
			add_child(floor)
			var mine := tiles.filter(func(t): return t.x >= cx and t.x < cx + C and t.y >= cy and t.y < cy + C)
			if mine.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = box
			mm.instance_count = mine.size()
			for i in mine.size():
				var t: Vector2i = mine[i]
				var edge := t.x == 0 or t.y == 0 or t.x == w - 1 or t.y == h - 1
				var hh := 2.6 if edge else WALL_H + float((t.x * 73 + t.y * 151) % 4) * 0.35
				if map_id == 1 and not edge:
					hh = 1.05 + float((t.x * 31 + t.y * 7) % 3) * 0.18
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, hh, 1)), Vector3(t.x + 0.5, hh / 2.0, t.y + 0.5)))
				mm.set_instance_color(i, _wall_color(t, edge))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = wm
			add_child(mmi)

	if map_id == 1:
		_grass(w, h)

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
		light.omni_range = 7.5
		light.omni_attenuation = 1.3
		light.light_energy = 2.2
		# a soft pool on the ground, drawn not lit (free on a phone)
		var pool := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(9, 9)
		pool.mesh = q
		pool.material_override = _pool_material()
		pool.position = Vector3(l.x + 0.5, 0.02, l.y + 0.5)
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pool)
		add_child(light)
		lamp_lights.append(light)
		var head := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.32
		head.mesh = sm
		var hm := StandardMaterial3D.new()
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.albedo_color = Color("#ffe3b0")
		head.material_override = hm
		head.position = Vector3(l.x + 0.5, 4.0, l.y + 0.5)
		add_child(head)

## shipping containers (the Yard) or hedges and sheds (the Meadow), in blocks so neighbouring
## tiles read as one object; the outer wall is plain concrete
const CONTAINERS := [Color("#7a2e22"), Color("#1f4e5a"), Color("#2b3a67"), Color("#6b5a24"), Color("#3a3d44")]
const MEADOW := [Color("#22361a"), Color("#2a4220"), Color("#1d2e17"), Color("#263a1c")]
func _wall_color(t: Vector2i, edge: bool) -> Color:
	if edge:
		return Color("#3a3c42")
	var pal: Array = MEADOW if map_id == 1 else CONTAINERS
	var k := (t.x / 3 * 7 + t.y / 2 * 13) % pal.size()
	var c: Color = pal[k]
	var shade := 0.85 + float((t.x * 31 + t.y * 17) % 4) * 0.06
	return Color(c.r * shade, c.g * shade, c.b * shade)

var _pool: ShaderMaterial
func _pool_material() -> ShaderMaterial:
	if _pool == null:
		_pool = ShaderMaterial.new()
		_pool.shader = load("res://scripts/pool.gdshader")
	return _pool

func _floor_material(w: int, h: int) -> StandardMaterial3D:
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#3a3c42") if map_id == 0 else Color("#2c3624")
	fm.roughness = 0.92
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.06
	nt.noise = fn
	fm.albedo_texture = nt
	fm.uv1_scale = Vector3(2, 2, 1)
	return fm

## the Meadow's grass: one MultiMesh of crossed blades over open tiles (cheap on a phone)
func _grass(w: int, h: int) -> void:
	var blade := QuadMesh.new()
	blade.size = Vector2(0.5, 0.55)
	blade.center_offset = Vector3(0, 0.27, 0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/grass.gdshader")
	blade.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade
	var spots: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in h:
		for x in w:
			if BlackoutMap.is_wall(1, x, y):
				continue
			for k in 2:
				var p := Vector3(x + rng.randf(), 0, y + rng.randf())
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
				spots.append(Transform3D(b, p))
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		var g := rng.randf_range(0.7, 1.15)
		mm.set_instance_color(i, Color(0.55 * g, 0.75 * g, 0.4 * g))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
