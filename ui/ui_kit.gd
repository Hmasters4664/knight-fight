class_name UiKit
extends RefCounted
## Small helpers, so every screen is built from the same pieces and looks the same.

const INK := Color(0.93, 0.90, 0.84)
const DIM := Color(0.93, 0.90, 0.84, 0.55)
const ACCENT := Color(0.85, 0.62, 0.30)
const PANEL := Color(0.09, 0.09, 0.11, 0.94)

## A text label, outlined so it's readable on any background.
static func label(font_size: int = 18, color: Color = INK) -> Label:
	var made := Label.new()
	made.add_theme_font_size_override("font_size", font_size)
	made.add_theme_color_override("font_color", color)
	made.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	made.add_theme_constant_override("outline_size", 5)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made

## A flat box style for panels and cells.
static func box(color: Color = PANEL, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(2 if border.a > 0.0 else 0)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(12)
	return style

## The key an action is bound to right now, for example "F".
static func key_name(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return OS.get_keycode_string((event as InputEventKey).physical_keycode)
	return "?"
