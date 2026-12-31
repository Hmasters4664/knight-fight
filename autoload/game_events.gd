extends Node
## Autoload "GameEvents": news that anyone may send and anyone may listen to.

signal message(text: String)
signal noise_made(at: Vector3, radius: float, source: Node3D)
signal fact_added(fact: StringName, count: int)

## What has happened so far, for example &"opened:cellar" -> 1. Quests read this later.
var facts: Dictionary = {}


## Shows a short line of text on the screen.
func say(text: String) -> void:
	message.emit(text)


## Tells every guard that something made a sound here. radius = how far it carries.
func make_noise(at: Vector3, radius: float, source: Node3D = null) -> void:
	noise_made.emit(at, radius, source)


## Writes down that something happened. An empty fact is ignored.
func add_fact(fact: StringName) -> void:
	if fact == &"":
		return
	facts[fact] = fact_count(fact) +1
	fact_added.emit(fact, facts[fact])

func fact_count(fact: StringName) -> int:
	return facts.get(fact, 0)