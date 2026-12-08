class_name MeshFactory
extends RefCounted
## Oyunun tüm low-poly geometrisini kodla üreten yardımcı sınıf.
## Harici model dosyası yoktur; tekrarlanan nesneler MultiMesh ile çizilir.

const ICO_VERTS: Array[Vector3] = [
	Vector3(-0.525731, 0.850651, 0.0),
	Vector3(0.525731, 0.850651, 0.0),
	Vector3(-0.525731, -0.850651, 0.0),
	Vector3(0.525731, -0.850651, 0.0),
	Vector3(0.0, -0.525731, 0.850651),
	Vector3(0.0, 0.525731, 0.850651),
	Vector3(0.0, -0.525731, -0.850651),
	Vector3(0.0, 0.525731, -0.850651),
	Vector3(0.850651, 0.0, -0.525731),
	Vector3(0.850651, 0.0, 0.525731),
	Vector3(-0.850651, 0.0, -0.525731),
	Vector3(-0.850651, 0.0, 0.525731),
]

const ICO_FACES: Array[Vector3i] = [
	Vector3i(0, 11, 5), Vector3i(0, 5, 1), Vector3i(0, 1, 7),
	Vector3i(0, 7, 10), Vector3i(0, 10, 11), Vector3i(1, 5, 9),
	Vector3i(5, 11, 4), Vector3i(11, 10, 2), Vector3i(10, 7, 6),
	Vector3i(7, 1, 8), Vector3i(3, 9, 4), Vector3i(3, 4, 2),
	Vector3i(3, 2, 6), Vector3i(3, 6, 8), Vector3i(3, 8, 9),
	Vector3i(4, 9, 5), Vector3i(2, 4, 11), Vector3i(6, 2, 10),
	Vector3i(8, 6, 7), Vector3i(9, 8, 1),
]

static var _vertex_mat: StandardMaterial3D
static var _vertex_mat_double: StandardMaterial3D
static var _stone_mat: StandardMaterial3D
static var _stone_dark_mat: StandardMaterial3D
static var _moss_mat: StandardMaterial3D
static var _crystal_mat: StandardMaterial3D
static var _rune_mat: StandardMaterial3D


# ---------------------------------------------------------------- materials

static func vertex_color_material(double_sided := false) -> StandardMaterial3D:
	if double_sided and _vertex_mat_double != null:
		return _vertex_mat_double
	if not double_sided and _vertex_mat != null:
		return _vertex_mat
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.94
	mat.metallic = 0.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if double_sided:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_vertex_mat_double = mat
	else:
		_vertex_mat = mat
	return mat


static func stone_material() -> StandardMaterial3D:
	if _stone_mat != null:
		return _stone_mat
	_stone_mat = _plain_material(Color(0.62, 0.6, 0.55), 0.92)
	return _stone_mat


static func stone_dark_material() -> StandardMaterial3D:
	if _stone_dark_mat != null:
		return _stone_dark_mat
	_stone_dark_mat = _plain_material(Color(0.42, 0.43, 0.41), 0.96)
	return _stone_dark_mat


static func moss_material() -> StandardMaterial3D:
	if _moss_mat != null:
		return _moss_mat
	_moss_mat = _plain_material(Color(0.4, 0.52, 0.36), 0.98)
	return _moss_mat


static func crystal_material() -> StandardMaterial3D:
	if _crystal_mat != null:
		return _crystal_mat
	_crystal_mat = StandardMaterial3D.new()
	_crystal_mat.albedo_color = Color(0.5, 0.94, 1.0)
	_crystal_mat.roughness = 0.18
	_crystal_mat.metallic = 0.1
	_crystal_mat.emission_enabled = true
	_crystal_mat.emission = Color(0.18, 0.78, 0.95)
	_crystal_mat.emission_energy_multiplier = 1.6
	return _crystal_mat


