class_name AIController
extends Controller

# Fights `target`: finds a path to it, picks an action ten times a second, reacts to swings.

enum Action { APPROACH, CIRCLE, ATTACK, BACK_OFF }

const THINK_INTERVAL: float = 0.1   # seconds between AI decision-making steps
const REPATH_INTERVAL: float = 0.25   # seconds between pathfinding updates
const MAX_ATTACKERS: int = 2   # max number of attckers swinging at the player at once

@export var target: Combatant
@export var profile: AIProfile

var agent: NavigationAgent3D
var _action: Action = Action.APPROACH
var _think_timer := randf() * THINK_INTERVAL   # randomize initial think timer to avoid all AIs thinking at the same time
var _repath_timer := 0.0
var _circle_sign := 1.0
var _combo_presses := 0
var _rest := 0.0
var _was_winding := false
var _block_starts_in := -1.0
var _block_hold := 0.0
var _blocking_for := 0.0


func _ready() -> void:
	super()
	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 0.3 # determines how close a guard has to get to one point on his path before he heads for the next one
	agent.target_desired_distance = 0.6 # determines how close a guard has to get to the target before considering it reached
	combatant.wall_min_slide_angle = 0.0 # Minimum angle (in radians) where the body is allowed to slide when it encounters a wall.
	combatant.add_child.call_deferred(agent)


## Fights the target, or stands still without one.
func update_intent(intent: CombatIntent, delta: float) -> void:
	clear_intent(intent)
	if target and target.is_alive() and agent.is_inside_tree():
		fight(intent,delta)


## Pressing an attack last one frame, so everything starts at "nothing". Movement is set again when needed.
func clear_intent(intent: CombatIntent) -> void:
	intent.attack_light = false
	intent.attack_heavy = false
	intent.dodge = false
	intent.block = false
	intent.lock_target = null
	intent.move_dir = Vector3.ZERO
	intent.sprint = false
	intent.use_face_yaw = false
	intent.aim_from = combatant.global_position + Vector3.UP * 1.6
	intent.aim_dir = combatant.facing()

## One frame of combat.
func fight(intent: CombatIntent, delta: float) -> void:
	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = THINK_INTERVAL
		_action = choose_action()
		if randf() < 0.05:
			_circle_sign = -_circle_sign # occasionally change circling direction

		if _action == Action.ATTACK and _combo_presses < profile.max_combo and _can_press():
			intent.attack_light = true
			_combo_presses +=1

	# Combo finished: step back from attacking for a moment.  Gives player time to attack

	_rest = maxf(_rest - delta, 0.0)

	if _combo_presses > 0 and combatant.state_machine.current.name != &"Attack" and not intent.attack_light:
		_combo_presses = 0
		_rest = randf_range(0.6, 1.6) * (1.5 - profile.aggression)
	
	_move(intent, delta)
	_update_reaction(intent,delta)
	var distance = _distance()
	intent.lock_target = target if distance < 8.0 else null
	intent.sprint = distance > 5.0


## Would an attack press count now? Early in a swing, the Attack state ignores it.
func _can_press() -> bool:
	pass	

## Walks to a point along the navmesh. Returns true when it has arrived.
func walk_to(point: Vector3, intent: CombatIntent, delta: float) -> bool:
	pass


## Metres to the target.
func _distance() -> float:
	pass

## Turns the chosen action into movement.
func _move(intent: CombatIntent, delta: float) -> void:
	pass

## Scores every possible action and returns the best one for right now.
func _choose_action() -> Action:
	pass


## How many of our friends are swinging at the same target right now.
func _others_attacking() -> int:
	pass


## Reacts to an incoming swing: parry, block, or fail to notice it.
func _update_reaction(intent: CombatIntent, delta: float) -> void:
	pass