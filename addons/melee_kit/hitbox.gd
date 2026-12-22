class_name Hitbox
extends Area3D
## The hitting area of one held item. StrikeRig makes these; never place one.

signal touched(hurtbox: Hurtbox, hitbox: Hitbox)


var damage: int = 0
var source: Node3D

func _init() -> void:
	monitoring = false
	monitorable = false
	area_entered.connect(_on_area_entered)

## Cover the line from a to b (in the item's own space) with a capsule.
func fit_span(a: Vector3, b: Vector3, radius: float) -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = a.distance_to(b) + radius * 2.0
	var shape_node := CollisionShape3D.new()
	shape_node.shape = capsule
	add_child(shape_node)
	var direction: Vector3 = (b - a).normalized()
	transform = Transform3D(Basis(Quaternion(Vector3.UP, direction)), (a + b) * 0.5)

func _on_area_entered(area:Area3D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox:
		touched.emit(hurtbox,self)


func activate(damage:int) -> void:
	self.damage = damage
	set_deferred("monitoring", true)

func deactivate() -> void:
	set_deferred("monitoring", false)