static func rune_material(color := Color(0.36, 1.0, 0.88)) -> StandardMaterial3D:
	if _rune_mat != null:
		return _rune_mat
	_rune_mat = StandardMaterial3D.new()
	_rune_mat.albedo_color = color
	_rune_mat.roughness = 0.35
	_rune_mat.emission_enabled = true
	_rune_mat.emission = color
	_rune_mat.emission_energy_multiplier = 2.4
	return _rune_mat


static func _plain_material(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = 0.0
	return mat


# ---------------------------------------------------------------- helpers

static func _add_tri(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	color: Color,
	outward_hint: Vector3
) -> void:
	var hint := outward_hint
	if hint.length_squared() < 0.000001:
		hint = Vector3.UP
	var cross := (b - a).cross(c - a)
	if cross.dot(hint) > 0.0:
		var swap := b
		b = c
		c = swap
		cross = -cross
	if cross.length_squared() < 0.0000001:
		return
	var normal := (-cross).normalized()
	st.set_normal(normal)
	st.set_color(color)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _jitter_color(color: Color, rng: RandomNumberGenerator, amount: float) -> Color:
	var v := rng.randf_range(-amount, amount)
	return color.lightened(v) if v > 0.0 else color.darkened(-v)


static func add_triangle(
	st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, outward_hint: Vector3
) -> void:
	_add_tri(st, a, b, c, color, outward_hint)


static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _finish(st: SurfaceTool, double_sided := false) -> ArrayMesh:
	var mesh := st.commit()
	mesh.surface_set_material(0, vertex_color_material(double_sided))
	return mesh


static func _cylinder(
	st: SurfaceTool,
	center: Vector3,
	bottom_radius: float,
	top_radius: float,
	height: float,
	sides: int,
	color: Color,
	rng: RandomNumberGenerator,
	caps := false
) -> void:
	var half := height * 0.5
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var p0b := center + d0 * bottom_radius - Vector3(0.0, half, 0.0)
		var p1b := center + d1 * bottom_radius - Vector3(0.0, half, 0.0)
		var p0t := center + d0 * top_radius + Vector3(0.0, half, 0.0)
		var p1t := center + d1 * top_radius + Vector3(0.0, half, 0.0)
		var hint := (d0 + d1).normalized()
		_add_tri(st, p0b, p1b, p1t, _jitter_color(color, rng, 0.05), hint)
		_add_tri(st, p0b, p1t, p0t, _jitter_color(color, rng, 0.05), hint)

	if caps:
		var top_center := center + Vector3(0.0, half, 0.0)
		var bottom_center := center - Vector3(0.0, half, 0.0)
		for i in sides:
			var a0 := TAU * float(i) / float(sides)
			var a1 := TAU * float(i + 1) / float(sides)
			var d0 := Vector3(cos(a0), 0.0, sin(a0))
			var d1 := Vector3(cos(a1), 0.0, sin(a1))
			_add_tri(
				st, top_center, top_center + d0 * top_radius, top_center + d1 * top_radius,
				_jitter_color(color, rng, 0.04), Vector3.UP
			)
			_add_tri(
				st, bottom_center, bottom_center + d1 * bottom_radius, bottom_center + d0 * bottom_radius,
				_jitter_color(color.darkened(0.15), rng, 0.04), Vector3.DOWN
			)


static func _cone(
	st: SurfaceTool,
	base: Vector3,
	height: float,
	radius: float,
	sides: int,
	color: Color,
	rng: RandomNumberGenerator,
	cap := true
) -> void:
	var apex := base + Vector3(0.0, height, 0.0)
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var p0 := base + d0 * radius
		var p1 := base + d1 * radius
		var hint := (d0 + d1).normalized() * 0.8 + Vector3.UP * 0.4
		_add_tri(st, p0, p1, apex, _jitter_color(color, rng, 0.06), hint)
	if cap:
		for i in sides:
			var a0 := TAU * float(i) / float(sides)
			var a1 := TAU * float(i + 1) / float(sides)
			var d0 := Vector3(cos(a0), 0.0, sin(a0))
			var d1 := Vector3(cos(a1), 0.0, sin(a1))
			_add_tri(st, base, base + d1 * radius, base + d0 * radius, color.darkened(0.18), Vector3.DOWN)


static func _ico_blob(
	st: SurfaceTool,
	center: Vector3,
	scale: Vector3,
	color_a: Color,
	color_b: Color,
	rng: RandomNumberGenerator,
	deform := 0.1
) -> void:
	var verts: Array[Vector3] = []
	for v in ICO_VERTS:
		var jitter := 1.0 + rng.randf_range(-deform, deform)
		verts.append(center + Vector3(v.x * scale.x, v.y * scale.y, v.z * scale.z) * jitter)
	for face in ICO_FACES:
		var a := verts[face.x]
		var b := verts[face.y]
		var c := verts[face.z]
		var centroid := (a + b + c) / 3.0
		var color := color_a.lerp(color_b, rng.randf())
		_add_tri(st, a, b, c, _jitter_color(color, rng, 0.04), centroid - center)


# ---------------------------------------------------------------- decor meshes

static func make_broadleaf_tree(seed_value: int) -> ArrayMesh:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var trunk := Color(0.42, 0.28, 0.17)
	_cylinder(st, Vector3(0.0, 1.3, 0.0), 0.24, 0.15, 2.6, 6, trunk, rng)
	_ico_blob(st, Vector3(0.0, 3.1, 0.0), Vector3(1.55, 1.35, 1.55), Color(0.2, 0.49, 0.24), Color(0.37, 0.68, 0.3), rng, 0.18)
	_ico_blob(st, Vector3(-0.85, 3.55, 0.35), Vector3(1.0, 0.95, 1.0), Color(0.25, 0.56, 0.26), Color(0.42, 0.73, 0.34), rng, 0.16)
	_ico_blob(st, Vector3(0.78, 3.4, -0.3), Vector3(1.05, 0.9, 1.05), Color(0.22, 0.52, 0.24), Color(0.38, 0.68, 0.3), rng, 0.16)
	_ico_blob(st, Vector3(0.1, 4.15, 0.15), Vector3(0.85, 0.8, 0.85), Color(0.3, 0.62, 0.28), Color(0.48, 0.78, 0.36), rng, 0.14)
	return _finish(st)


static func make_pine_tree(seed_value: int) -> ArrayMesh:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var trunk := Color(0.36, 0.25, 0.17)
	_cylinder(st, Vector3(0.0, 1.1, 0.0), 0.2, 0.13, 2.2, 6, trunk, rng)
	_cone(st, Vector3(0.0, 1.5, 0.0), 2.0, 1.65, 7, Color(0.16, 0.4, 0.24), rng)
	_cone(st, Vector3(0.0, 2.6, 0.0), 2.0, 1.3, 7, Color(0.2, 0.47, 0.27), rng)
	_cone(st, Vector3(0.0, 3.7, 0.0), 1.8, 0.92, 7, Color(0.25, 0.54, 0.3), rng)
	return _finish(st)


static func make_palm_tree(seed_value: int) -> ArrayMesh:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var trunk := Color(0.62, 0.48, 0.3)
	_cylinder(st, Vector3(0.0, 0.75, 0.0), 0.24, 0.2, 1.5, 6, trunk, rng)
	_cylinder(st, Vector3(0.16, 2.1, 0.04), 0.2, 0.16, 1.4, 6, trunk.darkened(0.06), rng)
	_cylinder(st, Vector3(0.34, 3.4, 0.08), 0.16, 0.12, 1.3, 6, trunk.darkened(0.12), rng)

	var top := Vector3(0.38, 4.1, 0.08)
	var leaf := Color(0.23, 0.56, 0.28)
	for i in 8:
		var angle := TAU * float(i) / 8.0
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-dir.z, 0.0, dir.x) * 0.32
		var mid := top + dir * 1.1 + Vector3(0.0, 0.18, 0.0)
		var tip := top + dir * 2.25 + Vector3(0.0, -0.62, 0.0)
		var color := leaf.lerp(Color(0.36, 0.7, 0.32), rng.randf())
		_add_tri(st, top, mid + side, tip, color, Vector3.UP)
		_add_tri(st, top, tip, mid - side, color.darkened(0.08), Vector3.UP)
	return _finish(st, true)


