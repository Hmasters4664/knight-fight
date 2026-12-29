# Registers this script as the type "HandRig" so other scripts can use it by name.
class_name HandRig
# It is a Node3D, so it can sit in the scene and have child nodes.
extends Node3D
## Puts HeldItems in a humanoid's hands, closes the fingers round them, and brings
## a second hand to two-handed grips or any other target with IK. Needs a skeleton
## retargeted to Godot's humanoid profile. Knows nothing else about the game.


# Fired after hold() so other code can react to what is now in each hand (either can be null).
signal items_changed(main: HeldItem, off: HeldItem)
# Extra gap so a handle rests on the palm's surface instead of inside the bones.
const PALM_HALF_THICKNESS := 0.015 # metres from the hand bones to the palm's skin

# The character's skeleton. @export makes these three editable in the Inspector.
@export var skeleton: Skeleton3D   ## empty = find "GeneralSkeleton" under the parent
# Which hand is the weapon hand.
@export_enum("Right", "Left") var main_side: String = "Right"
@export var palm_flip := false     ## tick only if items sit on the back of the hand
@export var anim_player: AnimationPlayer   ## where Fist Clip lives
@export var fist_clip: StringName  ## a clip with a closed fist: every grip uses its thumb

# The item in the main hand (null = empty).
var main_item: HeldItem
# The item in the other hand, e.g. a shield (null = empty or two-handed main item).
var off_item: HeldItem
# Lookup table from side name to all the data for that hand.
var _hands := {}  # "Right" / "Left" -> _Hand

# Small private class: everything the rig needs to remember about ONE hand.
class _Hand:
	# "Right" or "Left".
	var side: String
	# Index of the hand bone in the skeleton (-1 = not found).
	var bone:= -1
	var palm := Transform3D.IDENTITY        # palm frame, in the hand bone's space
	var palm_normal := Vector3.ZERO         # out of the palm, hand bone's space
	var palm_normal_rest := Vector3.ZERO    # the same, skeleton space
	# Node that follows the hand bone; held items are parented to it.
	var mount: BoneAttachment3D
	# Skeleton modifier that curls the fingers.
	var pose: GripPose
	# IK solver that moves the arm so the hand reaches a target.
	var ik :SkeletonIK3D
	# The point the IK solver aims the hand at.
	var target: Node3D

## Runs once when the node enters the scene: finds the skeleton and sets up both hands.
func _ready() -> void:
	# If no skeleton was assigned in the Inspector, search the parent for one.
	if skeleton == null:
		# find_child(name, recursive, owned): owned=false also finds nodes in imported scenes.
		skeleton = get_parent().find_child("GeneralSkeleton", true, false) as Skeleton3D

	# Still nothing: report the error and stop, leaving the rig empty.
	if skeleton == null:
		push_error("HandRig: No skeleton found")
		return

	# Build the data and helper nodes for both hands.
	for side in ["Right", "Left"]:
		_hands[side] = _make_hand(side)


## Put items in the hands; null leaves a hand empty. A two-handed main item
## takes the other hand too, and off_scene is then ignored.	
## main_scene / off_scene are item scenes whose root uses held_item.gd.
func hold(main_scene: PackedScene, off_scene: PackedScene = null, two_hands: bool = true) -> void:
	# Empty both hands first.
	clear()
	# Get the data for the weapon hand and the other hand (null if setup failed).
	var _main_hand: _Hand = _hands.get(main_side)
	var _off_hand: _Hand = _hands.get(other_side(main_side))
	# Without a main hand there is nothing to do.
	if _main_hand == null:
		return
	# Spawn the weapon in the main hand, if one was given.
	if main_scene:
		main_item = _place(main_scene, _main_hand)
	# Two-handed weapon: the other hand reaches to its OffGrip marker with IK.
	if main_item and main_item.is_two_handed() and two_hands and _off_hand :
		reach(_off_hand.side, main_item.off_grip(), main_item.off_radius())
	# Otherwise put the off item (shield etc.) in the other hand.
	elif off_scene and _off_hand:
		off_item = _place(off_scene, _off_hand)
	# Tell listeners what is being held now.
	items_changed.emit(main_item, off_item)


## Drop everything.
func clear() -> void:
	# Stop any IK reach on both hands (done before items are freed, so the
	# reach target is moved back out of an item that is about to be deleted).
	for side in _hands:
		release(side)
	# Delete the held item nodes at the end of the frame.
	for item: HeldItem in [main_item, off_item]:
		if item:
			item.queue_free()
	# Forget the references.
	main_item = null
	off_item = null
	# Open both hands (the fingers ease back to the animation).
	for side in _hands:
		var h: _Hand = _hands[side]
		if h:
			h.pose.gripping = false


