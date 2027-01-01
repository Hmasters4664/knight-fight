class_name DeathScreen
extends CanvasLayer
## Fades to black when the player dies, then waits for a key. Child of the player.

@export var delay: float = 1.5

var _shade: ColorRect
var _ready_for_key := false

@onready var player := get_parent() as Combatant

## Builds a hidden black screen and waits for the bad news.
func _ready() -> void:
	layer = 20
	_shade = ColorRect.new()
	_shade.color = Color.BLACK
	_shade.modulate.a = 0.0
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var text := UiKit.label(28)
	text.text = "You died.\n[%s] Try again" % UiKit.key_name(&"interact")
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shade.add_child(text)
	text.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	text.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if not player.is_node_ready():
		await player.ready   # children are ready before their parent
	player.health.depleted.connect(_on_died)

## Fades in, then starts listening for the key.
func _on_died() -> void:
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(_shade, "modulate:a", 1.0, 0.8)
	tween.tween_callback(func() -> void: _ready_for_key = true)

## Starts over.
func _unhandled_input(event: InputEvent) -> void:
	if _ready_for_key and event.is_action_pressed("interact"):
		_ready_for_key = false
		restart()

## Reloads the level. Day 29 replaces this with your last save.
func restart() -> void:
	GameEvents.facts.clear()
	get_tree().reload_current_scene()
