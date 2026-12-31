class_name Interactor
extends Node
## Finds the Interactable we're looking at and uses it. Child of the player.

signal focus_changed(target: Interactable)
signal hold_changed(ratio: float)   # 0..1 while a hold action fills up

@export var reach: float = 2.2
@export_flags_3d_physics var mask: int = 1 | 2 | 128   ## World, Bodies, Props

var focus: Interactable
var _held_for := 0.0

@onready var body := get_parent() as Combatant


## Looks for a target, then handles a tap or a hold.
func _physics_process(delta: float) -> void:
	_set_focus(null if body.hands_busy or not body.is_alive() else _find())
	if focus == null:
		return
	if focus.hold_time <= 0.0:
		if body.intent.interact_pressed:
			focus.interact(body)
		return
	if not body.intent.interact:
		_set_hold(0.0)
		return
	_set_hold(_held_for + delta)
	if _held_for >= focus.hold_time:
		var target := focus
		_set_hold(0.0)
		target.interact(body)


## Casts one ray from the eyes along the view.
func _find() -> Interactable:
	var from := body.intent.aim_from
	var query := PhysicsRayQueryParameters3D.create(from, from + body.intent.aim_dir * reach, mask)
	query.exclude = [body.get_rid()]
	var hit :=  body.get_world_3d().direct_space_state.intersect_ray(query) 
	if hit.is_empty():
		return null
	return Interactable.on(hit.collider)


## Tells the HUD when we look at something else.
func _set_focus(target: Interactable) -> void:
	if target == focus:
		return
	focus = target
	_set_hold(0.0)
	focus_changed.emit(focus)

## Changes the hold timer and reports it.
func _set_hold(seconds: float) -> void:
	if seconds == _held_for:
		return
	_held_for = seconds
	hold_changed.emit(_held_for / focus.hold_time if focus and focus.hold_time > 0.0 else 0.0)