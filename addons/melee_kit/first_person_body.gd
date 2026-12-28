class_name FirstPersonBody
extends Node

## Lets you see your own body in first person without seeing the inside of your head.
##
## In first person, the whole body only casts shadows, and a copy without the head
## and neck is drawn. Works on any skinned model with humanoid bone names
## (Neck, Head, LeftHand, RightHand).
##
## How to use it: add this node, call [method setup] once when the skeleton is ready,
## then call [method set_active] every time the view changes.

# WHAT TO EDIT WHEN YOU CHANGE THE FIRST-PERSON CAMERA
#
# This script only decides which parts of the body are drawn. The camera itself
# lives in controllers/camera_rig.gd.
#
#   What you want                          Where to change it
#   -------------------------------------  ------------------------------------------
#   Eye height                             toggle_view(): "position:y" (1.65)
#   Eyes further forward or back           toggle_view(): camera "position:z" (-0.2,
#                                          more negative = further forward)
#   Speed of the view change               toggle_view(): the 0.25 second durations
#   How far you can look down              first_person_min_pitch_deg (-45)
#   How far you can look up                first_person_max_pitch_deg (70)
#   Less camera shake in first person      _update_shake(): shake *= 0.4
#   See only the arms                      show_body = false (this script)
#   Chest or shoulders block the view      also_hide (this script), or move the
#                                          camera further forward
#   Hide more or less than the neck        _find_shown_bones() (this script)
#
# After moving the camera or letting it look further down, look straight down in game.
# If you see inside the collar or chest, move the camera forward or add to also_hide.
#
# To connect it: camera_rig.gd currently hides the head with HeadHider. Create this
# node and call setup(skeleton) in its _ready(), and call set_active(first_person) in
# toggle_view(). Take HeadHider out then: it shrinks the neck bone on the shared
# skeleton, so the full body would cast a shadow without a head.

## true = draw the body without head and neck. false = draw only the arms.
## Set it before [method setup]; changing it later has no effect.
@export var show_body := true
## Extra bones to cut, e.g. UpperChest. Only the named bone is cut, not its children,
## so cutting UpperChest keeps the arms. Used only when show_body is true.
## Set it before [method setup]. A misspelled name is ignored without a warning.
@export var also_hide : Array[StringName] = []

var _bodies: Array[MeshInstance3D] = [] # the original meshes
var _copies: Array[MeshInstance3D] = [] # the cut copies, seen only in first person
var _normal_shadow: Array[int] = [] # each original's shadow setting, same order as _bodies


## Returns the two upper-arm bones, found by walking up from the hands:
## hand -> lower arm -> upper arm. A side with no hand bone is skipped.
##
## Edit this if your model names its hands differently, or has extra twist bones
## between the hand and the upper arm (then two steps up is not far enough).
static func upper_arms(skeleton: Skeleton3D) -> Array[int]:
	var found: Array[int] = []
	for side: String in ["Left", "Right"]:
		var hand_bone: int = skeleton.find_bone(side + "Hand")
		if hand_bone == -1:
			continue
		var lower_arm: int = skeleton.get_bone_parent(hand_bone)
		var upper_arm: int = skeleton.get_bone_parent(lower_arm) if lower_arm != -1 else -1
		if upper_arm != -1:
			found.append(upper_arm)
	return found


## Call once: makes the cut copy of every mesh under the skeleton. The copies start
## hidden, so nothing looks different until [method set_active] is called with true.
##
## Don't call it twice: it would also copy the copies. Meshes added later, such as new
## armour, are not picked up.
##
## Edit this to leave some meshes alone. Every mesh found here becomes shadow-only in
## first person, but only skinned ones get a visible copy. So a sword or helmet that is
## attached under the skeleton disappears from view unless you skip it here.
func setup(skeleton: Skeleton3D) -> void:
	var shown: Dictionary = _find_shown_bones(skeleton)
	for node in skeleton.find_children("*","MeshInstance3D", true, false):
		var body: MeshInstance3D = node as MeshInstance3D
		_bodies.append(body)
		_normal_shadow.append(body.cast_shadow)
		var copy: MeshInstance3D = _copy_part(body,skeleton,shown)
		if copy:
			_copies.append(copy)


## Switches the view. true = first person: the originals only cast shadows and the
## copies are drawn. false = third person: the originals are back to normal and the
## copies are hidden.
##
## The switch is instant, but the camera takes 0.25 seconds to move. If you see the
## body lose its head on the way in, call this later in the camera tween.
func set_active(on: bool) -> void:
	for k in _bodies.size():
		if on:
			_bodies[k].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		else:
			_bodies[k].cast_shadow = _normal_shadow[k] as GeometryInstance3D.ShadowCastingSetting

	for copy in _copies:
		copy.visible = on