## Bring a hand to any Node3D with IK, lining the palm up with it the same way
## a Grip marker is lined up. For two-handed grips, lances, levers, ladders.
## side = "Right" or "Left", target = where the palm goes, radius = handle thickness in metres.
func reach(side: String, target: Node3D, radius: float = 0.016) -> void:
	# Look up the hand; bail if it doesn't exist or there's no target.
	var hand : _Hand = _hands.get(side)
	if hand == null or target == null:
		return
	# Put the IK target where the hand bone must be for the palm to land on `target`.
	# Make our IK goal a child of the target, so it follows the target around.
	# false = don't keep the old world position.
	hand.target.reparent(target, false)
	# Offset it: the inverse of the palm frame says where the BONE must be.
	hand.target.transform = _palm_frame(hand, radius).affine_inverse()
	# Point the solver at the goal node.
	hand.ik.target_node = hand.ik.get_path_to(hand.target)
	# Calculate the closed-finger pose for this handle thickness, then turn it on.
	hand.pose.configure(side,hand.palm_normal_rest, radius)
	hand.pose.gripping = true
	# Enable and start the IK solver.
	hand.ik.active = true
	hand.ik.start()
	# Start at zero strength and fade to full over 0.15 s so the arm doesn't snap.
	hand.ik.influence = 0.0
	create_tween().tween_property(hand.ik, "influence", 1.0, 0.15)


## Let go of whatever reach() was holding.
## Also turns the arm IK off for that side ("Right" or "Left").
func release(side: String) -> void:
	# Look up the hand; bail if it doesn't exist.
	var hand : _Hand = _hands.get(side)
	if hand == null:
		return
	# Stop the solver and remove its effect on the arm.
	if hand.ik.is_running():
		hand.ik.stop()
	hand.ik.active = false
	hand.ik.influence = 0.0
	# Bring the goal node back under the rig, ready for the next reach().
	hand.target.reparent(self, false)
	hand.ik.target_node = hand.ik.get_path_to(hand.target)
	# Keep the fingers closed only if this hand still has an item of its own.
	hand.pose.gripping = (side == main_side and main_item != null) or (side != main_side and off_item != null)


## Returns the opposite side name. static = needs no HandRig instance.
static func other_side(side: String) -> String:
	return "Left" if side == "Right" else "Right"


## Sets up one hand: finds its bone, measures the palm, and creates the mount,
## finger pose, IK solver and IK goal. Returns null if a needed bone is missing.
func _make_hand(side: String) -> _Hand:
	var hand: _Hand = _Hand.new()
	hand.side = side
	hand.bone = skeleton.find_bone(side + "Hand")
	if hand.bone == -1:
		# Returning null means this side stays unusable.
		push_error("HandRig: Could not find bone for " + side + "Hand")
		return null
	# Work out where a handle sits in this hand.
	_measure_palm(hand)
	# A mount that follows the hand bone; held items become its children.
	# BoneAttachment3D copies the bone's transform every frame.
	hand.mount = BoneAttachment3D.new()
	hand.mount.name = side + "HandMount"
	add_child(hand.mount)
	# The skeleton isn't this node's parent, so point to it explicitly.
	hand.mount.use_external_skeleton = true
	hand.mount.external_skeleton = hand.mount.get_path_to(skeleton)
	hand.mount.bone_name = side + "Hand"

	# Finger pose and arm IK are skeleton modifiers, so they live under the skeleton.
	# Create the finger-curling modifier for this hand.
	hand.pose = GripPose.new()
	hand.pose.thumb = _read_thumb(side)
	skeleton.add_child(hand.pose)
	# Old version of the IK setup, kept commented out (replaced by the code below).
	##hand.ik = SkeletonIK3D.new()
	##hand.ik.root_bone = StringName(side + " UpperArm")
	##hand.ik.tip_bone = StringName(side + "Hand")
	##skeleton.add_child(hand.ik)
	# Walk up the bone chain: hand -> lower arm -> upper arm.
	var lower_arm: int = skeleton.get_bone_parent(hand.bone)
	var upper_arm: int = skeleton.get_bone_parent(lower_arm) if lower_arm != -1 else -1
	# Without an upper arm there is no chain for IK to bend.
	if upper_arm == -1:
		push_error("HandRig: Could not find upper arm for " + side + "Hand")
		return null
	# Create the IK solver for the chain upper arm -> hand.
	hand.ik = SkeletonIK3D.new()
	hand.ik.root_bone = skeleton.get_bone_name(upper_arm)
	hand.ik.tip_bone = skeleton.get_bone_name(hand.bone)
	skeleton.add_child(hand.ik)
	# Off until reach() is called.
	hand.ik.influence = 0.0
	hand.ik.active = false
	# Create the goal node the solver aims at; it waits under the rig.
	hand.target = Node3D.new()
	hand.target.name = side + "ReachTarget"
	add_child(hand.target)
	hand.ik.target_node = hand.ik.get_path_to(hand.target)

	# Finished hand data, stored in _hands by _ready().
	return hand


