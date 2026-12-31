class_name HUD
extends CanvasLayer
## Everything you see while playing. Built in code, driven by signals. Child of the player.

var _prompt: Label
var _hold_bar: ProgressBar
var _target: Interactable
var _message: Label
var _message_tween: Tween

@onready var player := get_parent() as Combatant

## Builds the widgets, then connects them.
func _ready() -> void:
	_build_prompt()
	_build_message()
	_build_quick_bar()
	var interactor := player.get_node(^"Interactor") as Interactor
	interactor.focus_changed.connect(_on_focus_changed)
	interactor.hold_changed.connect(_on_hold_changed)
	GameEvents.message.connect(show_message)

## Text under the crosshair, with a bar for actions you hold.
func _build_prompt() -> void:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.offset_top = 40.0
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt = UiKit.label(18)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_prompt)
	_hold_bar = ProgressBar.new()
	_hold_bar.show_percentage = false
	_hold_bar.max_value = 1.0
	_hold_bar.custom_minimum_size = Vector2(160, 6)
	_hold_bar.visible = false
	box.add_child(_hold_bar)

## A line of news near the top of the screen.
func _build_message() -> void:
	_message = UiKit.label(20)
	add_child(_message)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_message.offset_top = 90.0
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.modulate.a = 0.0

## Remembers what we're looking at.
func _on_focus_changed(target: Interactable) -> void:
	_target = target

## Writes "[F] Open" every frame, because a prompt can change while you look at it.
func _process(_delta: float) -> void:
	_prompt.text = "" if not is_instance_valid(_target) \
			else "[%s] %s" % [UiKit.key_name(&"interact"), _target.prompt]

## Fills the bar while you hold the key.
func _on_hold_changed(ratio: float) -> void:
	_hold_bar.visible = ratio > 0.0
	_hold_bar.value = ratio

## Fades a message in and out.
func show_message(text: String) -> void:
	_message.text = text
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_property(_message, "modulate:a", 1.0, 0.15)
	_message_tween.tween_interval(2.5)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.6)

## The quick slots, at the bottom of the screen.
func _build_quick_bar() -> void:
	var bar := QuickBar.new()
	add_child(bar)
	bar.setup(player)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_top = -66.0
	bar.offset_bottom = -20.0
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
