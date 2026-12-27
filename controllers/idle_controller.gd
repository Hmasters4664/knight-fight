class_name IdleController
extends Controller

@export var hold_block := false
@export var attack_every: float = 0.0   # seconds; 0 = never
@export var face: Combatant              # who to turn towards

var _timer := 0.0


## Drives the training dummy: block, face someone, or attack on a timer.
func update_intent(intent: CombatIntent, delta: float) -> void:
	intent.block = hold_block
	intent.lock_target = face
	intent.attack_light = false
	if attack_every > 0.0:
		_timer += delta
		if _timer >= attack_every:
			intent.attack_light = true
			_timer = 0.0

