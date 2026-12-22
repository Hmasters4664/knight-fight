class_name StanceSwitcher
extends RefCounted


## Swaps the looping clips in an AnimationTree to a StanceData's without touching
## the graph. Build the tree with the base stance's clips; every Animation node
## that plays one of them is remembered with its slot.

var _nodes: Array[AnimationNodeAnimation] = []
var _slots: Array[StringName] = []
var _base_clips: Array[StringName] = []

func _init(tree_root: AnimationNode, base: StanceData)-> void:
	_collect(tree_root, base)

func _collect(node: AnimationNode, base: StanceData) -> void:
	if node is AnimationNodeAnimation:
		var anim_node: AnimationNodeAnimation = node
		var slot: StringName = base.slot_of(anim_node.animation)
		if slot != "":
			_nodes.append(anim_node)
			_slots.append(slot)
			_base_clips.append(anim_node.animation)
	elif node is AnimationNodeBlendSpace1D:
		var blend_node: AnimationNodeBlendSpace1D = node
		for i in blend_node.get_blend_point_count():
			_collect(blend_node.get_blend_point_node(i), base)
	elif node is AnimationNodeBlendSpace2D:
		var blend_node2: AnimationNodeBlendSpace2D = node
		for i in blend_node2.get_blend_point_count():
			_collect(blend_node2.get_blend_point_node(i), base)
	else:

		# Blend trees and state machines keep their children in properties
		# named "nodes/<name>/node" or "states/<name>/node"
		for property in node.get_property_list():
			var property_name : String = property.name
			if property_name.ends_with("/node") and (property_name.begins_with("nodes/") or property_name.begins_with("states/")):
				var child_node: AnimationNode = node.get(property_name)
				if child_node:
					_collect(child_node, base)


func apply(stance: StanceData) -> void:
	for k in _nodes.size():
		var wanted: StringName = stance.clip(_slots[k]) if stance else &""
		_nodes[k].animation = wanted if wanted != &"" else _base_clips[k]
