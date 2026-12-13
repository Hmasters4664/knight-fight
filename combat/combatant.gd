class_name Combatant
extends CharacterBody3D

@export var team_id: int = 0
var intent := CombatIntent.new()

@export var weapon: WeaponData
@export var shield_scene: PackedScene = preload("res://combat/weapons/shield.tscn")
@onready var hands: HandRig = $Model/Hands

@onready var model: Node3D = $Model
@onready var controller: Controller = $Controller
@onready var movement: MovementComponent = $Movement
@onready var health: HealthComponent = $Health
@onready var stamina: StaminaComponent = $Stamina
@onready var animation: AnimationController = $AnimationController
@onready var state_machine: StateMachine = $StateMachine

func _ready() -> void:
	if weapon:
		equip(weapon)

func equip(new_weapon: WeaponData) -> void:
	weapon = new_weapon
	var off: PackedScene = shield_scene if weapon.grip == WeaponData.Grip.ONE_HANDED_SHIELD else null
	hands.hold(weapon.mesh, off)

func _physics_process(delta: float) -> void:
	controller.update_intent(intent, delta)
	state_machine.physics_update(delta)
	animation._update_animation(velocity, intent.lock_on != null or intent.use_face_yaw, delta)