static func make_rock(seed_value: int) -> ArrayMesh:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var verts: Array[Vector3] = []
	for v in ICO_VERTS:
		var scale := rng.randf_range(0.68, 1.22)
		verts.append(Vector3(v.x * scale, v.y * scale * 0.78 + 0.52, v.z * scale))
	var cool := Color(0.48, 0.51, 0.52)
	var warm := Color(0.6, 0.59, 0.54)
	for face in ICO_FACES:
		var a := verts[face.x]
		var b := verts[face.y]
		var c := verts[face.z]
		var centroid := (a + b + c) / 3.0
		var color := cool.lerp(warm, rng.randf())
		var hint := centroid - Vector3(0.0, 0.52, 0.0)
		_add_tri(st, a, b, c, _jitter_color(color, rng, 0.05), hint)
	return _finish(st)


static func make_bush(seed_value: int) -> ArrayMesh:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_ico_blob(st, Vector3(0.0, 0.42, 0.0), Vector3(0.72, 0.55, 0.72), Color(0.2, 0.45, 0.24), Color(0.35, 0.63, 0.3), rng, 0.2)
	_ico_blob(st, Vector3(0.45, 0.36, 0.2), Vector3(0.48, 0.4, 0.48), Color(0.24, 0.5, 0.26), Color(0.4, 0.68, 0.32), rng, 0.18)
	_ico_blob(st, Vector3(-0.35, 0.3, -0.2), Vector3(0.42, 0.36, 0.42), Color(0.2, 0.44, 0.23), Color(0.34, 0.62, 0.3), rng, 0.18)
	return _finish(st)


