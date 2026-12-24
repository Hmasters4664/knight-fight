class_name AttackData
extends Resource

@export var animation: StringName
## All timings are fractions of the clip, 0.0 = start, 1.0 = end.
## That way they still line up when attack_speed changes the clip length.
@export_range(0.0, 1.0, 0.01) var active_start: float = 0.35
@export_range(0.0, 1.0, 0.01) var active_end: float = 0.55
@export_range(0.0, 1.0, 0.01) var combo_window: float = 0.6
@export var damage_mult: float = 1.0
@export var lunge_speed: float = 2.0   # m/s forward during the active window

## Which weapon does the hitting in this attack.
@export var hand: StrikeRig.Hand = StrikeRig.Hand.MAIN
## With BOTH: can each weapon hit the same target, or do they count as one hit?
@export var each_weapon_hits: bool = false