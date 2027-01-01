@tool
extends Node3D
## Builds the grey blockout of the embassy from embassy_layout.gd.
## It rebuilds on load; press "Rebuild" in the Inspector after editing the layout.

const Layout := preload("embassy_layout.gd")
const DOOR := preload("res://interaction/door.tscn")
const GRATE := preload("vent_grate.gd")
const WORLD_LAYER := 1
const CLIMBABLE_LAYER := 64   # project layer 7, "Climbable"
const CLIMB_T := 0.12         # thickness of a climbable strip
const DUCT_DEPTH := 1.5       # crawlway floor below the floor above; leaves 1.2 m clear

const WALL_T := 0.4
const EXT_T := 1.0
const SLAB_T := 0.3
const HATCH := 1.2

@export var show_room_labels := true
@export var room_lights := true
@export_tool_button("Rebuild") var rebuild_action := rebuild

var _mats: Dictionary = {}
var _climb: StaticBody3D
var _body: StaticBody3D
var _level_root: Node3D
var _door_count := 0
var _grate_count := 0
var _wall_vent_count := 0

func _ready() -> void:
	rebuild()

func rebuild() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_mats.clear()
	_door_count = 0
	_grate_count = 0
	_wall_vent_count = 0
	var rooms: Array = Layout.rooms()
	var names := ["Basement", "FirstFloor", "SecondFloor", "ThirdFloor"]
	for i: int in 4:
		_new_group(names[i])
		_slab(i, Layout.LEVELS[i])
		_walls(i, rooms[i])
		_room_extras(rooms[i], Layout.LEVELS[i])
	_new_group("Roof")
	_slab(4, Layout.ROOF)
	_new_group("Circulation")
	_stairs()
	_crawlways()
	_vents()
	for i: int in Layout.LADDERS.size():
		var l: Array = Layout.LADDERS[i]
		_climb_strip(l[0] - 0.55, l[0] + 0.55, l[1], l[1] + CLIMB_T, l[2], l[3])
	_climb_strip(37.45, 38.55, -CLIMB_T, 0.0, 0.0, Layout.ROOF)  # outside, north wall
	_new_group("Exterior")
	_exterior()
	_courtyard()

# ---------- helpers ----------
func _x(u: float) -> float: return u - Layout.W * 0.5
func _z(v: float) -> float: return v - Layout.D * 0.5

func _new_group(n: String) -> void:
	_level_root = Node3D.new()
	_level_root.name = n
	add_child(_level_root)
	_body = StaticBody3D.new()
	_body.name = "Collision"
	_level_root.add_child(_body)

func _mat(key: String) -> StandardMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = {
			"wall": Color(0.62, 0.62, 0.62), "floor": Color(0.38, 0.38, 0.40),
			"ext": Color(0.70, 0.69, 0.67), "secret": Color(0.52, 0.45, 0.58),
			"stair": Color(0.48, 0.48, 0.50), "ground": Color(0.26, 0.27, 0.25),
			"rail": Color(0.30, 0.30, 0.32), "ladder": Color(0.85, 0.6, 0.15),
			"door": Color(0.40, 0.33, 0.27), "grate": Color(0.16, 0.17, 0.19),
		}[key]
		m.roughness = 0.95
		_mats[key] = m
	return _mats[key]

