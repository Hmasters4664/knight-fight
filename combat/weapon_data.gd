class_name WeaponData
extends Resource


enum Grip {ONE_HANDED_SHIELD, TWO_HANDED, DUAL_WIELD, ONE_HANDED}
@export var display_name: String = "Arming Sword"
@export var grip: Grip = Grip.ONE_HANDED_SHIELD
@export var mesh: PackedScene

@export_group("Attack")
@export var light_damage: int = 18
@export var heavy_damage: int = 32
@export var stamina_light: float = 12.0
@export var stamina_heavy: float = 25.0
@export_range(0.5, 3.0, 0.05, "suffix:m")
var reach: float = 1.2
@export_range(0.5, 1.5, 0.05)
var attack_speed: float = 1.0
@export var combo: Array[AttackData] = []
@export var heavy_attack: AttackData

@export_group("Defense")
@export_range(30.0, 180.0, 5.0, "suffix:°")
var block_angle_degrees: float = 100.0
@export var block_stamina_multiplier: float = 1.0
@export var guard_damage_multiplier: float = 1.0
@export_range(0.05, 0.5, 0.01, "suffix:s")
var parry_window: float = 0.15
@export var stance: StanceData
@export var off_hand: PackedScene   ## a HeldItem for the other hand; empty = the shield rule
