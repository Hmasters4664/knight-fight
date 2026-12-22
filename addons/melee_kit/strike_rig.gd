class_name StrikeRig
extends Node
## Gives every item in a HandRig a hitbox and decides when each one can hit.
## Make it a direct child of the fighter. Knows nothing else about the game.


signal hit_landed(hurtbox: Hurtbox, hitbox: Hitbox)
enum Hand {MAIN, OFF, BOTH}
@export var hands: HandRig ## empty by default, will find the HandRig next to this node in the scene tree
@export_flags_3d_physics var hitbox_layer: int = 4    ## layer 3, Hitboxes
@export_flags_3d_physics var hurtbox_mask: int = 8    ## layer 4, Hurtboxes

var can_hit:= Callable()
var active := false

var _main_box: Hitbox
var _off_box: Hitbox
var _already_hit: Dictionary = {}
var _each_hits := false

func _ready() -> void:
	# No HandRig was assigned in the Inspector, so go looking for one.
	if hands == null:
		# Walk through every node that shares this node's parent (the fighter).
		for sibling in get_parent().get_children():
			# The first sibling that is a HandRig is the one we use.
			if sibling is HandRig:
				# Remember it.
				hands = sibling
				# Stop searching; one is enough.
				break
	# Still nothing after the search: report it so the setup mistake is obvious.
	if hands == null:
		push_error("StrikeRig could not find a HandRig sibling.")
		return
	# Rebuild the hitboxes whenever the HandRig equips or drops items.
	hands.items_changed.connect(_on_items_changed)


## Open the hitting window. each_hits: with BOTH, may each weapon hit the same target once?
func activate(damage: int, hand: Hand = Hand.MAIN, each_hits: bool = false) -> void:
	# New swing: forget everyone the previous swing hit.
	_already_hit.clear()
	# Store whether each weapon may hit the same target separately this swing.
	_each_hits = each_hits
	# Let _on_touched accept hits from now on.
	active = true
	# Get the hitbox(es) for the requested hand: main, off, or both.
	var boxes : Array[Hitbox] = _boxes_for(hand)
	# That hand holds nothing that can hit (no item, or no strike span).
	if boxes.is_empty():
		# Report it and stop; there is nothing to switch on.
		push_error("No hitboxes found for the specified hand.")
		return
	# Switch on each chosen hitbox.
	for box in boxes:
		# Give it the damage for this swing and start it detecting hurtboxes.
		box.activate(damage)

## Close it again. Safe to call at any time.
func deactivate() -> void:
	# Make _on_touched ignore any further contacts.
	active = false
	# Go through both hands' hitboxes, whichever exist.
	for box in _boxes_for(Hand.BOTH):
		# Stop the hitbox detecting hurtboxes.
		box.deactivate()

func _boxes_for(hand: Hand) -> Array[Hitbox]:
	# Start with an empty list of hitboxes.
	var boxes: Array[Hitbox] = []
	# MAIN or BOTH asked for, and the main-hand hitbox still exists: include it.
	if hand != Hand.OFF and is_instance_valid(_main_box):
		boxes.append(_main_box)
	# OFF or BOTH asked for, and the off-hand hitbox still exists: include it.
	if hand != Hand.MAIN and is_instance_valid(_off_box):
		boxes.append(_off_box)
	# Return whatever was found (may be empty).
	return boxes

# The old hitboxes were children of the old items, so they're freed with them.
func _on_items_changed(main: HeldItem, off: HeldItem) -> void:
	# Items changed mid-swing: close the hitting window so nothing lands by accident.
	active = false
	# Build a hitbox on the new main-hand item (null if there is none).
	_main_box = _make_hitbox(main)
	# Build a hitbox on the new off-hand item (null if there is none).
	_off_box = _make_hitbox(off)

func _make_hitbox(item: HeldItem) -> Hitbox:
	# Empty hand: no hitbox.
	if item == null:
		return null
	# Ask the item for the two end points of its hitting part, in its own space.
	var span : PackedVector3Array = item.striking_span()
	# The item has no hitting part (it can't strike): no hitbox.
	if span.is_empty():
		return null
	# Create a new hitbox area.
	var hitbox = Hitbox.new()
	# Give it a readable name in the scene tree.
	hitbox.name = "Hitbox"
	# Record which fighter owns it, so it never hits its own fighter.
	hitbox.source = get_parent() as Node3D
	# Put it on the Hitboxes physics layer.
	hitbox.collision_layer = hitbox_layer
	# Make it detect only areas on the Hurtboxes layer.
	hitbox.collision_mask = hurtbox_mask
	# Shape it as a capsule from one span end to the other, as thick as strike_radius.
	hitbox.fit_span(span[0],span[1],item.strike_radius)
	# When it touches a hurtbox, let _on_touched decide whether that counts.
	hitbox.touched.connect(_on_touched)
	# Attach it to the item so it moves with the weapon and is freed with it.
	item.add_child(hitbox)
	# Hand the new hitbox back to the caller.
	return hitbox


func _on_touched(hurtbox: Hurtbox, box: Hitbox) -> void:
	# Ignore the contact if no swing is in progress, or the hurtbox is our own fighter's.
	if not active or hurtbox.fighter == box.source:
		return
	# If the game set a can_hit rule and it rejects this target, ignore the contact.
	if can_hit.is_valid() and not can_hit.call(hurtbox):
		return
	# One swing hits each target once, or once per weapon when each_hits is on.
	# Key by target alone, or by target + weapon when each weapon may hit separately.
	var key: Array = [hurtbox, box if _each_hits else null]
	# This target (or target + weapon) was already hit this swing: ignore it.
	if _already_hit.has(key):
		return
	# Mark it as hit so later contacts in this swing are ignored.
	_already_hit[key] = true
	# Tell the hurtbox it was hit, passing the hitbox (which carries damage and source).
	hurtbox.receive_hit(box)
	# Tell listeners of this StrikeRig that a hit landed.
	hit_landed.emit(hurtbox,box)
