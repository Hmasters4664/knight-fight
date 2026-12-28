class_name StanceData
extends Resource
## How a character stands, moves and guards with one kind of loadout.
## Each field names a clip ("library/clip"). Empty = keep the base stance's clip.

const SLOTS: Array[StringName] = [
	&"idle", &"walk", &"run",
	&"strafe_f", &"strafe_fl", &"strafe_l", &"strafe_bl",
	&"strafe_b", &"strafe_br", &"strafe_r", &"strafe_fr",
	&"guard",
]

@export var display_name: String = "Sword and shield"

@export_group("Locomotion")
@export var idle: StringName
@export var walk: StringName
@export var run: StringName

@export_group("Strafe (lock-on)")
@export var strafe_f: StringName
@export var strafe_fl: StringName
@export var strafe_l: StringName
@export var strafe_bl: StringName
@export var strafe_b: StringName
@export var strafe_br: StringName
@export var strafe_r: StringName
@export var strafe_fr: StringName

@export_group("Guard")
@export var guard: StringName

@export_group("Hands")
## Keep the off hand on the weapon's OffGrip in this stance.
@export var two_hands: bool = false
@export_group("First person")
## Lifts the arms into view while standing and moving. Attacks and blocks ignore it.
@export_range(-30.0, 45.0, 1.0) var fp_arm_lift_deg: float = 15.0

func clip(slot: StringName) -> StringName:
	var value: StringName = get(slot)
	return value

## Which slot plays `clip_name` in this stance, or &"" if none.
func slot_of(clip_name: StringName) -> StringName:
	if clip_name == &"":
		return &""
	for slot in SLOTS:
		if clip(slot) == clip_name:
			return slot
	return &""