## The thumb of one hand at the start of fist_clip. Empty = no clip set.
func _read_thumb(side: String) -> Dictionary[int, Quaternion]:
	var thumb: Dictionary[int, Quaternion] = {}
	if anim_player == null or not anim_player.has_animation(fist_clip):
		return thumb
	var clip := anim_player.get_animation(fist_clip)
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		# A track's path ends in the bone's name, for example "%GeneralSkeleton:RightThumbDistal".
		var bone_name := clip.track_get_path(track).get_concatenated_subnames()
		if String(bone_name).begins_with(side + "Thumb"):
			var bone := skeleton.find_bone(bone_name)
			if bone != -1:
				thumb[bone] = clip.rotation_track_interpolate(track, 0.0)
	return thumb


## Measure where a handle sits in this hand, from the skeleton's rest pose:
## +Y across the palm towards the thumb, +Z along the straight fingers.
## h = the hand to measure. Results are stored in h.palm, h.palm_normal, h.palm_normal_rest.
func _measure_palm(h: _Hand) -> void:
	# The hand bone's rest transform (position and orientation in skeleton space).
	var hand := skeleton.get_bone_global_rest(h.bone)
	# Direction the fingers point (first guess: along the bone).
	var fingers := hand.basis.y.normalized()   # humanoid bones point along +Y
	# Guess the knuckle 8 cm along the hand...
	var knuckle := hand.origin + fingers * 0.08
	# ...but use the real middle-finger base bone if the skeleton has one.
	var middleProximal := skeleton.find_bone(h.side + "MiddleProximal")
	if middleProximal != -1:
		knuckle = skeleton.get_bone_global_rest(middleProximal).origin
		fingers = (knuckle - hand.origin).normalized()
	# Humanoid rest poses (T or A) have the palms facing down.
	# Palm faces down, with any part running along the fingers removed (so it's at 90 degrees).
	var palm_dir := Vector3.DOWN - fingers * Vector3.DOWN.dot(fingers)
	# Fingers point almost straight down: "down" is useless, so use a sideways direction.
	if palm_dir.length() < 0.2:
		palm_dir = Vector3.RIGHT if h.side == "Right" else Vector3.LEFT
	# Make it length 1.
	palm_dir = 	palm_dir.normalized()
	# Manual override if items appear on the back of the hand.
	if palm_flip:
		palm_dir = -palm_dir
	# Thumb side: from the little finger towards the index, else the character's front.
	# Fallback thumb direction.
	var thumb_side := Vector3.BACK   # Godot's humanoid profile faces +Z
	# Index and little finger bases give a more reliable thumb direction.
	var idx:= skeleton.find_bone(h.side + "IndexProximal")
	var lit:= skeleton.find_bone(h.side + "LittleProximal")
	if idx != -1 and lit != -1:
		thumb_side = skeleton.get_bone_global_rest(idx).origin - skeleton.get_bone_global_rest(lit).origin
	# Axis running across the palm, at 90 degrees to both fingers and palm.
	var across := fingers.cross(palm_dir).normalized()
	# Flip it if it points away from the thumb.
	if across.dot(thumb_side) < 0.0:
		across = -across
	# Build the palm frame: X = across x fingers, Y = across (thumb), Z = fingers.
	# Its origin is 75% of the way from the wrist to the knuckle.
	var frame: Transform3D = Transform3D(Basis(across.cross(fingers), across, fingers), hand.origin.lerp(knuckle, 0.75))
	# Store it relative to the hand bone, so it moves with the hand.
	h.palm = hand.affine_inverse() * frame
	# Palm direction in bone space (used to push handles off the palm).
	h.palm_normal = (hand.basis.inverse() * palm_dir).normalized()
	# Palm direction in skeleton space (used by GripPose to curl fingers).
	h.palm_normal_rest = palm_dir


## The palm frame pushed out of the palm by a handle's radius.
## Returned in the hand bone's space. radius = handle thickness in metres.
func _palm_frame(h: _Hand, radius: float) -> Transform3D:
	# Copy of the palm frame.
	var t := h.palm
	# Move it out of the palm by handle radius + half the palm thickness.
	t.origin += h.palm_normal * (radius + PALM_HALF_THICKNESS)
	return t


## Spawns an item scene into a hand, lined up and gripped. Returns null on failure.
func _place(scene: PackedScene, h: _Hand) -> HeldItem:
	# Create the item from its scene and check it has held_item.gd (`as` gives null if not).
	var node := scene.instantiate()
	var item := node as HeldItem
	if item == null:
		push_error("HandRig: %s needs held_item.gd on its root" % scene.resource_path)
		node.free()
		return null
	# Every item needs a Grip marker saying where the hand goes.
	var grip := item.grip()
	if grip == null:
		push_error("HandRig: %s has no Grip marker" % scene.resource_path)
		item.free()
		return null
	# Parent it to the hand mount so it follows the hand.
	h.mount.add_child(item)
	# Line the item's Grip marker up with the palm.
	item.transform = _palm_frame(h, item.handle_radius) * grip.transform.affine_inverse()
	# Close the fingers to fit this handle's thickness.
	h.pose.configure(h.side, h.palm_normal_rest, item.handle_radius)
	h.pose.gripping = true
	# Return the new item so hold() can remember it.
	return item






