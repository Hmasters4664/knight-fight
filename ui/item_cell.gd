class_name ItemCell
extends Button
## One square that shows an item: icon or colour, count, and a small corner text.

var item: ItemData
var _picture: TextureRect
var _tint: ColorRect
var _count: Label
var _corner: Label

## Builds an empty cell of this size.
func _init(side: float = 76.0) -> void:
	custom_minimum_size = Vector2(side, side)
	focus_mode = Control.FOCUS_ALL
	add_theme_stylebox_override("normal", UiKit.box(Color(1, 1, 1, 0.06)))
	add_theme_stylebox_override("hover", UiKit.box(Color(1, 1, 1, 0.12), UiKit.ACCENT))
	add_theme_stylebox_override("focus", UiKit.box(Color.TRANSPARENT, UiKit.ACCENT))
	_tint = ColorRect.new()
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for layer: Control in [_tint, _picture]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(side * 0.24))
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count = UiKit.label(14)
	add_child(_count)
	_count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 5)
	_count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_count.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_corner = UiKit.label(12, UiKit.DIM)
	add_child(_corner)
	_corner.position = Vector2(5, 2)

## Shows an item, or an empty square for null.
func show_item(new_item: ItemData, count: int = 0, corner: String = "") -> void:
	item = new_item
	_tint.visible = item != null and item.icon == null
	_picture.texture = item.icon if item else null
	if item:
		_tint.color = item.color if count > 0 else item.color * Color(1, 1, 1, 0.25)
	_count.text = str(count) if item and item.max_stack > 1 else ""
	_corner.text = corner
