class_name Combatant
extends CharacterBody3D

@export var team_id: int = 0
var intent := CombatIntent.new()
var hands_busy := false   # carrying something: no sword, no block
var exposed := 1.0        # multiplies the damage of clean hits; above 1 = an opening


@export var weapon: WeaponData
@export var shield_scene: PackedScene = preload("res://combat/weapons/shield.tscn")
@onready var hands: HandRig = $Hands

@onready var model: Node3D = $Model
@onready var controller: Controller = $Controller
@onready var movement: MovementComponent = $Movement
@onready var health: HealthComponent = $Health
@onready var stamina: StaminaComponent = $Stamina
@onready var animation: AnimationController = $AnimationController
@onready var state_machine: StateMachine = $StateMachine
@onready var strikes: StrikeRig = $Strikes
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var sensor: SurfaceSensor = $Sensor

enum HitResult {CLEAN, BLOCKED, PARRIED}
signal hit_resolved(result: HitResult, attacker: Combatant)
signal landed(fall_speed: float)   # m/s, at the moment of touching the ground
var _hands_free := false
var crawling := false  # flat in a low gap: no sword, no jump 

func _ready() -> void:
	hurtbox.hit_received.connect(_on_hit_received)
	health.depleted.connect(func() -> void: state_machine.transition(&"Dead"))
	stamina.exhausted.connect(_on_stamina_exhausted)
	strikes.can_hit = func(hurtbx: Hurtbox) -> bool:
		var other := hurtbx.fighter as Combatant
		return other == null or other.team_id != team_id
	add_to_group(&"combatants")
	if weapon:
		equip(weapon)
	

func equip(new_weapon: WeaponData) -> void:
	weapon = new_weapon
	var off: PackedScene = weapon.off_hand
	if off == null and weapon.grip == WeaponData.Grip.ONE_HANDED_SHIELD:
		off = shield_scene
	var stance: StanceData = weapon.stance
	hands.hold(weapon.mesh, off, stance == null or stance.two_hands)
	animation.set_stance(stance)

func _physics_process(delta: float) -> void:
	controller.update_intent(intent, delta)
	state_machine.physics_update(delta)
	#set_hands_free(state_machine.current.hands_free)
	set_hands_free(state_machine.current.hands_free or hands_busy or crawling)
	animation.update_locomotion(velocity, intent.lock_target != null or intent.use_face_yaw, delta)
	# Climb and Hang share ClimbSpace. Hanging only goes sideways, so y stays 0.
	var state_name: StringName = state_machine.current.name
	var climb_input: Vector2 = intent.move_input
	if state_name == &"Hang":
		climb_input.y = 0.0
	animation.update_climb(state_name == &"Climb" or state_name == &"Hang", climb_input, delta)


## We were hit: work out the result, then apply what it costs.
func _on_hit_received(from: Hitbox) -> void:
	if state_machine.current.name == &"Dead":
		return
	var attacker: Combatant = from.source as Combatant
	var result := _resolve_hit(attacker)
	match result:
		HitResult.CLEAN:
			health.take_damage(roundi(from.damage * exposed))
			if health.hp > 0:
				state_machine.transition(&"Stagger", {"duration": 0.4})
		HitResult.BLOCKED:
			var stamina_cost: float = from.damage * weapon.block_stamina_multiplier * attacker.weapon.guard_damage_multiplier
			animation.play_action(animation.block_impact_clip)
			stamina.drain(stamina_cost)
		HitResult.PARRIED:
			attacker.stagger(1.1,2.0)
	print(HitResult.keys()[result])
	hit_resolved.emit(result, attacker)


## Is the attacker inside the angle this weapon can block
func is_in_block_cone(attacker_position: Vector3) -> bool:
	var to_attacker: Vector3 = attacker_position - global_position
	to_attacker.y = 0.0
	var player_facing := model.global_basis.z # the model faces +Z
	player_facing.y = 0.0
	var angle = rad_to_deg(player_facing.angle_to(to_attacker))
	return angle <= weapon.block_angle_degrees * 0.5


## Was it a clean hit, a block or a parry? Changes nothing itself.
func _resolve_hit(attacker: Combatant) -> HitResult:
	var block:= state_machine.current as BlockState
	if block == null or not is_in_block_cone(attacker.global_position):
		return HitResult.CLEAN
	if block.in_parry_window():
		return HitResult.PARRIED
	return HitResult.BLOCKED


## Knocks the knight off balance for a number of seconds. damage_mult: how open he is meanwhile.
func stagger(duration: float, damage_multiplier: float) -> void:
	if state_machine.current.name != &"Dead":
		state_machine.transition(&"Stagger", {"duration": duration})
		exposed = damage_multiplier

## Out of stamina while blocking: the guard breaks.
func _on_stamina_exhausted() -> void:
	if state_machine.current is BlockState:
		stagger(1.2, 1.5) # guard broken: long and punishable


## True while the knight can still fight.
func is_alive() -> bool:
	return state_machine.current.name != &"Dead"

## The way the knight faces, flat along the ground.
func facing() -> Vector3:
	var ahead: Vector3 = model.global_basis.z
	return Vector3(ahead.x, 0.0, ahead.z).normalized()


## Undo the lean from climbing, but keep the direction.
func stand_upright() -> void:
	var ahead: Vector3 = model.basis.z
	model.rotation = Vector3(0.0, atan2(ahead.x, ahead.z), 0.0)


## Put the weapons away, or take them out again.
func set_hands_free(on: bool) -> void:
	if on == _hands_free:
		return
	_hands_free = on
	if on:
		hands.clear()
	elif weapon:
		equip(weapon)	


## Is this knight about to strike? The AI watches for this.
func is_winding_up() -> bool:
	var attack_state := state_machine.current as AttackState
	return attack_state != null and attack_state.in_windup()


## Seconds until this knight's blade can hit. INF = not attacking.
func time_to_active() -> float:
	var a := state_machine.current as AttackState
	return a.time_to_active() if a else INF

## Is this knight's guard up?
func is_blocking() -> bool:
	return state_machine.current is BlockState