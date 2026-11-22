## The level, built exactly like the web's (scene/Arena.tsx, scene/Meadow.tsx): the same wall boxes
## (exported from the web's wallBoxes), the same painted textures (rendered from the web's own
## canvas code into assets/tex), the same heights, roofs and outlines. Mobile-friendly: shared
## materials per look, lamps that only light near you, light pools drawn instead of lit.
extends Node3D

@export var map_id := 0
var lamp_lights: Array[OmniLight3D] = []
const LIT_LAMPS := 3
const CONTAINER_ROOF := Color("#3a3f4a")
const BUILDING_ROOF := Color("#2b2e35")
const OTHER_ROOF := Color("#4a4f5a")

var data: Dictionary = {}
## every wall with its box, for fading the ones between the camera and you (like the web)
var walls: Array = [] # [MeshInstance3D, AABB, kind]
var _mats := {}
var _box: ArrayMesh

func _ready() -> void:
	pass

func light_near(p: Vector3) -> void:
	if lamp_lights.is_empty():
		return
	var by := lamp_lights.duplicate()
	by.sort_custom(func(a, b): return a.position.distance_squared_to(p) < b.position.distance_squared_to(p))
	for i in by.size():
		by[i].visible = i < LIT_LAMPS

func build() -> void:
	lamp_lights.clear()
	walls.clear()
	for c in get_children():
		c.queue_free()
	var f := FileAccess.open("res://assets/maps/map%d.json" % map_id, FileAccess.READ)
	data = JSON.parse_string(f.get_as_text())
	_box = _unit_box()
	_floor()
	var edges := PackedVector3Array()
	for b in data["boxes"]:
		_wall(b, edges)
	_outline(edges)
	_lamps()
	if map_id == 1:
		_meadow_extras()

# ---------------------------------------------------------------- floor

func _floor() -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(48, 48)
	m.mesh = pm
	m.position = Vector3(24, 0, 24)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/tex/%s.png" % ("floor_meadow" if map_id == 1 else "floor_yard"))
	mat.roughness = 0.88
	mat.metallic = 0.05
	m.material_override = mat
	add_child(m)
	var under := MeshInstance3D.new()
	var big := PlaneMesh.new()
	big.size = Vector2(200, 200)
	under.mesh = big
	under.position = Vector3(24, -0.01, 24)
	var um := StandardMaterial3D.new()
	um.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	um.albedo_color = Color("#020203")
	under.material_override = um
	add_child(under)

# ---------------------------------------------------------------- walls

