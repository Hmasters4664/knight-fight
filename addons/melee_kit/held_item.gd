class_name HeldItem
extends Node3D

## Anything a HandRig can hold: a sword, a mace, a shield, a lance.
## Add these Marker3D nodes as DIRECT children; the hands work out the rest.
##
##   Grip       (required) Centre of the handle, where the main hand closes.
##              +Y (green) runs along the handle towards the business end
##              (blade tip, mace head; for a shield, up). +Z (blue) points the
##              way the straight fingers would: a blade's cutting edge, a
##              shield's front face.
##   OffGrip    (optional) Where a second hand closes. Same axis rules.
##              Having one makes the item two-handed.
##   Base, Tip  (optional) Start and end of the striking part, for hitboxes.

@export var handle_radius: float = 0.016
@export var off_handle_radius: float = -1.0
@export var strike_radius: float = 0.08       ## thickness of the hitting area, metres


func grip() -> Node3D:
	return get_node_or_null("Grip") as Node3D

func off_grip() -> Node3D:
	return get_node_or_null("OffGrip") as Node3D

func is_two_handed() -> bool:
	return off_grip() != null

func off_radius() -> float:
	return handle_radius if off_handle_radius < 0 else off_handle_radius

## The striking span in this item's own space: [base, tip], or empty if unmarked. tells the rest of the game which part of the weapon does the hitting. It lives on HeldItem, so every weapon and shield has it.
func striking_span() -> PackedVector3Array:
	var base := get_node_or_null(^"Base") as Node3D
	var tip := get_node_or_null(^"Tip") as Node3D
	if base == null or tip == null:
		return PackedVector3Array()
	return PackedVector3Array([base.position, tip.position])