## Decides which parts of the body you can see in first person. Returns a Dictionary
## used as a set: a bone index that is a key in it is shown, any other is hidden.
##
## This is the main function to edit to show or hide different body parts:
## - show_body false: only the upper arms and everything below them are shown.
## - show_body true: everything is shown except the neck and all below it (head, eyes,
##   jaw), and except the bones in also_hide.
## To keep the neck and cut only the head, look for "Head" first instead of "Neck".
func _find_shown_bones(skeleton: Skeleton3D) -> Dictionary:
	var shown: Dictionary = {}
	if not show_body:
		for upper_arm in upper_arms(skeleton):
			for bone in _with_children(skeleton, upper_arm):
				shown[bone] = true

		return shown

	for bone in skeleton.get_bone_count():
		shown[bone] = true

	var neck: int = skeleton.find_bone("Neck")
	if neck == -1:
		neck = skeleton.find_bone("Head")
	if neck == -1:
		push_warning("FirstPersonBody: no Neck or Head bone, so the head can't be hidden")

	else:
		for bone in _with_children(skeleton,neck):
			shown.erase(bone)
	for bone_name in also_hide:
		shown.erase(skeleton.find_bone(bone_name))
	return shown


## Returns a bone and everything below it: children, grandchildren and so on.
## The list grows while the loop walks through it, so every level gets visited.
## You shouldn't need to edit this for camera changes.
func _with_children(skeleton: Skeleton3D, start: int) -> Array[int]:
	var result: Array[int] = [start]
	var k := 0
	while k < result.size():
		for child in skeleton.get_bone_children(result[k]):
			result.append(child)

		k+= 1
	return result


## Copies one mesh, keeping only the triangles that move with the shown bones.
## The copy uses the same skeleton, so it plays the same animations as the original.
## Returns null if the mesh is not an ArrayMesh (e.g. a BoxMesh).
##
## Things you may want to edit:
## - shown_weight > 0.5: where the cut goes. Higher cuts away more around the neck,
##   lower keeps more of it.
## - extra_cull_margin: raise it if the arms or body vanish at the edges of the screen.
## - copy.layers (not set here): set it to draw the copy on its own render layer.
##
## Blend shapes and the mesh's automatic LODs are not copied. Materials are taken when
## this runs, so changing the original's material later won't change the copy.
func _copy_part(body: MeshInstance3D, skeleton: Skeleton3D, shown: Dictionary) -> MeshInstance3D:
	var source: ArrayMesh = body.mesh as ArrayMesh
	if source == null:
		return null
	var part := ArrayMesh.new()
	# A surface is the part of a mesh that uses one material. Cut each one separately.
	for surface in source.get_surface_count():
		if source.surface_get_primitive_type(surface)!= Mesh.PRIMITIVE_TRIANGLES:
			continue
		var data: Array = source.surface_get_arrays(surface)
		if data[Mesh.ARRAY_BONES] == null or data[Mesh.ARRAY_WEIGHTS] == null:
			continue #not skinned eg helmet

		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = data[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]

		var per_vertex: int = int(float(bones.size())/ vertices.size()) # bones per vertex: 4 or 8

		# Keep a vertex if the shown bones move it more than the hidden ones do.
		var keep := PackedByteArray()
		keep.resize(vertices.size())
		for vertex in vertices.size():
			var shown_weight := 0.0
			for j in per_vertex:
				var slot: int = vertex * per_vertex + j
				if weights[slot] > 0.0 and shown.has(_skin_bone(body.skin, skeleton, bones[slot])):
					shown_weight  += weights[slot]
			keep[vertex] = 1 if shown_weight > 0.5 else 0


		# Keep only the triangles whose three corners are all kept.
		# Every three indices make one triangle. A mesh without an index list uses its
		# vertices in order, so build that list first.
		var indices := PackedInt32Array()
		if data[Mesh.ARRAY_INDEX] != null:
			indices = data[Mesh.ARRAY_INDEX]
		
		else:
			for vertex in vertices.size():
				indices.append(vertex)
		var kept := PackedInt32Array()
		for triangle in range(0, indices.size() - 2, 3):
			if keep[indices[triangle]] and keep[indices[triangle + 1]] and keep[indices[triangle + 2]]:
				kept.append(indices[triangle])
				kept.append(indices[triangle + 1])
				kept.append(indices[triangle + 2])
		if kept.is_empty():
			continue

		# Reuse all the original vertex data and replace only the triangle list.
		data[Mesh.ARRAY_INDEX] = kept
		# Drop the custom channels: they would need extra format flags to be copied.
		for c in range(Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM3 + 1):
			data[c] = null
		var flags: int = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per_vertex == 8 else 0
		part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data, [],{}, flags)
		part.surface_set_material(part.get_surface_count() - 1, body.get_active_material(surface))
	if part.get_surface_count() == 0:
		return null

	var copy := MeshInstance3D.new()
	copy.name = body.name + "_FirstPerson"
	copy.mesh = part
	copy.skin = body.skin
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # the body casts it
	copy.extra_cull_margin = 1.0 # metres; stops it vanishing when the camera is this close
	copy.visible = false # set_active(true) shows it
	body.get_parent().add_child(copy)
	copy.transform = body.transform
	copy.skeleton = copy.get_path_to(skeleton)
	return copy


## A mesh numbers its bones through its Skin; turn that number into a skeleton bone.
## With no Skin, the number is already the skeleton's. If the Skin stores names, look the
## bone up by name (-1 if it's missing, which counts as hidden). Otherwise the Skin
## stores the bone's index.
## You shouldn't need to edit this for camera changes.
func _skin_bone(skin: Skin, skel: Skeleton3D, bind: int) -> int:
	if skin == null:
		return bind
	var bone_name: StringName = skin.get_bind_name(bind)
	if bone_name != &"":
		return skel.find_bone(bone_name)
	return skin.get_bind_bone(bind)