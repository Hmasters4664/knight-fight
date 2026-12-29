extends State

@export var vault_clip: StringName
@export var mantle_clip: StringName
@export var vault_time: float = 0.6
@export var mantle_time: float = 0.9
@export var corner_time: float = 0.45

var _kind := &"vault"
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _bulge := Vector3.ZERO
var _arc := 0.0
var _time := 1.0
var _t := 0.0
var _next := &"Idle"
var _next_msg: Dictionary = {}

## Reads from msg which move this is, where it ends and what comes after it.
func enter(msg: Dictionary = {}) -> void:
	_kind = msg["kind"]
	_from = combatant.global_position
	_to = msg["to"]
	_bulge = msg.get("bulge", Vector3.ZERO)
	_next = msg.get("next", &"Idle")
	_next_msg = msg.get("next_msg", {})
	hands_free = msg.get("hands_free", false)
	_t = 0.0
	_arc = 0.0
	combatant.velocity = Vector3.ZERO
	if msg.has("into"):
		var into: Vector3 = msg["into"]
		combatant.model.rotation = Vector3(0.0, atan2(into.x, into.z), 0.0)
	match _kind:
		&"vault":
			_time = vault_time
			# High enough for the feet to clear the top.
			_arc = maxf(float(msg["top_y"]) - (_from.y + _to.y) * 0.5, 0.0) + 0.1
			_play(vault_clip, AnimationController.VAULT_BONES)
		&"mantle":
			_time = mantle_time
			_play(mantle_clip)
		_:
			_time = corner_time

## Moves the body a little further along the path each frame.
func physics_update(delta: float) -> void:
	_t = minf(_t + delta / _time, 1.0)
	var pos: Vector3 = _from.lerp(_to, _t)
	match _kind:
		&"vault":
			pos.y += sin(_t * PI) * _arc
		&"mantle":
			# Up first, then forward, so we don't pass through the edge.
			var forward: float = smoothstep(0.4, 1.0, _t)
			pos.x = lerpf(_from.x, _to.x, forward)
			pos.z = lerpf(_from.z, _to.z, forward)
			pos.y = lerpf(_from.y, _to.y, smoothstep(0.0, 0.6, _t))
		_:
			pos += _bulge * sin(_t * PI)
	combatant.global_position = pos
	if _t >= 1.0:
		machine.transition(_next, _next_msg)

# Speed the clip up or down so it ends exactly when the move does.
func _play(clip: StringName, bones: Array[String] = []) -> void:
	if clip != &"":
		combatant.animation.play_action(clip, combatant.animation.clip_length(clip) / _time, bones)