class_name Carryable
extends Interactable
## A RigidBody3D you can pick up and throw. Makes a noise when it lands.


@export var noise_per_speed: float = 1.5   ## metres of noise for each m/s of impact

var _speed := 0.0   # just before the bump

@onready var object := get_parent() as RigidBody3D

## Asks the physics engine to report bumps.
func _ready() -> void:
	super()
	object.contact_monitor = true
	object.max_contacts_reported = 2
	object.body_entered.connect(_on_bump)

## Hands the object to whoever used it.
func interact(by: Combatant) -> void:
	super(by)
	var carrier := by.get_node_or_null(^"Carrier") as Carrier
	if carrier:
		carrier.take(object)


## Remembers the speed, because a bump is only reported after it has slowed us down.
func _physics_process(_delta: float) -> void:
	_speed = object.linear_velocity.length()

## A fast bump is loud. A gentle one says nothing.
func _on_bump(_other: Node) -> void:
	if _speed > 2.0 and not object.has_meta(&"carried"):
		GameEvents.make_noise(object.global_position, _speed * noise_per_speed, object)
