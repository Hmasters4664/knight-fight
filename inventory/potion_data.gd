class_name PotionData
extends ItemData
## A drink that restores health, mana, or both.

@export var health: int = 0
@export var mana: float = 0.0



## Drinks it, unless that would be a waste.
func use(by: Combatant) -> bool:
	var pool := by.get_node_or_null(^"Mana") as ManaComponent
	var needs_health := health > 0 and by.health.hp < by.health.max_hp
	var needs_mana := mana > 0.0 and pool != null and pool.value < pool.max_mana
	if not needs_health and not needs_mana:
		GameEvents.say("You don't need that now.")
		return false
	by.health.heal(health)
	if pool:
		pool.restore(mana)
	return true