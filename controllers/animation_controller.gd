class_name AnimationController
extends Node

@export var animation_tree: AnimationTree
@onready var body := get_parent() as Combatant
@export var base_stance: StanceData

var stance_switcher: StanceSwitcher
var _own_tree := false


var lock_blend := 0.0

func _update_animation(velocity: Vector3, strafing: bool, delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)

	# Speed drives the 1D locomotion blend.
	animation_tree.set("parameters/Locomotion/blend_position", flat.length())

	# Velocity in the model's own space drives the 2D strafe blend.
	var local_velocity: Vector3 = body.model.global_basis.inverse() * flat
	animation_tree.set("parameters/Strafe/blend_position", Vector2(-local_velocity.x, local_velocity.z))

	# Fade smoothly between free movement and strafing.
	lock_blend = move_toward(lock_blend, 1.0 if strafing else 0.0, delta * 5.0)
	animation_tree.set("parameters/LockOn/blend_amount", lock_blend)
		

func fire_action() -> void:
	animation_tree.set("parameters/Action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


## This knight's own copy of the tree, so changing clips for one knight
## doesn't change them for every knight made from knight.tscn.
func own_tree() -> AnimationNodeBlendTree:
	if not _own_tree:
		animation_tree.tree_root = animation_tree.tree_root.duplicate(true)
		_own_tree = true
	return animation_tree.tree_root as AnimationNodeBlendTree


func set_stance(stance: StanceData) -> void:
	if base_stance == null:
		push_warning("Base stance is not set.")
		return
	if stance_switcher == null:
		stance_switcher = StanceSwitcher.new(own_tree(), base_stance)
	stance_switcher.apply(stance)