## a unit box with two surfaces, like the web: 0 = the four walls (each face UV 0..1), 1 = the roof
func _unit_box() -> ArrayMesh:
	var st := SurfaceTool.new()
	var am := ArrayMesh.new()
	var faces := [
		[Vector3(0.5, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
		[Vector3(-0.5, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 0, 0.5), Vector3(1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 0, -0.5), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	]
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for fc in faces:
		var c: Vector3 = fc[0]
		var u: Vector3 = fc[1]
		var v: Vector3 = fc[2]
		var n := c.normalized()
		var p := [c - u * 0.5, c + u * 0.5, c + u * 0.5 + v, c - u * 0.5 + v]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(uv[k])
			st.add_vertex(p[k])
	st.commit(am)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := [Vector3(-0.5, 1, -0.5), Vector3(0.5, 1, -0.5), Vector3(0.5, 1, 0.5), Vector3(-0.5, 1, 0.5)]
	var tuv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.UP)
		st.set_uv(tuv[k])
		st.add_vertex(top[k])
	st.commit(am)
	return am

func _tex_for(b: Dictionary) -> String:
	var tone := int(b["tone"])
	match b["kind"]:
		"container": return "container%d" % tone
		"border": return "border"
		"building": return ("wood" if map_id == 1 else "building%d" % tone)
		"fence": return "fence"
		"crates": return "crate"
		"hedge", "tree": return "leaf"
		"rock": return "concrete%d" % tone
	return "concrete%d" % tone

func _wall(b: Dictionary, edges: PackedVector3Array) -> void:
	var kind: String = b["kind"]
	var x := float(b["x"])
	var y := float(b["y"])
	var w := float(b["w"])
	var h := float(b["h"])
	var height := float(b["height"])
	if map_id == 1 and kind in ["tree", "rock", "hedge"]:
		_meadow_cover(b)
		return
	if kind == "water":
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _box
	mi.position = Vector3(x + w / 2.0, 0, y + h / 2.0)
	mi.scale = Vector3(w, height, h)
	var per := 1.0 if kind == "fence" else (0.8 if kind == "crates" else 2.0)
	var rep := Vector2(maxf(1.0, maxf(w, h) / per), 1.4 if kind == "fence" else 1.0)
	mi.set_surface_override_material(0, _side_mat(_tex_for(b), kind, rep))
	mi.set_surface_override_material(1, _roof_mat(kind, _tex_for(b), rep))
	add_child(mi)
	if kind != "border":
		walls.append([mi, AABB(Vector3(x + 0.05, 0, y + 0.05), Vector3(w - 0.1, height, h - 0.1)), kind])
	if kind != "fence":
		var yy := height + 0.002
		var c := [Vector3(x, yy, y), Vector3(x + w, yy, y), Vector3(x + w, yy, y + h), Vector3(x, yy, y + h)]
		for i in 4:
			edges.append(c[i])
			edges.append(c[(i + 1) % 4])

func _side_mat(tex: String, kind: String, rep: Vector2) -> StandardMaterial3D:
	var key := "%s|%s|%.2f|%.2f" % [tex, kind, rep.x, rep.y]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/tex/%s.png" % tex)
	m.uv1_scale = Vector3(rep.x, rep.y, 1)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.55 if kind == "container" else 0.85
	m.metallic = 0.45 if kind == "container" else (0.6 if kind == "fence" else 0.1)
	if kind == "fence":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.3
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[key] = m
	return m

func _roof_mat(kind: String, tex: String, rep: Vector2) -> Material:
	var key := "roof|" + kind + ("|" + tex + str(rep) if kind == "crates" else "")
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	if kind == "fence":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0, 0, 0, 0)
	elif kind == "crates":
		m.albedo_texture = load("res://assets/tex/crate.png")
		m.uv1_scale = Vector3(rep.x, rep.y, 1)
	else:
		m.albedo_color = CONTAINER_ROOF if kind == "container" else (BUILDING_ROOF if kind == "building" else OTHER_ROOF)
	m.roughness = 0.9
	_mats[key] = m
	return m

## the thin blue outline along every roof edge (the web's lineSegments)
func _outline(pts: PackedVector3Array) -> void:
	if pts.is_empty():
		return
	var am := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	am.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.192, 0.251, 0.42, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# ---------------------------------------------------------------- lamps

func _lamps() -> void:
	for l in data["lamps"]:
		var x := float(l[0]) + 0.5
		var z := float(l[1]) + 0.5
		var post := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.08
		cm.height = 4.4
		post.mesh = cm
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color("#3a3d44")
		pmat.metallic = 0.6
		pmat.roughness = 0.5
		post.material_override = pmat
		post.position = Vector3(x, 2.2, z)
		add_child(post)
		var head := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(0.5, 0.12, 0.3)
		head.mesh = hb
		head.material_override = pmat
		head.position = Vector3(x, 4.45, z)
		add_child(head)
		var glow := MeshInstance3D.new()
		var gb := BoxMesh.new()
		gb.size = Vector3(0.42, 0.03, 0.22)
		glow.mesh = gb
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.albedo_color = Color("#fff1d6")
		glow.material_override = gm
		glow.position = Vector3(x, 4.38, z)
		add_child(glow)
		var light := OmniLight3D.new()
		light.position = Vector3(x, 4.0, z)
		light.light_color = Color("#ffd9a8")
		light.light_energy = 2.4
		light.omni_range = 8.0
		light.omni_attenuation = 1.3
		add_child(light)
		lamp_lights.append(light)
		var pool := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(9, 9)
		pool.mesh = q
		pool.material_override = _pool_material()
		pool.position = Vector3(x, 0.02, z)
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pool)

var _pool: ShaderMaterial
func _pool_material() -> ShaderMaterial:
	if _pool == null:
		_pool = ShaderMaterial.new()
		_pool.shader = load("res://scripts/pool.gdshader")
	return _pool

# ---------------------------------------------------------------- the Meadow

