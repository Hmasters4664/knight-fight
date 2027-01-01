class_name HUD
extends CanvasLayer
## Everything you see while playing. Built in code, driven by signals. Child of the player.

var _prompt: Label
var _hold_bar: ProgressBar
var _target: Interactable
var _message: Label
var _message_tween: Tween
var _last_hp := 0
var mana_bar: StatBar   # powers make it flash when there is too little

@onready var player := get_parent() as Combatant

## Builds the widgets, then connects them.
func _ready() -> void:
	if not player.is_node_ready():
		await player.ready   # children are ready before their parent
	_build_prompt()
	_build_message()
	_build_quick_bar()
	_build_bars()
	_build_hurt_flash()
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

## Health, mana and stamina, bottom left.
func _build_bars() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	column.offset_left = 28.0
	column.offset_top = -82.0
	var health := StatBar.new(Color(0.78, 0.18, 0.16))
	mana_bar = StatBar.new(Color(0.25, 0.45, 0.95))
	var stamina := StatBar.new(Color(0.80, 0.75, 0.45), Vector2(220, 6))
	for bar: StatBar in [health, mana_bar, stamina]:
		column.add_child(bar)
	player.health.changed.connect(health.show_value)
	player.stamina.changed.connect(stamina.show_value)
	(player.get_node(^"Mana") as ManaComponent).changed.connect(mana_bar.show_value)

## A red veil over the screen that appears for a moment when we lose health.
func _build_hurt_flash() -> void:
	var veil := ColorRect.new()
	veil.color = Color(0.6, 0.0, 0.0)
	veil.modulate.a = 0.0
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	move_child(veil, 0)   # behind the other widgets
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_last_hp = player.health.max_hp
	player.health.changed.connect(func(hp: int, _maximum: int) -> void:
		if hp < _last_hp:
			veil.modulate.a = 0.35
			create_tween().tween_property(veil, "modulate:a", 0.0, 0.5)
		_last_hp = hp)
