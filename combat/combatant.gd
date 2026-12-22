class_name Combatant
extends CharacterBody3D

@export var team_id: int = 0
var intent := CombatIntent.new()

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

func _ready() -> void:
	hurtbox.hit_received.connect(_on_hit_received)
	health.depleted.connect(func() -> void: state_machine.transition(&"Dead"))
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
	animation._update_animation(velocity, intent.lock_on != null or intent.use_face_yaw, delta)


func _on_hit_received(from: Hitbox) -> void:
	if state_machine.current_state.name == &"Dead":
		return
	health.take_damage(from.damage)
	if health.hp > 0:
		state_machine.transition(&"Stagger", {"duration": 0.4})
