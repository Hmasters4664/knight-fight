class_name ViewAim
extends SkeletonModifier3D
## Turns both arms around the eyes, so hands and weapon follow the view up and down.

var view: Node3D             # sits at the eyes and turns left and right only
var pitch := 0.0             # radians; up is positive
var arm_bones: Array[int] = []


## Runs after the animation: swings both arms around the eyes by the view's pitch.
func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or view == null:
		return

	var to_skeleton: Transform3D = skeleton.global_transform.affine_inverse()
	var eye: Vector3 =  to_skeleton * view.global_position
	var right: Vector3 = (to_skeleton.basis * view.global_basis.x).normalized()
	var turn := Basis(right, pitch)
	for bone in arm_bones:
		var pose: Transform3D = skeleton.get_bone_global_pose(bone)
		pose.origin = eye + turn * (pose.origin - eye)
		pose.basis = turn * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