static func make_grass_tuft(seed_value: int) -> ArrayMesh:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var dark := Color(0.27, 0.51, 0.24)
	var light := Color(0.52, 0.72, 0.32)
	for i in 6:
		var angle := rng.randf_range(0.0, TAU)
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * rng.randf_range(0.0, 0.18)
		var width_dir := Vector3(cos(angle + 1.57), 0.0, sin(angle + 1.57)) * rng.randf_range(0.035, 0.065)
		var height := rng.randf_range(0.22, 0.52)
		var lean := Vector3(rng.randf_range(-0.12, 0.12), 0.0, rng.randf_range(-0.12, 0.12))
		var base := Vector3(0.0, 0.0, 0.0) + offset
		var top := base + lean + Vector3(0.0, height, 0.0)
		var color := dark.lerp(light, rng.randf())
		_add_tri(st, base - width_dir, top, base + width_dir, color, Vector3.UP)
		_add_tri(st, base - width_dir, base + width_dir, top, color.darkened(0.1), Vector3.DOWN)
	return _finish(st, true)


static func make_flower_tuft(seed_value: int) -> ArrayMesh:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var stem := Color(0.27, 0.52, 0.24)
	var palette: Array[Color] = [
		Color(0.98, 0.56, 0.62), Color(0.98, 0.85, 0.4), Color(0.92, 0.94, 0.98),
	]
	for i in 3:
		var base := Vector3(rng.randf_range(-0.18, 0.18), 0.0, rng.randf_range(-0.18, 0.18))
		var top := base + Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(0.24, 0.38), rng.randf_range(-0.06, 0.06))
		var side := Vector3(0.028, 0.0, 0.0)
		_add_tri(st, base - side, top + side, top, stem, Vector3.UP)
		_add_tri(st, base - side, base + side, top, stem.darkened(0.1), Vector3.DOWN)
		var petal := palette[i % palette.size()]
		var up := Vector3(0.0, 0.02, 0.0)
		for p in 4:
			var a0 := TAU * float(p) / 4.0
			var a1 := TAU * float(p + 1) / 4.0
			var c := top + up
			var p0 := c + Vector3(cos(a0), 0.0, sin(a0)) * 0.07
			var p1 := c + Vector3(cos(a1), 0.0, sin(a1)) * 0.07
			_add_tri(st, c, p0, p1, petal, Vector3.UP)
	return _finish(st, true)


