class_name InventoryPage
extends PanelContainer
## The inventory screen: a grid on the left, details of one item on the right.

const COLUMNS := 5

var _inventory: Inventory
var _cells: Array[ItemCell] = []
var _name: Label
var _details: Label

## Builds the page once. GameMenus calls this.
func setup(player: Combatant) -> void:
	_inventory = Inventory.of(player)
	add_theme_stylebox_override("panel", UiKit.box())
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	add_child(columns)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	columns.add_child(grid)
	for k in _inventory.capacity:
		var cell := ItemCell.new()
		cell.mouse_entered.connect(cell.grab_focus)
		cell.focus_entered.connect(_show_details.bind(cell))
		cell.pressed.connect(_on_pressed.bind(cell))
		grid.add_child(cell)
		_cells.append(cell)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(300, 0)
	columns.add_child(side)
	_name = UiKit.label(24, UiKit.ACCENT)
	side.add_child(_name)
	_details = UiKit.label(16)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.custom_minimum_size = Vector2(300, 0)
	_details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(_details)
	var help := UiKit.label(14, UiKit.DIM)
	help.text = "Click: use\n1-8: put in a quick slot"
	side.add_child(help)
	_inventory.changed.connect(refresh)

## Copies the inventory into the cells.
func refresh() -> void:
	for k in _cells.size():
		if k < _inventory.stacks.size():
			var stack := _inventory.stacks[k]
			var slot := _inventory.quick.find(stack.item)
			_cells[k].show_item(stack.item, stack.count, str(slot + 1) if slot != -1 else "")
		else:
			_cells[k].show_item(null)

## Called when the page opens.
func open() -> void:
	refresh()
	_cells[0].grab_focus()
	_show_details(_cells[0])

## Name and description of the item under the mouse.
func _show_details(cell: ItemCell) -> void:
	_name.text = cell.item.display_name if cell.item else ""
	_details.text = cell.item.description if cell.item else ""

## A click uses the item.
func _on_pressed(cell: ItemCell) -> void:
	if cell.item:
		_inventory.use(cell.item)

## 1 to 8 puts the item under the mouse in that quick slot.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var cell := get_viewport().gui_get_focus_owner() as ItemCell
	for k in Inventory.QUICK_SLOTS:
		if event.is_action_pressed("quick_%d" % (k + 1)) and cell and cell.item:
			_inventory.assign(k, cell.item)
			get_viewport().set_input_as_handled()
