class_name Hurtbox
extends Area3D
## The part of a fighter that can be hit.

signal hit_received(hitbox: Hitbox)

@onready var fighter: Node3D = owner as Node3D

func receive_hit(hitbox: Hitbox) -> void:
	hit_received.emit(hitbox)