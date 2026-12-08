class_name Combatant
extends CharacterBody3D

@export var team_id: int = 0
var intent := CombatIntent.new()

@onready var model: Node3D = $Model
@onready var controller: Controller = $Controller
@onready var movement: MovementComponent = $Movement
@onready var health: HealthComponent = $Health
@onready var stamina: StaminaComponent = $Stamina
@onready var animation: AnimationController = $AnimationController


func _physics_process(delta: float) -> void:
	controller.update_intent(intent, delta)
	movement.move(intent, delta)
	animation._update_animation(velocity, intent.lock_on != null or intent.use_face_yaw, delta)
	if intent.attack_light:
		animation.fire_action() # temporary: Day 8 moves this into the Attack state
