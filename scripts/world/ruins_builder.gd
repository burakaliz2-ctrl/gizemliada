class_name RuinsBuilder
extends RefCounted
## Antik taş kalıntıları: yosunlu sütunlar, kırık kemer, sunak, rune halkası
## ve görev tamamlanınca yükselen ışık sütunu.

const BEAM_SHADER: Shader = preload("res://assets/shaders/quest_beam.gdshader")
const CENTER := Vector2(20.0, -7.0)
const GROUND := 5.4

var root: Node3D
var beacon: Node3D
var banner_light: OmniLight3D
var altar_spot := Vector3.ZERO
var tablet_spot := Vector3.ZERO
var _body: StaticBody3D
var _rng: RandomNumberGenerator


func build(parent: Node3D, rng: RandomNumberGenerator) -> void:
	_rng = rng
	root = Node3D.new()
	root.name = "AncientRuins"
	parent.add_child(root)

	_body = StaticBody3D.new()
	_body.name = "RuinCollision"
	_body.collision_layer = 1
	_body.collision_mask = 0
	root.add_child(_body)

	var stone := MeshFactory.stone_material()
	var dark := MeshFactory.stone_dark_material()
	var moss := MeshFactory.moss_material()

	# Yere gömülü antik taş döşeme.
	var floor := CylinderMesh.new()
	floor.top_radius = 7.7
	floor.bottom_radius = 8.0
	floor.height = 0.14
	floor.radial_segments = 12
	floor.rings = 1
	floor.material = dark
	var floor_instance := MeshInstance3D.new()
	floor_instance.name = "AncientFloor"
	floor_instance.mesh = floor
	floor_instance.position = Vector3(CENTER.x, GROUND - 0.05, CENTER.y)
	root.add_child(floor_instance)

	var inner := CylinderMesh.new()
	inner.top_radius = 5.5
	inner.bottom_radius = 5.6
	inner.height = 0.1
	inner.radial_segments = 10
	inner.rings = 1
	inner.material = stone
	var inner_instance := MeshInstance3D.new()
	inner_instance.mesh = inner
	inner_instance.position = Vector3(CENTER.x, GROUND + 0.02, CENTER.y)
	root.add_child(inner_instance)

	# Rune halkaları.
	_add_rune_ring(root, 6.8, 5.46, Color(0.32, 1.0, 0.86))
	_add_rune_ring(root, 2.1, 5.47, Color(1.0, 0.8, 0.35))

	# Çevre sütunları.
	var angles: Array[float] = [170.0, 208.0, 246.0, 286.0, 326.0, 22.0, 58.0]
	var heights: Array[float] = [3.8, 2.2, 4.3, 1.5, 3.1, 2.7, 4.0]
	for i in angles.size():
		var angle := deg_to_rad(angles[i])
		var pos := Vector3(
			CENTER.x + cos(angle) * 6.4,
			GROUND,
			CENTER.y + sin(angle) * 6.4
		)
		_build_pillar(pos, heights[i], stone, moss, i % 3 == 0)

	# Kırık giriş kemeri (güney tarafı).
	var arch_z := CENTER.y + 6.9
	for side in [-1.0, 1.0]:
		_build_column(Vector3(CENTER.x + side * 2.5, GROUND, arch_z), 4.15, stone, moss, false)
	_add_box(
		"ArchLintel", Vector3(5.6, 0.5, 1.0),
		Vector3(CENTER.x + 0.35, GROUND + 4.3, arch_z), stone, 0.0
	)
	_add_box_collision(
		Vector3(5.6, 0.5, 1.0), Vector3(CENTER.x + 0.35, GROUND + 4.3, arch_z), 0.0
	)
	_add_box(
		"FallenLintelPiece", Vector3(1.9, 0.45, 0.9),
		Vector3(CENTER.x + 3.4, GROUND + 0.23, arch_z - 1.0), dark, 0.45
	)

	# Devrilmiş sütunlar.
	var fallen_positions: Array[Vector3] = [
		Vector3(CENTER.x - 5.2, GROUND + 0.38, CENTER.y + 3.9),
		Vector3(CENTER.x + 5.3, GROUND + 0.38, CENTER.y - 2.2),
		Vector3(CENTER.x - 2.7, GROUND + 0.35, CENTER.y - 5.2),
	]
	for i in fallen_positions.size():
		var fallen := _add_box(
			"FallenPillar_%d" % i, Vector3(3.4, 0.72, 0.72), fallen_positions[i], dark,
			_rng.randf_range(0.0, PI)
		)
		fallen.rotate_object_local(Vector3.RIGHT, _rng.randf_range(-0.08, 0.08))

	# Enkaz parçaları.
	for i in 14:
		var angle := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(1.8, 7.4)
		var size := Vector3(
			_rng.randf_range(0.35, 1.1), _rng.randf_range(0.2, 0.5), _rng.randf_range(0.35, 1.1)
		)
		_add_box(
			"Rubble_%d" % i, size,
			Vector3(CENTER.x + cos(angle) * radius, GROUND + size.y * 0.4, CENTER.y + sin(angle) * radius),
			moss if i % 4 == 0 else dark, _rng.randf_range(0.0, PI)
		)

	# Sunak.
	_add_box(
		"AltarBase", Vector3(2.5, 1.0, 2.5),
		Vector3(CENTER.x, GROUND + 0.5, CENTER.y), stone, 0.0
	)
	_add_box(
		"AltarTop", Vector3(3.15, 0.22, 3.15),
		Vector3(CENTER.x, GROUND + 1.11, CENTER.y), dark, 0.0
	)
	_add_box_collision(Vector3(3.15, 1.22, 3.15), Vector3(CENTER.x, GROUND + 0.61, CENTER.y), 0.0)
	var rune := MeshFactory.rune_material()
	for i in 4:
		var off := Vector3(0.0, 0.0, 0.0)
		var size := Vector3(2.1, 0.035, 0.1)
		if i == 1:
			size = Vector3(0.1, 0.035, 2.1)
		elif i == 2:
			size = Vector3(1.4, 0.035, 0.08)
		elif i == 3:
			size = Vector3(0.08, 0.035, 1.4)
		var strip := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		strip.mesh = box
		strip.material_override = rune
		strip.position = Vector3(CENTER.x, GROUND + 1.23, CENTER.y) + off
		root.add_child(strip)

	# Sunağın etrafında dönen kristal parçalar (küçük, sadece dekor).
	for i in 3:
		var shard := MeshInstance3D.new()
		shard.mesh = MeshFactory.make_crystal()
		shard.material_override = MeshFactory.crystal_material()
		shard.scale = Vector3.ONE * 0.28
		shard.position = Vector3(
			CENTER.x + cos(TAU * i / 3.0) * 1.4,
			GROUND + 1.35,
			CENTER.y + sin(TAU * i / 3.0) * 1.4
		)
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(shard)

	var altar_light := OmniLight3D.new()
	altar_light.position = Vector3(CENTER.x, GROUND + 2.1, CENTER.y)
	altar_light.light_color = Color(0.32, 0.95, 0.85)
	altar_light.light_energy = 0.75
	altar_light.omni_range = 7.0
	altar_light.shadow_enabled = false
	root.add_child(altar_light)

	# Görev ışık sütunu.
	beacon = Node3D.new()
	beacon.name = "QuestBeacon"
	beacon.visible = false
	beacon.position = Vector3(CENTER.x, GROUND + 11.0, CENTER.y)
	root.add_child(beacon)

	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.8
	beam_mesh.bottom_radius = 1.25
	beam_mesh.height = 22.0
	beam_mesh.radial_segments = 16
	beam_mesh.rings = 1
	beam_mesh.cap_top = false
	beam_mesh.cap_bottom = false
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = BEAM_SHADER
	beam_mesh.material = beam_mat
	var beam := MeshInstance3D.new()
	beam.mesh = beam_mesh
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(beam)

	banner_light = OmniLight3D.new()
	banner_light.position = Vector3(0.0, -8.5, 0.0)
	banner_light.light_color = Color(1.0, 0.78, 0.3)
	banner_light.light_energy = 1.8
	banner_light.omni_range = 13.0
	banner_light.shadow_enabled = false
	beacon.add_child(banner_light)

	altar_spot = Vector3(CENTER.x, GROUND + 1.22, CENTER.y)
	tablet_spot = Vector3(CENTER.x + 4.2, GROUND, CENTER.y + 3.6)


