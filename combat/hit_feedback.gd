class_name HitFeedback
extends Node


const SPARK := preload("res://combat/fx/hit_spark.tscn")

@export var clean_sounds: Array[AudioStream] = []
@export var block_sounds: Array[AudioStream] = []
@export var parry_sounds: Array[AudioStream] = []

## Listens to the hits of every knight in the scene.
func _ready() -> void:
	await get_tree().process_frame # wait until every knight has joined the group
	for node in get_tree().get_nodes_in_group(&"combatants"):
		var combatant := node as Combatant
		combatant.hit_resolved.connect(_on_hit_resolved.bind(combatant))


## Chooses the effects for a clean hit, a block or a parry.
func _on_hit_resolved(result: Combatant.HitResult, attacker: Combatant, defender: Combatant) -> void:
	var  point := defender.global_position + Vector3.UP * 1.3
	point += (attacker.global_position - defender.global_position).normalized() * 0.4
	match result:
		Combatant.HitResult.CLEAN:
			_play(point, Color(1.0, 0.6, 0.2), clean_sounds, 0.07, 0.35)
		Combatant.HitResult.BLOCKED:
			_play(point, Color(0.8, 0.9, 1.0), block_sounds,  0.04, 0.15)
		Combatant.HitResult.PARRIED:
			_play(point, Color(1.0, 1.0, 0.6), parry_sounds, 0.12, 0.5)




## Plays sparks, a sound, camera shake and a short freeze together.
func _play(point: Vector3, color: Color, sounds: Array[AudioStream], stop_time: float, trauma: float) -> void:
	var spark := SPARK.instantiate()
	spark.set_color(color)
	get_tree().current_scene.add_child(spark)
	spark.global_position = point
	if not sounds.is_empty():
		var player := AudioStreamPlayer3D.new()
		player.stream = sounds.pick_random()
		player.pitch_scale = randf_range(0.9, 1.1) # no two hits sound identical
		get_tree().current_scene.add_child(player)
		player.play()
		player.finished.connect(player.queue_free)

	var camera_rig := get_tree().get_first_node_in_group(&"camera_rig") as CameraRig
	if camera_rig:
		camera_rig.add_trauma(trauma)

	_hitstop(stop_time)

## Nearly freezes the game for a moment, so a hit feels heavy.
func _hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	# The last `true` makes this timer ignore time_scale, or it would take 20x longer.
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
