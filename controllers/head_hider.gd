class_name HeadHider
extends SkeletonModifier3D

@export var bone_name: StringName = &"Neck" # the retargeted name
var hidden: bool = false


# Runs every frame AFTER the animation has posed the skeleton.
func _process_modification_with_delta(_delta: float) -> void:
	if not hidden:
		return
	var skeleton := get_skeleton()
	var i := skeleton.find_bone(bone_name)
	if i != -1:
		skeleton.set_bone_pose_scale(i, Vector3.ONE * 0.001)
