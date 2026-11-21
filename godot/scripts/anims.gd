## The shared Mixamo animation set (anims.glb), retargeted once onto the operators' skeletons:
## tracks that drive "RootNode/mixamorig_X" nodes become bone tracks "Skeleton3D:mixamorig_X".
## Only rotations are kept, plus the hips' height (scaled to the operator), so no clip can slide
## a soldier away from where the rules put them.
extends Node

var library: AnimationLibrary

const BAKED := "res://assets/models/chars/anims_lib.res"

func get_library(char_hips_y: float) -> AnimationLibrary:
	if library:
		return library
	# shipped pre-converted (tools/bake_anims.gd): phones load it instead of converting at startup
	if ResourceLoader.exists(BAKED):
		library = load(BAKED)
		return library
	var src: Node = load("res://assets/models/chars/anims.glb").instantiate()
	var ap: AnimationPlayer = src.find_child("AnimationPlayer", true, false)
	var hips: Node3D = src.find_child("mixamorig_Hips", true, false)
	var k := char_hips_y / maxf(0.001, hips.position.y) if hips else 1.0
	library = AnimationLibrary.new()
	for name in ap.get_animation_list():
		var a: Animation = ap.get_animation(name)
		var b := Animation.new()
		b.length = a.length
		b.loop_mode = Animation.LOOP_LINEAR if _loops(name) else Animation.LOOP_NONE
		for t in a.get_track_count():
			var path := String(a.track_get_path(t))
			var bone := path.get_file()
			var kind := a.track_get_type(t)
			if kind == Animation.TYPE_POSITION_3D and bone != "mixamorig_Hips":
				continue
			if kind == Animation.TYPE_SCALE_3D:
				continue
			var nt := b.add_track(kind)
			b.track_set_path(nt, NodePath("RootNode/Skeleton3D:" + bone))
			b.track_set_interpolation_type(nt, Animation.INTERPOLATION_LINEAR)
			for i in a.track_get_key_count(t):
				var v = a.track_get_key_value(t, i)
				if kind == Animation.TYPE_POSITION_3D:
					v = Vector3(0, v.y * k, 0) # hips: height only
				b.track_insert_key(nt, a.track_get_key_time(t, i), v)
		library.add_animation(name, b)
	src.queue_free()
	return library

func _loops(n: String) -> bool:
	return not (n.begins_with("death") or n.begins_with("emote") or n.begins_with("reload") or n in ["jump", "throw", "throw_crouch", "throw_prone", "dive_roll", "aim"])
