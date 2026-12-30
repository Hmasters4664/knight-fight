@tool
class_name CliffMaker
extends StaticBody3D
## Builds a jagged, climbable cliff that faces +Z, with shelves to rest on.

@export var width: float = 14.0
@export var height: float = 15.0
@export var step: float = 0.6            ## size of one facet
@export var roughness: float = 0.5       ## how far rocks stick out
@export var lean: float = 0.12           ## metres back per metre up
@export var shelf_every: float = 4.0     ## metres between shelves
@export var shelf_depth: float = 0.9
@export var noise_seed: int = 1
@export_tool_button("Rebuild") var rebuild_button := build

var _noise := FastNoiseLite.new()

## Builds the cliff when the scene loads.
func _ready() -> void:
	build()

## Removes the old cliff, then makes a new mesh and its collision shape.
func build() -> void:
	for child in get_children():
		child.free()
	_noise.seed = noise_seed
	_noise.frequency = 0.25

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)   # flat facets, like broken rock
	var cols: int = ceili(width / step)
	var rows: int = ceili(height / step)
	for c in cols:
		for r in rows:
			_quad(st, _point(c, r), _point(c, r + 1), _point(c + 1, r + 1), _point(c + 1, r))
		# A flat top to stand on.
		var a: Vector3 = _point(c, rows)
		var b: Vector3 = _point(c + 1, rows)
		_quad(st, a, a - Vector3(0.0, 0.0, 6.0), b - Vector3(0.0, 0.0, 6.0), b)
	st.generate_normals()

	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = st.commit()
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color(0.45, 0.43, 0.4)
	mesh_node.material_override = rock
	add_child(mesh_node)

	var shape_node := CollisionShape3D.new()
	shape_node.shape = mesh_node.mesh.create_trimesh_shape()
	add_child(shape_node)
	collision_layer = 1 | 64   # World and Climbable

## One corner of the rock face: noise pushes it in or out, shelves step it back.
func _point(c: int, r: int) -> Vector3:
	var x: float = c * step - width * 0.5
	var y: float = r * step
	var z: float = _noise.get_noise_2d(x, y) * roughness * 2.0
	z -= y * lean + floorf(y / shelf_every) * shelf_depth
	return Vector3(x, y, z)

# Two triangles, clockwise as seen from outside.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v: Vector3 in [a, b, c, a, c, d]:
		st.add_vertex(v)