class_name ParkourState
extends State

const CHEST := 1.2   # metres above the feet


func try_traverse() -> bool:
	var body := combatant
	var feet : Vector3 = body.global_position
	var into: Vector3 = body.facing()
	var in_air: bool = not body.is_on_floor()
	var ledge: SurfaceSensor.Ledge = body.sensor.find_ledge(feet,into,0.4,2.0,in_air)
	if ledge:
		# Caught an edge above head height: hang from it.
		if in_air and ledge.height > 1.4 and try_hang(ledge.top.y, into):
			return true
		if ledge.can_vault and ledge.height <= 1.2 and body.is_on_floor():
			go_over(ledge,into,false)
			return true
		if ledge.can_stand:
			go_onto(ledge, into)
			return true
	var right: Vector3 = into.cross(Vector3.UP).normalized()
	var wall: SurfaceSensor.Wall = body.sensor.find_wall(feet + Vector3.UP * CHEST, into, right, Vector3.UP)
	if wall and wall.normal.y < SurfaceSensor.WALKABLE and body.stamina.value > 15.0:
		machine.transition(&"Climb", {"normal": wall.normal})
		return true
	return false

## Hangs from the edge at this height. false = there's nothing to hold.
func try_hang(edge_y: float, into: Vector3) -> bool:
	var at: Vector3 = combatant.global_position
	at.y = edge_y
	var edge: SurfaceSensor.Edge = combatant.sensor.find_edge(at, into)
	if edge:
		machine.transition(&"Hang", {"edge": edge})
		return true
	return false



## Vaults over an obstacle, to the ground behind it.
func go_over(ledge: SurfaceSensor.Ledge, into: Vector3, free_hands: bool) -> void:
	machine.transition(&"Traverse", {
		"kind": &"vault", "to": ledge.vault_point, "top_y": ledge.top.y,
		"into": into, "hands_free": free_hands})



## Pulls up to stand on top of a ledge.
func go_onto(ledge: SurfaceSensor.Ledge, into: Vector3) -> void:
	machine.transition(&"Traverse", {
		"kind": &"mantle", "to": ledge.stand_point, "into": into, "hands_free": true})