class_name AttackState
extends State

const BUFFER_FROM := 0.3   # presses before this point in a swing are ignored

var _attack: AttackData
var _combo_index := 0
var _heavy := false
var _elapsed := 0.0
var _length := 1.0
var _queued := false

func enter(_msg: Dictionary = {}) -> void:
	_heavy = _msg.get("heavy", false)
	_combo_index = 0
	_start_attack()

## Makes sure the weapon can't hit once the attack ends.
func exit() -> void:
	combatant.strikes.deactivate()

## Loads one swing's data, resets the clock and plays its clip.
func _start_attack() -> void:
	var weapon = combatant.weapon
	_attack = weapon.heavy_attack if _heavy else weapon.combo[_combo_index]
	_length = combatant.animation.clip_length(_attack.animation) / weapon.attack_speed
	_elapsed = 0.0
	_queued = false
	combatant.strikes.deactivate()  # ensure strikes are off at the start of an attack
	combatant.animation.play_action(_attack.animation, weapon.attack_speed)

## Runs the swing: aim, lunge, hit, then chain the next hit or finish.
func physics_update(delta: float) -> void:
	_elapsed += delta
	var progress := _elapsed / _length
	var active := progress >= _attack.active_start and progress < _attack.active_end

	# Aim during the wind-up only; lunge during the active window.
	var intent := combatant.intent
	if progress < _attack.active_start:
		if intent.lock_target:
			combatant.movement.face_towards(intent.lock_target.global_position, delta *2.0)
		elif intent.use_face_yaw:
			combatant.model.rotation.y = intent.face_yaw   # first person: aim with the view
		elif intent.move_dir != Vector3.ZERO:
			combatant.movement.face_direction(intent.move_dir, delta)
	combatant.movement.move_forward(_attack.lunge_speed if active else 0.0, delta)

	_update_strikes(active)

	# Buffer a light press for the next combo hit.
	if not _heavy and intent.attack_light and progress >= BUFFER_FROM:
		_queued = true

	if _queued and progress >= _attack.combo_window and _try_next_hit():
		return

	if progress >= 1.0:
		machine.transition(&"Idle")


## Starts the next combo hit, if there is one and we can pay for it.
func _try_next_hit() -> bool:
	var weapon := combatant.weapon
	if _combo_index + 1 >= weapon.combo.size():
		return false
	if not combatant.stamina.try_spend(weapon.stamina_light):
		return false

	_combo_index += 1
	_start_attack()
	return true

# switches the weapon's hitbox on when the blade starts sweeping and off when it stops
func _update_strikes(active: bool) -> void:

	var strikes:= combatant.strikes
	if active and not strikes.active:
		var weapon := combatant.weapon
		var base := weapon.heavy_damage if _heavy else weapon.light_damage
		strikes.activate(roundi(base * _attack.damage_mult), _attack.hand, _attack.each_weapon_hits)
	elif not active and strikes.active:
		strikes.deactivate()

## True before the blade can hit: the moment to react. (before the blade starts its active attack movement)
func in_windup() -> bool:
	var progress := _elapsed / _length
	return progress < _attack.active_start


## Seconds until the blade can hit.
func time_to_active() -> float:
	return maxf(_attack.active_start * _length - _elapsed, 0.0)



## Is this the moment to press for the next hit of the combo?
func accepts_next() -> bool:
	return not _heavy and not _queued and _elapsed / _length >= BUFFER_FROM