func _mesh(size: Vector3, pos: Vector3, key: String, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(key)
	mi.position = pos
	mi.rotation = rot
	_level_root.add_child(mi)
	return mi

func _col(size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	cs.position = pos
	cs.rotation = rot
	_body.add_child(cs)

func _box(size: Vector3, pos: Vector3, key: String, rot := Vector3.ZERO) -> void:
	_mesh(size, pos, key, rot)
	_col(size, pos, rot)

## Box given in plan coordinates and absolute heights.
func _block(u0: float, u1: float, v0: float, v1: float, y0: float, y1: float, key: String) -> void:
	if u1 - u0 < 0.01 or v1 - v0 < 0.01 or y1 - y0 < 0.01:
		return
	_box(Vector3(u1 - u0, y1 - y0, v1 - v0), Vector3(_x((u0 + u1) * 0.5), (y0 + y1) * 0.5, _z((v0 + v1) * 0.5)), key)

# ---------- floors ----------
func _holes(level: int) -> Array[Rect2]:
	var h: Array[Rect2] = []
	if level >= 1 and level <= 3:
		# stair openings: everything in the well except the inner landing
		h.append(Rect2(1.0, 34.2, 6.8, 7.6))
		h.append(Rect2(44.2, 34.2, 6.8, 7.6))
	if level >= 2:
		h.append(Layout.COURT)
	for c: Array in Layout.CRAWLWAYS:
		if c[0] == level:
			h.append(Rect2(c[1], c[3], HATCH, HATCH))
			h.append(Rect2(c[2] - HATCH, c[3], HATCH, HATCH))
	if level < 4:
		h.append_array(_vent_hatches(level))
	for l: Array in Layout.LADDERS:
		var top_level: int = 4 if l[3] == Layout.ROOF else Layout.LEVELS.find(l[3])
		if top_level == level:
			h.append(Rect2(l[0] - HATCH * 0.5, l[1], HATCH, HATCH))
	return h

func _subtract(area: Rect2, hole: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var c: Rect2 = area.intersection(hole)
	if not c.has_area():
		out.append(area)
		return out
	if c.position.y > area.position.y:
		out.append(Rect2(area.position.x, area.position.y, area.size.x, c.position.y - area.position.y))
	if c.end.y < area.end.y:
		out.append(Rect2(area.position.x, c.end.y, area.size.x, area.end.y - c.end.y))
	if c.position.x > area.position.x:
		out.append(Rect2(area.position.x, c.position.y, c.position.x - area.position.x, c.size.y))
	if c.end.x < area.end.x:
		out.append(Rect2(c.end.x, c.position.y, area.end.x - c.end.x, c.size.y))
	return out

func _slab(level: int, y: float) -> void:
	var pieces: Array[Rect2] = [Rect2(0, 0, Layout.W, Layout.D)]
	for hole: Rect2 in _holes(level):
		var next: Array[Rect2] = []
		for p: Rect2 in pieces:
			next.append_array(_subtract(p, hole))
		pieces = next
	for p: Rect2 in pieces:
		_block(p.position.x, p.end.x, p.position.y, p.end.y, y - SLAB_T, y, "floor")

# ---------- interior walls ----------
func _door_span(rect: Rect2, d: Array) -> Dictionary:
	var side: String = d[0]
	var along_u := side == "N" or side == "S"
	var coord: float = {"N": rect.position.y, "S": rect.end.y, "W": rect.position.x, "E": rect.end.x}[side]
	var start: float = rect.position.x if along_u else rect.position.y
	var length: float = rect.size.x if along_u else rect.size.y
	var width: float = 3.0 if d[2] == "arch" else 1.04
	var mid: float = start + clampf(length * d[1], width * 0.5 + 0.3, length - width * 0.5 - 0.3)
	return {"u": along_u, "c": coord, "a": mid - width * 0.5, "b": mid + width * 0.5,
		"h": 3.2 if d[2] == "arch" else 2.12, "type": d[2]}

func _walls(level: int, rooms: Array) -> void:
	var base: float = Layout.LEVELS[level]
	var lines := {}     # [along_u, coord] -> Array of Vector2 intervals
	var openings := {}  # [along_u, coord] -> Array of door spans
	var secret_lines := {}
	for room: Array in rooms:
		var r: Rect2 = room[1]
		var edges := [[true, r.position.y, r.position.x, r.end.x], [true, r.end.y, r.position.x, r.end.x],
			[false, r.position.x, r.position.y, r.end.y], [false, r.end.x, r.position.y, r.end.y]]
		for e: Array in edges:
			var limit: float = Layout.D if e[0] else Layout.W
			if e[1] <= 0.01 or e[1] >= limit - 0.01:
				continue  # the exterior wall covers this edge
			var key := [e[0], e[1]]
			if not lines.has(key):
				lines[key] = []
			lines[key].append(Vector2(e[2], e[3]))
			if room[3]:
				if not secret_lines.has(key):
					secret_lines[key] = []
				secret_lines[key].append(Vector2(e[2], e[3]))
		for d: Array in room[2]:
			var span: Dictionary = _door_span(r, d)
			var k := [span.u, span.c]
			if not openings.has(k):
				openings[k] = []
			openings[k].append(span)

	for vent: Array in Layout.WALL_VENTS:
		if vent[0] == level:
			var span: Dictionary = _wall_vent_span(rooms, vent)
			if span.is_empty():
				push_warning("Wall vent skipped, rooms share no wall: %s / %s" % [vent[1], vent[2]])
				continue
			var k := [span.u, span.c]
			if not openings.has(k):
				openings[k] = []
			openings[k].append(span)

	for key: Array in lines:
		var spans: Array = lines[key]
		spans.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
		var merged: Array[Vector2] = [spans[0]]
		for s: Vector2 in spans:
			if s.x <= merged[-1].y + 0.01:
				merged[-1] = Vector2(merged[-1].x, maxf(merged[-1].y, s.y))
			else:
				merged.append(s)
		var ops: Array = openings.get(key, [])
		var secrets: Array = secret_lines.get(key, [])
		for m: Vector2 in merged:
			var cuts: Array[float] = [m.x, m.y]
			for o: Dictionary in ops:
				cuts.append_array([o.a, o.b])
			for s: Vector2 in secrets:
				cuts.append_array([s.x, s.y])
			# walls stop short where a crawlway (hung under the floor above) passes through them
			var ducts: Array[Vector2] = []
			for duct: Rect2 in _duct_rects(level + 1):
				var across := Vector2(duct.position.y, duct.end.y) if key[0] else Vector2(duct.position.x, duct.end.x)
				if key[1] > across.x - 0.2 and key[1] < across.y + 0.2:
					var along := Vector2(duct.position.x, duct.end.x) if key[0] else Vector2(duct.position.y, duct.end.y)
					ducts.append(along)
					cuts.append_array([along.x, along.y])
			cuts.sort()
			for i: int in cuts.size() - 1:
				var a := maxf(cuts[i], m.x)
				var b := minf(cuts[i + 1], m.y)
				if b - a < 0.01:
					continue
				var mid := (a + b) * 0.5
				var bottom := base
				for o: Dictionary in ops:
					if mid > o.a and mid < o.b:
						bottom = maxf(bottom, base + o.h)
				var mat := "wall"
				for s: Vector2 in secrets:
					if mid > s.x and mid < s.y:
						mat = "secret"
				var top := base + Layout.FLOOR_H - SLAB_T
				for d: Vector2 in ducts:
					if mid > d.x and mid < d.y:
						top = base + Layout.FLOOR_H - DUCT_DEPTH - 0.15
				_wall_piece(key[0], key[1], a, b, bottom, top, mat)
		for o: Dictionary in ops:
			if o.type == "vent":
				_wall_grate(o, base)
			elif o.type != "arch":
				_door(o.u, o.c, o.a + 0.02, base, false, o.type == "hidden")

## The opening for a wall vent, on the edge the two named rooms share.
func _wall_vent_span(rooms: Array, vent: Array) -> Dictionary:
	var a := Rect2()
	var b := Rect2()
	for room: Array in rooms:
		if room[0] == vent[1]:
			a = room[1]
		elif room[0] == vent[2]:
			b = room[1]
	if not a.has_area() or not b.has_area():
		return {}
	var along_u: bool = is_equal_approx(a.end.y, b.position.y) or is_equal_approx(b.end.y, a.position.y)
	var coord: float
	var lo: float
	var hi: float
	if along_u:
		coord = a.end.y if is_equal_approx(a.end.y, b.position.y) else a.position.y
		lo = maxf(a.position.x, b.position.x)
		hi = minf(a.end.x, b.end.x)
	else:
		if not (is_equal_approx(a.end.x, b.position.x) or is_equal_approx(b.end.x, a.position.x)):
			return {}
		coord = a.end.x if is_equal_approx(a.end.x, b.position.x) else a.position.x
		lo = maxf(a.position.y, b.position.y)
		hi = minf(a.end.y, b.end.y)
	var width: float = Layout.WALL_VENT_W
	if hi - lo < width * 2.0 + 0.8:
		return {}
	var start: float = clampf(lo + vent[3], lo + 0.4, hi - width - 0.4)
	# the grille sits on the face toward the first room and slides toward the longer side
	var face: float = signf((a.get_center().y if along_u else a.get_center().x) - coord)
	var slide: float = 1.0 if hi - (start + width) > start - lo else -1.0
	return {"u": along_u, "c": coord, "a": start, "b": start + width, "h": Layout.WALL_VENT_H,
		"type": "vent", "face": face, "slide": slide}

## A louvred grille over a wall vent.
func _wall_grate(o: Dictionary, base: float) -> void:
	var grate := AnimatableBody3D.new()
	_wall_vent_count += 1
	grate.name = "WallVent%d" % _wall_vent_count
	grate.set_script(GRATE)
	var along: Vector3 = Vector3.RIGHT if o.u else Vector3.BACK
	var out: Vector3 = Vector3.BACK if o.u else Vector3.RIGHT
	var mid: float = (o.a + o.b) * 0.5
	var at := Vector3(_x(mid), base, _z(o.c)) if o.u else Vector3(_x(o.c), base, _z(mid))
	grate.position = at + out * (o.face * (WALL_T * 0.5 + 0.04)) + Vector3.UP * (o.h * 0.5)
	grate.set("slide", along * (o.slide * 1.05))
	grate.set("noise_radius", 3.0)
	var size: Vector3 = along * (o.b - o.a + 0.08) + out * 0.06 + Vector3.UP * o.h
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size.abs()
	cs.shape = shape
	grate.add_child(cs)
	var parts: Array = []  # [size, offset]
	for i: int in 5:
		parts.append([along * (o.b - o.a) + out * 0.05 + Vector3.UP * 0.08, Vector3.UP * lerpf(-0.36, 0.36, i / 4.0)])
	for side: float in [-1.0, 1.0]:
		parts.append([along * 0.08 + out * 0.07 + Vector3.UP * o.h, along * (side * (o.b - o.a) * 0.5)])
	for part: Array in parts:
		var bar := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = (part[0] as Vector3).abs()
		bar.mesh = mesh
		bar.material_override = _mat("grate")
		bar.position = part[1]
		grate.add_child(bar)
	_level_root.add_child(grate)

func _wall_piece(along_u: bool, c: float, a: float, b: float, y0: float, y1: float, mat: String) -> void:
	if along_u:
		_block(a, b, c - WALL_T * 0.5, c + WALL_T * 0.5, y0, y1, mat)
	else:
		_block(c - WALL_T * 0.5, c + WALL_T * 0.5, a, b, y0, y1, mat)

## The project's door: hinge at its origin, 1 x 2.1 m panel along local +X.
func _door(along_u: bool, c: float, a: float, base: float, mirrored: bool, hidden: bool) -> void:
	var door: Node3D = DOOR.instantiate()
	_door_count += 1
	door.name = "Door%d" % _door_count
	var yaw: float = 0.0 if along_u else -90.0
	var start: float = a
	if mirrored:
		yaw += 180.0
		start += 1.0
	var pos := Vector3(_x(start), base, _z(c)) if along_u else Vector3(_x(c), base, _z(start))
	door.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), pos)
	if hidden:
		for node: Node in door.find_children("*", "MeshInstance3D"):
			(node as MeshInstance3D).material_override = _mat("secret")
	_level_root.add_child(door)

# ---------- labels and test lights ----------
func _room_extras(rooms: Array, base: float) -> void:
	for room: Array in rooms:
		var r: Rect2 = room[1]
		var centre := Vector3(_x(r.get_center().x), base, _z(r.get_center().y))
		if show_room_labels and not room[0].begins_with("Stairs"):
			var label := Label3D.new()
			label.text = "%s\n%d x %d m" % [room[0], r.size.x, r.size.y]
			label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			label.pixel_size = 0.006
			label.position = centre + Vector3(0, 2.7, 0)
			_level_root.add_child(label)
		if room_lights:
			var light := OmniLight3D.new()
			light.position = centre + Vector3(0, 3.6, 0)
			light.omni_range = maxf(r.size.x, r.size.y) * 0.8 + 2.0
			light.light_energy = 0.7
			light.distance_fade_enabled = true
			light.distance_fade_begin = 35.0
			_level_root.add_child(light)

# ---------- stairs ----------
## A flight rising from (u_a, y_a) to (u_b, y_b): smooth ramp collision, visible steps.
func _flight(u_a: float, y_a: float, u_b: float, y_b: float, v0: float, v1: float) -> void:
	var a := Vector2(_x(u_a), y_a)
	var b := Vector2(_x(u_b), y_b)
	var dir := (b - a).normalized()
	var angle := atan2(dir.y, dir.x)
	if dir.x < 0:
		angle -= PI
	var normal := Vector2(-sin(angle), cos(angle))
	var mid := (a + b) * 0.5 - normal * 0.15
	_col(Vector3(a.distance_to(b), 0.3, v1 - v0), Vector3(mid.x, mid.y, _z((v0 + v1) * 0.5)), Vector3(0, 0, angle))
	var n: int = 12
	for i: int in n:
		var su0 := lerpf(u_a, u_b, float(i) / n)
		var su1 := lerpf(u_a, u_b, float(i + 1) / n)
		var top := lerpf(y_a, y_b, (i + 0.5) / n)
		_mesh(Vector3(absf(su1 - su0), 0.4, v1 - v0), Vector3(_x((su0 + su1) * 0.5), top - 0.2, _z((v0 + v1) * 0.5)), "stair")

func _stairs() -> void:
	for level: int in 3:
		var y: float = Layout.LEVELS[level]
		var half := y + Layout.FLOOR_H * 0.5
		var next := y + Layout.FLOOR_H
		for east: bool in [false, true]:
			var m: Callable = func(u: float) -> float: return Layout.W - u if east else u
			_flight(m.call(7.8), y, m.call(3.0), half, 34.2, 37.8)
			var lo: float = minf(m.call(0.9), m.call(3.0))
			_block(lo, lo + 2.1, 34.2, 41.8, half - SLAB_T, half, "stair")
			_flight(m.call(3.0), half, m.call(7.8), next, 38.2, 41.8)
	# guard rails on the open edges of each stair opening
	for level: int in [1, 2, 3]:
		var y: float = Layout.LEVELS[level]
		_block(3.0, 7.8, 37.9, 38.1, y, y + 1.1, "rail")
		_block(44.2, 49.0, 37.9, 38.1, y, y + 1.1, "rail")
	_block(7.8, 8.0, 34.2, 37.9, 9.0, 10.1, "rail")
	_block(44.0, 44.2, 34.2, 37.9, 9.0, 10.1, "rail")

# ---------- ventilation ----------
## Every duct hanging under the floor of this level, as plan rectangles (inner clear area).
func _duct_rects(level: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if level > 3:
		return out
	var o: Rect2 = Layout.VENT_LOOP
	var w: float = Layout.VENT_W
	out.append(Rect2(o.position.x, o.position.y, w, o.size.y))                    # west run
	out.append(Rect2(o.end.x - w, o.position.y, w, o.size.y))                     # east run
	out.append(Rect2(o.position.x + w, o.position.y, o.size.x - 2.0 * w, w))      # north run
	out.append(Rect2(o.position.x + w, o.end.y - w, o.size.x - 2.0 * w, w))       # south run
	for c: Array in Layout.CRAWLWAYS:
		if c[0] == level:
			out.append(Rect2(c[1], c[3], c[2] - c[1], HATCH))
	return out

## One hatch per ordinary room on this level, where a run of the loop passes through it.
func _vent_hatches(level: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var runs: Array[Rect2] = _duct_rects(level).slice(0, 4)
	var size := Vector2(Layout.VENT_W, HATCH)
	var index: int = 0
	for room: Array in Layout.rooms()[level]:
		if room[3] or (room[0] as String).begins_with("Stairs"):
			continue  # secret rooms have their own way in
		var inside: Rect2 = (room[1] as Rect2).grow(-0.35)
		for i: int in runs.size():
			var overlap: Rect2 = runs[i].intersection(inside)
			var along_v: bool = i < 2
			var length: float = overlap.size.y if along_v else overlap.size.x
			var width: float = overlap.size.x if along_v else overlap.size.y
			if length >= HATCH * 2.0 and width >= Layout.VENT_W - 0.01:
				var mid: Vector2 = overlap.get_center()
				# take turns: against one wall, mid-room, against the other
				var shift: float = maxf(0.0, (length - HATCH) * 0.5 - WALL_T * 0.5) * float(index % 3 - 1)
				mid += Vector2(0.0, shift) if along_v else Vector2(shift, 0.0)
				out.append(Rect2(mid - size * 0.5, size))
				index += 1
				break
	return out

## Duct floors and walls, the grates over every hatch, and a dim light now and then.
func _vents() -> void:
	var o: Rect2 = Layout.VENT_LOOP
	var w: float = Layout.VENT_W
	var inner: Rect2 = o.grow(-w)
	for level: int in 4:
		var top: float = Layout.LEVELS[level]
		var floor_y: float = top - DUCT_DEPTH
		var ceil_y: float = top - SLAB_T
		var runs: Array[Rect2] = _duct_rects(level).slice(0, 4)
		for run: Rect2 in runs:
			_block(run.position.x, run.end.x, run.position.y, run.end.y, floor_y - 0.15, floor_y, "rail")
		for ring: Array in [[o.grow(0.2), o], [inner, inner.grow(-0.2)]]:
			var big: Rect2 = ring[0]
			var small: Rect2 = ring[1]
			for side: Rect2 in _subtract(big, small):
				_block(side.position.x, side.end.x, side.position.y, side.end.y, floor_y - 0.15, ceil_y, "rail")
		var hatches: Array[Rect2] = _vent_hatches(level)
		for hatch: Rect2 in hatches:
			var along_v: bool = hatch.position.x < o.position.x + 0.1 or hatch.end.x > o.end.x - 0.1
			var toward: float = 1.0
			for room: Array in Layout.rooms()[level]:
				var r: Rect2 = room[1]
				if r.has_point(hatch.get_center()):
					var gap: float = r.get_center().y - hatch.get_center().y if along_v else r.get_center().x - hatch.get_center().x
					toward = -1.0 if gap < -0.01 else 1.0
			_grate(hatch, top, Vector3(0, 0, 1.25 * toward) if along_v else Vector3(1.25 * toward, 0, 0))
		for c: Array in Layout.CRAWLWAYS:
			if c[0] == level:
				_grate(Rect2(c[1], c[3], HATCH, HATCH), top, Vector3(1.25, 0, 0))
				_grate(Rect2(c[2] - HATCH, c[3], HATCH, HATCH), top, Vector3(-1.25, 0, 0))
		for i: int in 5:
			for u: float in [o.position.x + w * 0.5, o.end.x - w * 0.5]:
				_duct_light(Vector3(_x(u), floor_y + 0.9, _z(lerpf(o.position.y + 1.0, o.end.y - 1.0, i / 4.0))))
		for i: int in [1, 2, 3]:
			for v: float in [o.position.y + w * 0.5, o.end.y - w * 0.5]:
				_duct_light(Vector3(_x(lerpf(o.position.x, o.end.x, i / 4.0)), floor_y + 0.9, _z(v)))

func _duct_light(at: Vector3) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.omni_range = 5.0
	light.light_energy = 0.25
	light.distance_fade_enabled = true
	light.distance_fade_begin = 20.0
	_level_root.add_child(light)

func _grate(hatch: Rect2, top: float, slide: Vector3) -> void:
	var grate := AnimatableBody3D.new()
	_grate_count += 1
	grate.name = "VentGrate%d" % _grate_count
	grate.set_script(GRATE)
	grate.set("slide", slide)
	grate.position = Vector3(_x(hatch.get_center().x), top - 0.03, _z(hatch.get_center().y))
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(hatch.size.x, 0.06, hatch.size.y)
	cs.shape = shape
	grate.add_child(cs)
	for i: int in 7:  # slats
		var slat := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(hatch.size.x, 0.06, 0.09)
		slat.mesh = mesh
		slat.material_override = _mat("grate")
		slat.position = Vector3(0, 0, lerpf(-0.5, 0.5, i / 6.0) * (hatch.size.y - 0.09))
		grate.add_child(slat)
	_level_root.add_child(grate)

# ---------- vents and climbing ----------
func _crawlways() -> void:
	for c: Array in Layout.CRAWLWAYS:
		var top: float = Layout.LEVELS[c[0]]
		var floor_y: float = top - DUCT_DEPTH
		var u0: float = c[1]
		var u1: float = c[2]
		var v: float = c[3]
		_block(u0 - 0.2, u1 + 0.2, v - 0.2, v + HATCH + 0.2, floor_y - 0.15, floor_y, "rail")
		_block(u0 - 0.2, u1 + 0.2, v - 0.2, v, floor_y, top - SLAB_T, "rail")
		_block(u0 - 0.2, u1 + 0.2, v + HATCH, v + HATCH + 0.2, floor_y, top - SLAB_T, "rail")
		_block(u0 - 0.2, u0, v, v + HATCH, floor_y, top - SLAB_T, "rail")
		_block(u1, u1 + 0.2, v, v + HATCH, floor_y, top - SLAB_T, "rail")

## A strip of rough, climbable surface (orange), flush with the floor above so you can pull up.
func _climb_strip(u0: float, u1: float, v0: float, v1: float, y0: float, y1: float) -> void:
	if _climb == null or _climb.get_parent() != _level_root:
		_climb = StaticBody3D.new()
		_climb.name = "Climbable"
		_climb.collision_layer = WORLD_LAYER | CLIMBABLE_LAYER
		_level_root.add_child(_climb)
	var size := Vector3(u1 - u0, y1 - y0, v1 - v0)
	var pos := Vector3(_x((u0 + u1) * 0.5), (y0 + y1) * 0.5, _z((v0 + v1) * 0.5))
	_mesh(size, pos, "ladder")
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	cs.position = pos
	_climb.add_child(cs)

# ---------- exterior ----------
func _exterior() -> void:
	var bottom: float = Layout.LEVELS[0]
	# ground around the footprint
	for g: Rect2 in [Rect2(-40, -40, 132, 40), Rect2(-40, 72, 132, 40), Rect2(-40, 0, 40, 72), Rect2(52, 0, 40, 72)]:
		_block(g.position.x, g.end.x, g.position.y, g.end.y, -0.5, 0.0, "ground")
	for side: String in ["N", "S", "W", "E"]:
		_facade(side, bottom)
	# tapered corner towers
	for cu: float in [-1.0, 53.0]:
		for cv: float in [-1.0, 73.0]:
			_tower(cu, cv, 4.0, 4.0, 0.0, 17.0, 0.55)
			_tower(cu, cv, 2.2, 2.2, 17.0, 20.0, 0.05)
	# the two entrance towers and the central spire over the portal
	for cu: float in [19.0, 33.0]:
		_tower(cu, 73.6, 4.0, 3.2, 0.0, 18.0, 0.5)
		_tower(cu, 73.6, 2.0, 1.6, 18.0, 21.0, 0.05)
	_tower(26.0, 68.0, 9.0, 7.0, Layout.ROOF, 24.0, 0.12)
	# buttresses between windows
	for v: float in [9.0, 18.0, 27.0, 45.0, 54.0, 63.0]:
		for u: float in [-0.5, 52.5]:
			_tower(u, v, 1.0, 1.4, 0.0, 15.5, 0.4)
	for u: float in [9.0, 20.0, 32.0, 43.0]:
		_tower(u, -0.5, 1.4, 1.0, 0.0, 15.5, 0.4)
	for u: float in [6.5, 12.5, 39.5, 45.5]:
		_tower(u, 72.5, 1.4, 1.0, 0.0, 15.5, 0.4)

## One outer wall with its doors and windows.
func _facade(side: String, bottom: float) -> void:
	var along_u := side == "N" or side == "S"
	var length: float = Layout.W if along_u else Layout.D
	var holes: Array = []  # [a, b, y0, y1]
	if side == "S":
		holes.append([25.0, 27.04, 0.0, 2.12])
	if side == "N":
		holes.append([14.0, 15.04, 0.0, 2.12])
	var centres: Array = [3.5, 12.5, 23.0, 29.0, 39.5, 48.5] if along_u else [4.5, 13.5, 22.5, 31.5, 49.5, 58.5, 67.5]
	if side == "S":
		centres = [3.5, 9.5, 15.5, 36.5, 42.5, 48.5]
	for c: float in centres:
		if side == "N" and c == 39.5:
			c = 35.5  # keep clear of the roof ladder
		holes.append([c - 0.5, c + 0.5, 2.4, 3.3])                 # high ground-floor window
		for level: int in [2, 3]:
			holes.append([c - 0.6, c + 0.6, Layout.LEVELS[level] + 1.0, Layout.LEVELS[level] + 2.8])
	var top := Layout.ROOF + 1.2
	var cuts: Array[float] = [0.0, length]
	for h: Array in holes:
		cuts.append_array([h[0], h[1]])
	if side == "N":
		cuts.append_array([37.4, 38.6])
	cuts.sort()
	for i: int in cuts.size() - 1:
		var a := cuts[i]
		var b := cuts[i + 1]
		var mid := (a + b) * 0.5
		var here: Array = holes.filter(func(h: Array) -> bool: return mid > h[0] and mid < h[1])
		here.sort_custom(func(p: Array, q: Array) -> bool: return p[2] < q[2])
		var y := bottom
		var wall_top := Layout.ROOF if side == "N" and mid > 37.4 and mid < 38.6 else top  # parapet gap
		for h: Array in here:
			_ext_piece(side, a, b, y, h[2])
			y = h[3]
		_ext_piece(side, a, b, y, wall_top)
	if side == "S":
		_door(true, Layout.D - 0.5, 25.02, 0.0, false, false)
		_door(true, Layout.D - 0.5, 26.02, 0.0, true, false)
	if side == "N":
		_door(true, 0.5, 14.02, 0.0, false, false)

func _ext_piece(side: String, a: float, b: float, y0: float, y1: float) -> void:
	match side:
		"N": _block(a, b, 0.0, EXT_T, y0, y1, "ext")
		"S": _block(a, b, Layout.D - EXT_T, Layout.D, y0, y1, "ext")
		"W": _block(0.0, EXT_T, a, b, y0, y1, "ext")
		"E": _block(Layout.W - EXT_T, Layout.W, a, b, y0, y1, "ext")

## Square frustum: taper is the top size as a fraction of the base.
func _tower(u: float, v: float, w: float, d: float, y0: float, y1: float, taper: float) -> void:
	var pts := PackedVector3Array()
	for lvl: Array in [[y0, 1.0], [y1, taper]]:
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			pts.append(Vector3(_x(u) + s.x * w * 0.5 * lvl[1], lvl[0], _z(v) + s.y * d * 0.5 * lvl[1]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for f: Array in [[0,1,2,3], [7,6,5,4], [1,0,4,5], [2,1,5,6], [3,2,6,7], [0,3,7,4]]:
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(pts[f[i]])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat("ext")
	_level_root.add_child(mi)
	var cs := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = pts
	cs.shape = hull
	_body.add_child(cs)

func _courtyard() -> void:
	var c: Rect2 = Layout.COURT
	for y: float in [0.0, 4.5, 9.0]:
		for i: int in 5:
			var u := c.position.x + c.size.x * i / 4.0
			_block(u - 0.25, u + 0.25, c.position.y - 0.25, c.position.y + 0.25, y, y + 4.2, "ext")
			_block(u - 0.25, u + 0.25, c.end.y - 0.25, c.end.y + 0.25, y, y + 4.2, "ext")
		for i: int in range(1, 6):
			var v := c.position.y + c.size.y * i / 6.0
			_block(c.position.x - 0.25, c.position.x + 0.25, v - 0.25, v + 0.25, y, y + 4.2, "ext")
			_block(c.end.x - 0.25, c.end.x + 0.25, v - 0.25, v + 0.25, y, y + 4.2, "ext")
	for y: float in [4.5, 9.0, 13.5]:
		_block(c.position.x, c.end.x, c.position.y - 0.15, c.position.y + 0.05, y, y + 1.1, "rail")
		_block(c.position.x, c.end.x, c.end.y - 0.05, c.end.y + 0.15, y, y + 1.1, "rail")
		_block(c.position.x - 0.15, c.position.x + 0.05, c.position.y, c.end.y, y, y + 1.1, "rail")
		_block(c.end.x - 0.05, c.end.x + 0.15, c.position.y, c.end.y, y, y + 1.1, "rail")
	# two garden beds and the centre stone
	for u: float in [20.0, 27.5]:
		_block(u, u + 4.5, 27.0, 43.0, 0.0, 0.45, "ground")
	_block(25.0, 27.0, 34.0, 36.0, 0.0, 0.2, "stair")
