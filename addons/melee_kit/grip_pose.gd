# Registers this script as the reusable GripPose type in the editor and other scripts.
class_name GripPose
# Makes this script behave as a modifier that can pose bones in a Skeleton3D.
extends SkeletonModifier3D

# Describes the modifier's goal and the data used to calculate its closed-hand pose.
## Closes one hand's fingers round a handle. Each joint's bend is worked out from
## the skeleton and the handle's radius, so there's nothing to tune per model.

# Names the four non-thumb fingers expected in the skeleton's bone names.
const FINGERS: Array[String] = ["Index", "Middle", "Ring", "Little"]
# Names the three joints expected after each finger name.
const JOINTS: Array[String] = ["Proximal", "Intermediate", "Distal"]
# Adds half of a finger's assumed thickness to the handle radius in metres.
const FINGER_HALF_THICKNESS:= 0.009 # metres
# Caps one joint's bend at 1.75 radians, approximately 100 degrees.
const MAX_BEND := 1.75  # radians, about 100 degrees per joint
# Uses a smaller fixed bend for each thumb bone.
const THUMB_BEND := 0.55 # radians per thumb joint

# Indicates whether the hand should currently close around the handle.
var gripping:= false
# Stores the current blend amount between the animated and gripping poses.
var _weight := 0.0
# Stores the indices of all bones that receive a calculated target rotation.
var _bones := PackedInt32Array()
# Stores each affected bone's target rotation, in the same order as _bones.
var _targets: Array[Quaternion] = []


# Calculates the closed pose; palm_normal points out of the palm in skeleton space.
func configure(side:String, palm_normal: Vector3, handle_radius: float) -> void:
	# Fetches the Skeleton3D whose bones this modifier will pose.
	var skeleton := get_skeleton()
	# Removes results from any previous configuration before rebuilding the pose.
	_bones.clear()
	_targets.clear()
	# Expands the handle radius to include the radius of the finger around it.
	var wrap_radius := handle_radius + FINGER_HALF_THICKNESS
	# Processes each of the four fingers in turn.
	for finger in FINGERS:
		# Collects the existing joints for this finger into a contiguous chain.
		var chain: Array[int] = []
		# Looks for each expected joint on the selected side of the skeleton.
		for joint in JOINTS:
			# Builds the bone name, for example "LeftIndexProximal".
			var bone := skeleton.find_bone(side + finger + joint)
			# Ignores missing joints so rigs with incomplete finger chains still work.
			if bone != -1:
				# Keeps bones in proximal-to-distal order for direction calculations.
				chain.append(bone)
		# Calculates a target rotation for every usable bone in the finger chain.
		for k in chain.size():
			# Gets this joint's global rest-space position from the skeleton.
			var here := skeleton.get_bone_global_rest(chain[k]).origin
			# Will hold the direction from this joint toward the next segment.
			var dir: Vector3
			# Will hold the bone length used to estimate its bend around the handle.
			var length: float
			# Most bones point toward the following joint in the chain.
			if k + 1 < chain.size():
				# Measures the direction and distance to the next joint.
				dir = skeleton.get_bone_global_rest(chain[k + 1]).origin - here
				# Measures the segment length from that direction vector.
				length = dir.length()
			# The final bone has no child, so estimate its direction from its parent.
			elif k >0:
				# The last bone has no child to measure to: assume it's like the one before.
				# Reuses the preceding segment's direction for the final bone.
				dir = here - skeleton.get_bone_global_rest(chain[k-1]).origin
				# Estimates the final segment as slightly shorter than the preceding one.
				length = dir.length() *  0.8

			# A one-bone chain has no usable direction, so it is skipped.
			else:
				continue
			# Converts length/radius into a capped bend and records the bone's target.
			_add(skeleton, chain[k], dir.normalized(), palm_normal, minf(length/wrap_radius, MAX_BEND))

	# Resolves the thumb bones that will be rotated separately from the fingers.
	var thumProximal := skeleton.find_bone(side + "ThumbProximal")
	var thumbDistal := skeleton.find_bone(side + "ThumbDistal")
	# Only configures the thumb when both expected bones are present.
	if thumProximal != -1 and thumbDistal != -1:
		# Uses the line between the thumb bones as the thumb's overall direction.
		var thumb:= (skeleton.get_bone_global_rest(thumbDistal).origin - skeleton.get_bone_global_rest(thumProximal).origin).normalized()
		# Adds a fixed inward rotation for the proximal thumb joint.
		_add(skeleton, thumProximal, thumb, palm_normal, THUMB_BEND)
		# Adds the same fixed inward rotation for the distal thumb joint.
		_add(skeleton, thumbDistal, thumb, palm_normal, THUMB_BEND)


# Calculates and stores one bone's target quaternion for the gripping pose.
func _add(skeleton: Skeleton3D, bone: int, dir: Vector3, palm_normal: Vector3, angle: float) -> void:
	# Turning `dir` about (dir x palm_normal) swings it towards the palm.
	# The cross product produces the axis that bends the bone toward the palm.
	var axis := dir.cross(palm_normal)
	# A near-zero axis means the vectors are parallel, so no useful bend is possible.
	if axis.length() < 0.01:
		# Skips this bone without adding mismatched entries to _bones and _targets.
		return
	# Reads the bone's global rest transform, which supplies its orientation.
	var rest := skeleton.get_bone_global_rest(bone)
	# Converts the global rotation axis into the bone's local coordinate space.
	var local_axis := (rest.basis.orthonormalized().inverse() * axis).normalized()
	# Reads the bone's original local rotation as a quaternion.
	var rest_rot := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	# Records the bone index so it can be updated during pose modification.
	_bones.append(bone)
	# Combines the rest rotation with the inward bend to create the target rotation.
	_targets.append(rest_rot * Quaternion(local_axis, angle))


# Runs every frame after the animation has posed the skeleton.
func _process_modification_with_delta(delta: float) -> void:
	# Ease in and out so the fingers don't snap when picking up or letting go.
	# Moves the blend toward 1 when gripping and 0 when released, at eight units per second.
	_weight = move_toward(_weight, 1.0 if gripping else 0.0, delta * 8.0)
	# Avoids unnecessary work when the grip blend has fully disappeared.
	if _weight <= 0.0:
		# Leaves the animated pose unchanged while no gripping influence remains.
		return
	# Fetches the skeleton again because this callback modifies its current pose.
	var skeleton:= get_skeleton()
	# Visits each configured bone and its matching target rotation.
	for k in _bones.size():
		# Reads the current animation-controlled rotation for this bone.
		var current := skeleton.get_bone_pose_rotation(_bones[k])
		# Smoothly rotates from the animated pose toward the configured gripping pose.
		skeleton.set_bone_pose_rotation(_bones[k], current.slerp(_targets[k], _weight))
