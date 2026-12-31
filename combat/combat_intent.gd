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
var jump := false                # true for one frame per press
var jump_held := false
var crouch_pressed := false      # true for one frame per press
var lean := 0.0                  # -1 = left, 1 = right
var interact := false            # true while held
var interact_pressed := false    # true for one frame per press
var aim_from := Vector3.ZERO     # where the eyes are, world space
var aim_dir := Vector3.FORWARD   # where they look
var move_input := Vector2.ZERO   # raw stick or keys: x = right, y = forward (up, on a wall)
var quick_slot := -1             # 0-7 for one frame per press, else -1