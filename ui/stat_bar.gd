class_name StatBar
extends Control
## A bar that drops at once and leaves a pale chunk behind, so you see what you lost.

var _color := Color.WHITE
var _ratio := 1.0
var _chunk := 1.0
var _flash := 0.0

## Sets the colour and size.
func _init(color: Color = Color.WHITE, bar_size: Vector2 = Vector2(220, 14)) -> void:
	_color = color
	custom_minimum_size = bar_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Matches the `changed` signal of health, mana and stamina.
func show_value(value: float, maximum: float) -> void:
	_ratio = value / maximum
	_chunk = maxf(_chunk, _ratio)

## Blinks red: "you can't afford that".
func flash() -> void:
	_flash = 1.0

## Lets the chunk shrink towards the real value.
func _process(delta: float) -> void:
	_chunk = move_toward(_chunk, _ratio, delta * 0.5)
	_flash = move_toward(_flash, 0.0, delta * 3.0)
	queue_redraw()

## Background, chunk, then the bar itself.
func _draw() -> void:
	draw_rect(Rect2(Vector2(-2, -2), size + Vector2(4, 4)), Color(0, 0, 0, 0.6).lerp(Color.RED, _flash))
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * _chunk, size.y)), Color(1, 1, 1, 0.45))
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * _ratio, size.y)), _color)