static func make_crystal() -> ArrayMesh:
	var st := _begin()
	var color := Color(0.6, 0.97, 1.0)
	var sides := 6
	var ring_a: Array[Vector3] = []
	var ring_b: Array[Vector3] = []
	for i in sides:
		var a := TAU * float(i) / float(sides)
		var d := Vector3(cos(a), 0.0, sin(a))
		ring_a.append(d * 0.3 + Vector3(0.0, 0.52, 0.0))
		ring_b.append(d * 0.38 + Vector3(0.0, 0.08, 0.0))
	var top := Vector3(0.0, 1.18, 0.0)
	var bottom := Vector3(0.0, -0.22, 0.0)
	for i in sides:
		var j := (i + 1) % sides
		_add_tri(st, ring_a[i], ring_a[j], top, color, (ring_a[i] + ring_a[j]) * 0.5 + Vector3(0.0, 0.4, 0.0))
		_add_tri(st, ring_b[i], ring_a[i], ring_a[j], color.darkened(0.08), ring_b[i] + Vector3(0.0, 0.1, 0.0))
		_add_tri(st, ring_b[i], ring_b[j], ring_a[j], color, ring_b[i] + Vector3(0.0, 0.1, 0.0))
		_add_tri(st, ring_b[i], bottom, ring_b[j], color.darkened(0.14), Vector3.DOWN)
	var mesh := st.commit()
	mesh.surface_set_material(0, crystal_material())
	return mesh


# ---------------------------------------------------------------- distant world

static func make_mountain_range(seed_value: int) -> ArrayMesh:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var low := Color(0.24, 0.33, 0.37)
	var high := Color(0.45, 0.52, 0.53)
	var snow := Color(0.88, 0.92, 0.93)

	for cluster in 22:
		var angle := TAU * float(cluster) / 22.0 + rng.randf_range(-0.08, 0.08)
		var distance := rng.randf_range(108.0, 175.0)
		var center := Vector3(cos(angle) * distance, -3.0, sin(angle) * distance)
		var peaks := rng.randi_range(1, 3)
		for peak in peaks:
			var offset := Vector3(rng.randf_range(-26.0, 26.0), 0.0, rng.randf_range(-26.0, 26.0))
			var base := center + offset
			var height := rng.randf_range(26.0, 62.0)
			var radius := rng.randf_range(18.0, 38.0)
			var sides := rng.randi_range(6, 8)
			var apex := base + Vector3(rng.randf_range(-8.0, 8.0), height, rng.randf_range(-8.0, 8.0))
			var ring: Array[Vector3] = []
			for i in sides:
				var a := TAU * float(i) / float(sides)
				var r := radius * rng.randf_range(0.75, 1.2)
				ring.append(base + Vector3(cos(a) * r, 0.0, sin(a) * r))
			for i in sides:
				var j := (i + 1) % sides
				var centroid := (ring[i] + ring[j] + apex) / 3.0
				var t := clampf((centroid.y + 3.0) / maxf(height, 1.0), 0.0, 1.0)
				var color := low.lerp(high, t)
				if t > 0.72:
					color = color.lerp(snow, smoothstep(0.72, 0.95, t))
				_add_tri(st, ring[i], ring[j], apex, _jitter_color(color, rng, 0.04), centroid - base)
	return _finish(st)
