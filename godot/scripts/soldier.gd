## One operator in the night: model, shared animations, the gun in their hand, and the choice of
## clip from what the rules say they're doing (moving, crouched, prone, reloading, dead).
extends Node3D

const OPERATORS := ["heraklios", "arissa", "ganfaul", "maria", "medea", "vampire"]
const GUNS := ["pistol", "smg", "shotgun", "rifle", "sniper", "rifle", "lmg", "crossbow"]

var model: Node3D
var ap: AnimationPlayer
var gun_slot: BoneAttachment3D
var gun_id := -1
var clip := ""
var last_pos := Vector3.ZERO
var speed := 0.0
var dead := false

func setup(op: int) -> void:
	model = load("res://assets/models/chars/%s.glb" % OPERATORS[op % OPERATORS.size()]).instantiate()
	model.rotation.y = PI # the models face +Z; this node looks down -Z
	add_child(model)
	var sk: Skeleton3D = model.find_child("Skeleton3D", true, false)
	var hips_y := 1.0
	if sk:
		var hi := sk.find_bone("mixamorig_Hips")
		if hi >= 0:
			hips_y = sk.get_bone_rest(hi).origin.y
		gun_slot = BoneAttachment3D.new()
		gun_slot.bone_name = "mixamorig_RightHand"
		sk.add_child(gun_slot)
	ap = AnimationPlayer.new()
	model.add_child(ap)
	ap.add_animation_library("", Anims.get_library(hips_y))
	play("idle")

func play(name: String, blend := 0.18) -> void:
	if name == clip or not ap.has_animation(name):
		return
	clip = name
	ap.play(name, blend)

func set_gun(w: int) -> void:
	if w == gun_id or gun_slot == null:
		return
	gun_id = w
	for c in gun_slot.get_children():
		c.queue_free()
	var name: String = GUNS[w % GUNS.size()]
	var g: Node3D = load("res://assets/models/guns/%s.glb" % name).instantiate()
	# normalise: the longest side becomes the gun's real length
	var box := _bounds(g, Transform3D.IDENTITY)
	var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var holder := Node3D.new()
	holder.position = GunFit.pos
	holder.rotation_degrees = GunFit.rot
	g.scale = Vector3.ONE * (GunFit.length(name) / maxf(longest, 0.0001))
	g.position = -box.get_center() * g.scale.x
	holder.add_child(g)
	gun_slot.add_child(holder)

static func _bounds(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var t: Transform3D = xf * ((n as Node3D).transform if n is Node3D else Transform3D.IDENTITY)
	if n is MeshInstance3D and n.mesh:
		out = t * n.mesh.get_aabb()
		first = false
	for c in n.get_children():
		var b := _bounds(c, t)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out

## stance: 0 standing, 1 crouched, 2 prone (from the flags the rules expose)
func animate(dt: float, stance: int, reloading: bool, alive: bool) -> void:
	var p := global_position
	var v := (p - last_pos).length() / maxf(dt, 0.001)
	last_pos = p
	speed = lerpf(speed, v, clampf(dt * 10.0, 0, 1))
	if not alive:
		if not dead:
			dead = true
			play("death_back", 0.1)
		return
	dead = false
	if reloading:
		play("reload_crouch" if stance == 1 else ("reload_prone" if stance == 2 else ("reload_walk" if speed > 0.4 else "reload_stand")))
		return
	if stance == 2:
		play("prone_crawl" if speed > 0.2 else "prone_idle")
	elif stance == 1:
		play("crouchwalk" if speed > 0.3 else "crouch")
	elif speed > 3.2:
		play("run")
	elif speed > 0.35:
		play("walk")
	else:
		play("idle")
	if ap.current_animation in ["walk", "run", "crouchwalk"]:
		ap.speed_scale = clampf(speed / (4.4 if clip == "run" else 1.7), 0.6, 1.6)
	else:
		ap.speed_scale = 1.0