## hedges, trees and rocks, shaped like the web's Meadow (lumpy foliage, trunks, boulders)
func _meadow_cover(b: Dictionary) -> void:
	var x := float(b["x"])
	var y := float(b["y"])
	var w := float(b["w"])
	var h := float(b["h"])
	var height := float(b["height"])
	var kind: String = b["kind"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x * 73 + y * 151)
	if kind == "hedge":
		for i in int(w):
			for j in int(h):
				var s := MeshInstance3D.new()
				var sp := SphereMesh.new()
				sp.radius = 0.62
				sp.height = 1.25
				sp.radial_segments = 10
				sp.rings = 6
				s.mesh = sp
				s.position = Vector3(x + i + 0.5, 0.62, y + j + 0.5)
				s.scale = Vector3(1, height / 1.25, 1) * rng.randf_range(0.92, 1.08)
				s.material_override = _leaf_mat(Color("#2f4a24"))
				add_child(s)
	elif kind == "tree":
		for i in int(w):
			for j in int(h):
				var cx := x + i + 0.5
				var cz := y + j + 0.5
				var trunk := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.12
				cm.bottom_radius = 0.18
				cm.height = 1.6
				trunk.mesh = cm
				var wm := StandardMaterial3D.new()
				wm.albedo_texture = load("res://assets/tex/wood.png")
				trunk.material_override = wm
				trunk.position = Vector3(cx, 0.8, cz)
				add_child(trunk)
				for k in 3:
					var c := MeshInstance3D.new()
					var sp := SphereMesh.new()
					sp.radius = 0.75 - k * 0.12
					sp.height = 1.4 - k * 0.2
					sp.radial_segments = 10
					sp.rings = 6
					c.mesh = sp
					c.position = Vector3(cx + rng.randf_range(-0.15, 0.15), 1.9 + k * 0.55, cz + rng.randf_range(-0.15, 0.15))
					c.material_override = _leaf_mat(Color("#28401f"))
					add_child(c)
	elif kind == "rock":
		for i in int(w):
			for j in int(h):
				var r := MeshInstance3D.new()
				var sp := SphereMesh.new()
				sp.radius = 0.6
				sp.height = 1.0
				sp.radial_segments = 8
				sp.rings = 5
				r.mesh = sp
				r.position = Vector3(x + i + 0.5, height * 0.4, y + j + 0.5)
				r.scale = Vector3(rng.randf_range(0.9, 1.15), height, rng.randf_range(0.9, 1.15))
				r.rotation.y = rng.randf() * TAU
				var rm := StandardMaterial3D.new()
				rm.albedo_texture = load("res://assets/tex/concrete%d.png" % int(b["tone"]))
				rm.albedo_color = Color("#8a8f86")
				rm.roughness = 0.95
				r.material_override = rm
				add_child(r)

func _leaf_mat(tint: Color) -> StandardMaterial3D:
	var key := "leaf|" + tint.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/tex/leaf.png")
	m.albedo_color = tint.lightened(0.6)
	m.uv1_scale = Vector3(2, 2, 1)
	m.roughness = 0.95
	_mats[key] = m
	return m

func _meadow_extras() -> void:
	# the creek: water tiles as a dark, glossy surface
	var rows: Array = data["rows"]
	var water := PackedVector3Array()
	for yy in rows.size():
		var row: String = rows[yy]
		for xx in row.length():
			if row[xx] == "W":
				water.append(Vector3(xx + 0.5, 0.03, yy + 0.5))
	if not water.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.02, 1.02)
		mm.mesh = pm
		mm.instance_count = water.size()
		for i in water.size():
			mm.set_instance_transform(i, Transform3D(Basis(), water[i]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color("#0f1d22")
		wm.metallic = 0.7
		wm.roughness = 0.12
		mi.material_override = wm
		add_child(mi)
	_grass()

## the Meadow's grass (open ground only)
func _grass() -> void:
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
	var rows: Array = data["rows"]
	for yy in rows.size():
		var row: String = rows[yy]
		for xx in row.length():
			var ch := row[xx]
			if not (ch in [".", ",", "S", "L", "l"]):
				continue
			for k in (3 if ch == "," else 2):
				var p := Vector3(xx + rng.randf(), 0, yy + rng.randf())
				var bs := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
				spots.append(Transform3D(bs, p))
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		var g := rng.randf_range(0.7, 1.15)
		mm.set_instance_color(i, Color(0.42 * g, 0.6 * g, 0.3 * g))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

## the web's occlusion: walls crossing the line from the camera to you fade to 18%
func fade_between(cam: Vector3, target: Vector3, dt: float) -> void:
	var k := 1.0 - pow(0.0001, dt)
	for w in walls:
		var mi: MeshInstance3D = w[0]
		var blocked: bool = (w[1] as AABB).intersects_segment(cam, target) != null
		var want := 0.82 if blocked else 0.0
		if absf(mi.transparency - want) > 0.01:
			mi.transparency += (want - mi.transparency) * k
		elif mi.transparency != want:
			mi.transparency = want
