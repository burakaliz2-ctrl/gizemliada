class_name PropScatterer
extends RefCounted
## Ağaç, kaya, çalı, çimen ve çiçekleri MultiMesh grupları hâlinde yerleştirir.
## Her nesne türü bölge başına tek çizim çağrısında tutulur.

var _terrain: TerrainGenerator
var _regions: Dictionary = {}
var _avoid: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
var _buckets: Dictionary = {}
var _meshes: Dictionary = {}


func populate(
	terrain: TerrainGenerator, regions: Dictionary, avoid_points: Array[Vector3], seed_value: int
) -> void:
	_terrain = terrain
	_regions = regions
	_avoid = avoid_points
	_rng.seed = seed_value
	_buckets.clear()
	_meshes = {
		"broadleaf_a": MeshFactory.make_broadleaf_tree(11),
		"broadleaf_b": MeshFactory.make_broadleaf_tree(29),
		"pine": MeshFactory.make_pine_tree(7),
		"palm": MeshFactory.make_palm_tree(5),
		"rock_a": MeshFactory.make_rock(3),
		"rock_b": MeshFactory.make_rock(17),
		"bush_a": MeshFactory.make_bush(23),
		"bush_b": MeshFactory.make_bush(41),
		"grass": MeshFactory.make_grass_tuft(13),
		"flower": MeshFactory.make_flower_tuft(19),
	}

	_scatter_trees()
	_scatter_rocks()
	_scatter_bushes()
	_scatter_grass_and_flowers()
	_flush_multimeshes()
	_build_collisions()


func _scatter_trees() -> void:
	var placed := 0
	var attempts := 0
	while placed < 108 and attempts < 4200:
		attempts += 1
		var x := _rng.randf_range(-55.0, 55.0)
		var z := _rng.randf_range(-55.0, 55.0)
		if Vector2(x, z).length() > 53.0:
			continue
		var h := _terrain.height_at(x, z)
		var slope := _terrain.slope_at(x, z)
		var roll := _rng.randf()
		var kind := "broadleaf_a"
		if roll < 0.36:
			kind = "broadleaf_b"
		elif roll < 0.62:
			kind = "pine"
		elif roll < 0.72:
			kind = "palm"

		if not _can_place_tree(x, z, h, slope, kind):
			continue

		var scale := _rng.randf_range(0.82, 1.35)
		if kind == "pine":
			scale = _rng.randf_range(0.9, 1.55)
		elif kind == "palm":
			scale = _rng.randf_range(0.85, 1.2)
		var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
		basis = basis.scaled(Vector3(scale, scale, scale))
		_add_instance(kind, x, z, Transform3D(basis, Vector3(x, h - 0.06, z)), scale, true)
		placed += 1


func _can_place_tree(x: float, z: float, h: float, slope: float, kind: String) -> bool:
	if kind == "palm":
		if h < 0.9 or h > 3.0 or slope > 0.55:
			return false
		if Vector2(x, z).length() < 33.0:
			return false
	else:
		if h < 2.0 or h > 16.5 or slope > 0.92:
			return false
		if _terrain.forest_noise.get_noise_2d(x, z) < -0.18:
			return false
	if _terrain.is_near_landmarks(x, z) < 0.0:
		return false
	if _terrain.path_factor(x, z) > 0.28:
		return false
	for p in _avoid:
		if Vector2(x, z).distance_squared_to(Vector2(p.x, p.z)) < 16.0:
			return false
	return true


func _scatter_rocks() -> void:
	var placed := 0
	var attempts := 0
	while placed < 52 and attempts < 2200:
		attempts += 1
		var x := _rng.randf_range(-55.0, 55.0)
		var z := _rng.randf_range(-55.0, 55.0)
		if Vector2(x, z).length() > 53.0:
			continue
		var h := _terrain.height_at(x, z)
		if h < 0.5 or h > 17.0:
			continue
		var slope := _terrain.slope_at(x, z)
		if _terrain.path_factor(x, z) > 0.35:
			continue
		if _terrain.is_near_landmarks(x, z) < -3.0:
			continue
		var too_close := false
		for p in _avoid:
			if Vector2(x, z).distance_squared_to(Vector2(p.x, p.z)) < 6.0:
				too_close = true
				break
		if too_close:
			continue

		var scale := _rng.randf_range(0.45, 2.1)
		if slope > 0.9:
			scale = _rng.randf_range(0.8, 2.4)
		var kind := "rock_a" if _rng.randf() < 0.5 else "rock_b"
		var basis := Basis.from_euler(Vector3(
			_rng.randf_range(-0.1, 0.1), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.1, 0.1)
		)).scaled(Vector3(scale, scale * _rng.randf_range(0.75, 1.1), scale))
		_add_instance(kind, x, z, Transform3D(basis, Vector3(x, h - 0.12 * scale, z)), scale, true)
		placed += 1