func set_completed(value: bool) -> void:
	if is_instance_valid(beacon):
		beacon.visible = value


func _build_pillar(
	pos: Vector3, height: float, stone: Material, moss: Material, mossy: bool
) -> void:
	_build_column(pos, height, stone, moss, mossy)
	var cap := _add_box(
		"PillarCap", Vector3(1.15, 0.18, 1.15),
		pos + Vector3(0.0, height + 0.09, 0.0), stone, _rng.randf_range(0.0, 0.4)
	)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _build_column(
	pos: Vector3, height: float, stone: Material, moss: Material, mossy: bool
) -> void:
	var pieces := maxi(1, int(round(height / 0.85)))
	var piece_height := height / float(pieces)
	var y := 0.0
	for i in pieces:
		var size := Vector3(
			_rng.randf_range(0.78, 0.92), piece_height * 0.98, _rng.randf_range(0.78, 0.92)
		)
		_add_box(
			"PillarStone", size, pos + Vector3(0.0, y + piece_height * 0.5, 0.0),
			stone if i % 2 == 0 else stone, _rng.randf_range(-0.06, 0.06)
		)
		y += piece_height
	if mossy:
		var moss_patch := _add_box(
			"MossBand", Vector3(0.94, 0.16, 0.94),
			pos + Vector3(0.0, height * 0.62, 0.0), moss, 0.0
		)
		moss_patch.scale = Vector3(1.02, 1.0, 1.02)
	_add_box_collision(Vector3(0.95, height, 0.95), pos + Vector3(0.0, height * 0.5, 0.0), 0.0)


func _add_box(
	name_value: String, size: Vector3, pos: Vector3, material: Material, yaw: float
) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = name_value
	instance.mesh = mesh
	instance.position = pos
	instance.rotation.y = yaw
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(instance)
	return instance


func _add_box_collision(size: Vector3, pos: Vector3, yaw: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = pos
	collider.rotation.y = yaw
	_body.add_child(collider)


func _add_rune_ring(parent: Node3D, radius: float, y: float, color: Color) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = radius - 0.07
	ring.outer_radius = radius + 0.07
	ring.rings = 40
	ring.ring_segments = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	mat.roughness = 0.4
	ring.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = ring
	instance.position = Vector3(CENTER.x, y, CENTER.y)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
