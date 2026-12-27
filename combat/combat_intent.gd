class_name CombatIntent
extends RefCounted


var move_dir := Vector3.ZERO # world space, length 0..1
var sprint := false
var attack_light := false # true for one frame per press
var attack_heavy := false # true for one frame per press
var block := false # true while held
var dodge := false
var lock_target: Combatant = null
var use_face_yaw := false # first person: face face_yaw, not the move direction
var face_yaw := 0.0 # radians, world space