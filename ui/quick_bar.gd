class_name QuickBar
extends HBoxContainer
## The row of quick slots at the bottom of the HUD.

var _inventory: Inventory
var _cells: Array[ItemCell] = []

## Builds eight small cells and keeps them up to date.
func setup(player: Combatant) -> void:
	_inventory = Inventory.of(player)
	for k in Inventory.QUICK_SLOTS:
		var cell := ItemCell.new(46.0)
		cell.focus_mode = Control.FOCUS_NONE
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cell)
		_cells.append(cell)
	_inventory.changed.connect(refresh)
	refresh()

## Shows what's in each slot and how many are left.
func refresh() -> void:
	for k in _cells.size():
		var item := _inventory.quick[k]
		_cells[k].show_item(item, _inventory.count(item) if item else 0, str(k + 1))
