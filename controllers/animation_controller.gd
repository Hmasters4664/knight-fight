class_name AnimationController
extends Node

@export var anim_tree: AnimationTree
@onready var body := get_parent() as Combatant
@export var base_stance: StanceData

var stance_switcher: StanceSwitcher
var _own_tree := false


var lock_blend := 0.0

@export var anim_player: AnimationPlayer
var _action_clip: AnimationNodeAnimation
var _action: AnimationNodeOneShot


@export var hit_clip: StringName           # stagger reaction
@export var block_impact_clip: StringName  # shield takes a hit
var blocking := false
var _guard := 0.0
var crouch := 0.0

@export var dodge_clip: StringName
@export_range(0.0, 1.0) var ready_arm: float = 0.0   ## 1 = the right arm holds the weapon up in view

func _ready() -> void:
	# This knight's own copy of the tree (own_tree() is from Day 9), so changing
	# the clip for one knight doesn't change it for every knight.
	var root: AnimationNodeBlendTree = own_tree()
	_action_clip = root.get_node(&"ActionClip") as AnimationNodeAnimation
	_action = root.get_node(&"Action") as AnimationNodeOneShot 

func update_locomotion(velocity: Vector3, strafing: bool, delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)

	# Speed drives the 1D locomotion blend.
	anim_tree.set("parameters/Locomotion/blend_position", flat.length())

	# Velocity in the model's own space drives the 2D strafe blend.
	var local_velocity: Vector3 = body.model.global_basis.inverse() * flat
	anim_tree.set("parameters/Strafe/blend_position", Vector2(-local_velocity.x, local_velocity.z))

	# Fade smoothly between free movement and strafing.
	lock_blend = move_toward(lock_blend, 1.0 if strafing else 0.0, delta * 5.0)
	anim_tree.set("parameters/LockOn/blend_amount", lock_blend)
	anim_tree.set("parameters/CrouchMove/blend_position", flat.length())
	anim_tree.set("parameters/Crouch/blend_amount", crouch)

	# Update the guard blend based on whether the character is blocking.
	_guard = move_toward(_guard, 1.0 if blocking else 0.0, delta * 8.0)
	anim_tree.set("parameters/Guard/blend_amount", _guard)
	anim_tree.set("parameters/Ready/blend_amount", ready_arm)
		

func play_action(clip: StringName, speed: float = 1.0) -> void:
	_action_clip.animation = clip
	anim_tree.set("parameters/ActionSpeed/scale", speed)
	anim_tree.set("parameters/Action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	# Crouched, only the upper body acts. A dodge always takes the whole body.
	_action.filter_enabled = crouch > 0.5 and clip != dodge_clip


## This knight's own copy of the tree, so changing clips for one knight
## doesn't change them for every knight made from knight.tscn.
func own_tree() -> AnimationNodeBlendTree:
	if not _own_tree:
		anim_tree.tree_root = anim_tree.tree_root.duplicate(true)
		_own_tree = true
	return anim_tree.tree_root as AnimationNodeBlendTree


func set_stance(stance: StanceData) -> void:
	if base_stance == null:
		push_warning("Base stance is not set.")
		return
	if stance_switcher == null:
		stance_switcher = StanceSwitcher.new(own_tree(), base_stance)
	stance_switcher.apply(stance)


func clip_length(clip: StringName) -> float:
	return anim_player.get_animation(clip).length