func _scatter_bushes() -> void:
	var placed := 0
	var attempts := 0
	while placed < 80 and attempts < 2600:
		attempts += 1
		var x := _rng.randf_range(-52.0, 52.0)
		var z := _rng.randf_range(-52.0, 52.0)
		if Vector2(x, z).length() > 51.0:
			continue
		var h := _terrain.height_at(x, z)
		if h < 1.2 or h > 15.0:
			continue
		if _terrain.slope_at(x, z) > 1.0:
			continue
		if _terrain.path_factor(x, z) > 0.2:
			continue
		if _terrain.is_near_landmarks(x, z) < -2.5:
			continue
		var scale := _rng.randf_range(0.7, 1.5)
		var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
		basis = basis.scaled(Vector3(scale, scale * _rng.randf_range(0.8, 1.2), scale))
		var kind := "bush_a" if _rng.randf() < 0.5 else "bush_b"
		_add_instance(kind, x, z, Transform3D(basis, Vector3(x, h, z)), scale, false)
		placed += 1


func _scatter_grass_and_flowers() -> void:
	var placed := 0
	var attempts := 0
	while placed < 720 and attempts < 5200:
		attempts += 1
		var x := _rng.randf_range(-52.0, 52.0)
		var z := _rng.randf_range(-52.0, 52.0)
		if Vector2(x, z).length() > 51.5:
			continue
		var h := _terrain.height_at(x, z)
		if h < 0.9 or h > 15.5:
			continue
		if _terrain.slope_at(x, z) > 0.95:
			continue
		if _terrain.path_factor(x, z) > 0.65:
			continue
		if _terrain.is_near_landmarks(x, z) < -1.0:
			continue
		var scale := _rng.randf_range(0.75, 1.5)
		var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
		basis = basis.scaled(Vector3(scale, scale, scale))
		_add_instance("grass", x, z, Transform3D(basis, Vector3(x, h - 0.02, z)), scale, false)

		if _rng.randf() < 0.22:
			var flower_scale := _rng.randf_range(0.8, 1.4)
			var flower_basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(
				Vector3(flower_scale, flower_scale, flower_scale)
			)
			var fx := x + _rng.randf_range(-0.3, 0.3)
			var fz := z + _rng.randf_range(-0.3, 0.3)
			_add_instance(
				"flower", fx, fz, Transform3D(flower_basis, Vector3(fx, h, fz)), flower_scale, false
			)
		placed += 1


func _add_instance(kind: String, x: float, z: float, xform: Transform3D, scale: float, collide: bool) -> void:
	var region_key := _region_key(x, z)
	if not _buckets.has(kind):
		_buckets[kind] = {}
	var region_bucket: Dictionary = _buckets[kind]
	if not region_bucket.has(region_key):
		region_bucket[region_key] = []
	(region_bucket[region_key] as Array).append({"xform": xform, "scale": scale, "collide": collide})


func _region_key(x: float, z: float) -> String:
	if z < 0.0:
		return "NW" if x < 0.0 else "NE"
	return "SW" if x < 0.0 else "SE"


func _flush_multimeshes() -> void:
	for kind: String in _buckets:
		var region_bucket: Dictionary = _buckets[kind]
		var mesh: Mesh = _meshes[kind]
		var shadows := not (kind == "grass" or kind == "flower")
		var range_end := 240.0
		if kind == "grass" or kind == "flower":
			range_end = 75.0
		elif kind.begins_with("bush"):
			range_end = 130.0
		for region_key: String in region_bucket:
			var items: Array = region_bucket[region_key]
			if items.is_empty():
				continue
			var transforms: Array[Transform3D] = []
			for item: Dictionary in items:
				transforms.append(item["xform"])

			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = transforms.size()
			for i in transforms.size():
				mm.set_instance_transform(i, transforms[i])

			var mmi := MultiMeshInstance3D.new()
			mmi.name = "MM_" + kind + "_" + region_key
			mmi.multimesh = mm
			mmi.cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			)
			mmi.visibility_range_end = range_end
			(_regions[region_key] as Node3D).add_child(mmi)


func _build_collisions() -> void:
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.4
	trunk_shape.height = 2.5
	var rock_shape := SphereShape3D.new()
	rock_shape.radius = 0.62

	for kind: String in _buckets:
		if kind == "bush_a" or kind == "bush_b" or kind == "grass" or kind == "flower":
			continue
		var region_bucket: Dictionary = _buckets[kind]
		for region_key: String in region_bucket:
			var items: Array = region_bucket[region_key]
			var colliders: Array = []
			for item: Dictionary in items:
				if not bool(item["collide"]):
					continue
				var scale := float(item["scale"])
				if kind.begins_with("rock") and scale < 1.05:
					continue
				var xform: Transform3D = item["xform"]
				colliders.append({"pos": xform.origin, "scale": scale, "rock": kind.begins_with("rock")})
			if colliders.is_empty():
				continue

			var body := StaticBody3D.new()
			body.name = "Collision_%s_%s" % [kind, region_key]
			body.collision_layer = 1
			body.collision_mask = 0
			for c: Dictionary in colliders:
				var shape_node := CollisionShape3D.new()
				var scale := float(c["scale"])
				var pos: Vector3 = c["pos"]
				if bool(c["rock"]):
					shape_node.shape = rock_shape
					shape_node.position = pos + Vector3(0.0, 0.48 * scale, 0.0)
					shape_node.scale = Vector3(scale, scale, scale)
				else:
					shape_node.shape = trunk_shape
					shape_node.position = pos + Vector3(0.0, 1.25 * scale, 0.0)
					shape_node.scale = Vector3(scale, scale, scale)
				body.add_child(shape_node)
			(_regions[region_key] as Node3D).add_child(body)
