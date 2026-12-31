class_name GameMenus
extends CanvasLayer
## Opens one full-screen page at a time, and pauses the game behind it. Child of the player.

var _pages: Dictionary = {}   # action name -> page
var _open_page: Control
var _shade: ColorRect

@onready var player := get_parent() as Combatant

## Keeps running while the game is paused, and makes the pages.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0.55)
	_shade.visible = false
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_page(&"inventory", InventoryPage.new())

## Registers a page under the action that opens it.
func add_page(action: StringName, page: Control) -> void:
	page.visible = false
	add_child(page)
	page.call(&"setup", player)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	page.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pages[action] = page

## The same key opens and closes a page. Esc closes any page.
## _input runs before the buttons do. Otherwise Tab would only move to the next cell.
func _input(event: InputEvent) -> void:
	if _open_page and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()
		return
	for action: StringName in _pages:
		if event.is_action_pressed(action):
			if _open_page == _pages[action]:
				close()
			else:
				open(action)
			get_viewport().set_input_as_handled()

## Shows one page, pauses the game and frees the mouse.
func open(action: StringName) -> void:
	if not player.is_alive():
		return
	if _open_page:
		_open_page.visible = false
	_open_page = _pages[action]
	_open_page.visible = true
	_open_page.call(&"open")
	_shade.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## Back to the game.
func close() -> void:
	if _open_page:
		_open_page.visible = false
	_open_page = null
	_shade.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
