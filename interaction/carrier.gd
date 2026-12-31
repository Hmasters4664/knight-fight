class_name Carrier
extends Node

## Holds one physics object in front of the eyes. Child of the player.

@export var hold_distance: float = 1.3
@export var throw_speed: float = 9.0
@export var pull: float = 12.0            # how tightly it follows the view
@export var lose_distance: float = 1.8    # stuck behind something: let go

var object: RigidBody3D
var _just_taken := false

@onready var body := get_parent() as Combatant

## Takes hold of an object and puts the weapons away.
func take(new_object: RigidBody3D) -> void:
	drop()
	object = new_object
	object.gravity_scale = 0.0
	object.add_collision_exception_with(body)
	object.set_meta(&"carried", true)
	body.hands_busy = true
	_just_taken = true

## Lets go. It falls from where it is, with `speed` added.
func drop(speed: Vector3 = Vector3.ZERO) -> void:
	if object == null:
		return
	object.gravity_scale = 1.0
	object.linear_velocity = speed
	object.remove_collision_exception_with(body)
	object.remove_meta(&"carried")
	object = null
	body.hands_busy = false

## Pulls the object towards a point in front of us, and listens for drop and throw.
func _physics_process(_delta: float) -> void:
	if object == null:
		return
	var intent = body.intent
	var goal : Vector3 = intent.aim_from + intent.aim_dir * hold_distance
	var to_goal := goal - object.global_position
	object.linear_velocity = to_goal * pull
	object.angular_velocity *= 0.85
	if _just_taken:
		_just_taken = false
	elif intent.attack_light or intent.attack_heavy:
		drop(intent.aim_dir * throw_speed)
	elif intent.interact_pressed or to_goal.length() > lose_distance or not body.is_alive():
		drop()


