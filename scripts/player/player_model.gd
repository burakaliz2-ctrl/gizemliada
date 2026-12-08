class_name PlayerModel
extends Node3D
## Oyuncunun tamamen kodla üretilen, düşük poligonlu görsel modeli.
## Yürüme/koşma sırasında kol ve bacakları basitçe sallar.

var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _walk_time := 0.0
var _blend := 0.0
var _base_y := 0.0


func _ready() -> void:
	_base_y = position.y
	_build_model()


func _build_model() -> void:
	var jacket := Color(0.16, 0.52, 0.62)
	var jacket_dark := Color(0.11, 0.38, 0.47)
	var trousers := Color(0.22, 0.24, 0.34)
	var leather := Color(0.42, 0.27, 0.16)
	var skin := Color(0.94, 0.75, 0.58)
	var straw := Color(0.88, 0.72, 0.38)

	# Bacaklar (kalçadan dönen pivotlar)
	_leg_l = _pivot(Vector3(-0.17, 0.78, 0.0))
	_leg_r = _pivot(Vector3(0.17, 0.78, 0.0))
	for leg in [_leg_l, _leg_r]:
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.13
		capsule.height = 0.66
		capsule.radial_segments = 8
		capsule.rings = 2
		_add_mesh(capsule, trousers, Vector3(0.0, -0.33, 0.0), leg)

		var boot := BoxMesh.new()
		boot.size = Vector3(0.24, 0.16, 0.34)
		_add_mesh(boot, leather, Vector3(0.0, -0.64, -0.06), leg)

	# Gövde
	var torso := CapsuleMesh.new()
	torso.radius = 0.3
	torso.height = 0.92
	torso.radial_segments = 10
	torso.rings = 3
	_add_mesh(torso, jacket, Vector3(0.0, 1.22, 0.0))

	var belt := CylinderMesh.new()
	belt.top_radius = 0.3
	belt.bottom_radius = 0.31
	belt.height = 0.12
	belt.radial_segments = 10
	_add_mesh(belt, leather, Vector3(0.0, 0.83, 0.0))

	# Sırt çantası
	var pack := BoxMesh.new()
	pack.size = Vector3(0.4, 0.44, 0.22)
	_add_mesh(pack, leather, Vector3(0.0, 1.3, 0.29))
	var strap := BoxMesh.new()
	strap.size = Vector3(0.06, 0.34, 0.05)
	_add_mesh(strap, jacket_dark, Vector3(-0.21, 1.38, -0.27))
	_add_mesh(strap, jacket_dark, Vector3(0.21, 1.38, -0.27))

	# Kollar (omuzdan dönen pivotlar)
	_arm_l = _pivot(Vector3(-0.37, 1.5, 0.0))
	_arm_r = _pivot(Vector3(0.37, 1.5, 0.0))
	for arm in [_arm_l, _arm_r]:
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.1
		capsule.height = 0.56
		capsule.radial_segments = 8
		capsule.rings = 2
		_add_mesh(capsule, jacket, Vector3(0.0, -0.28, 0.0), arm)
		var hand := SphereMesh.new()
		hand.radius = 0.1
		hand.height = 0.2
		hand.radial_segments = 8
		hand.rings = 4
		_add_mesh(hand, skin, Vector3(0.0, -0.57, 0.0), arm)

	# Boyun atkısı
	var scarf := TorusMesh.new()
	scarf.inner_radius = 0.2
	scarf.outer_radius = 0.31
	scarf.rings = 8
	scarf.ring_segments = 10
	var scarf_mat := _material(Color(0.78, 0.24, 0.2))
	scarf.material = scarf_mat
	var scarf_instance := MeshInstance3D.new()
	scarf_instance.mesh = scarf
	scarf_instance.position = Vector3(0.0, 1.6, 0.0)
	scarf_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(scarf_instance)

	# Kafa
	var head := SphereMesh.new()
	head.radius = 0.27
	head.height = 0.54
	head.radial_segments = 12
	head.rings = 6
	_add_mesh(head, skin, Vector3(0.0, 1.83, 0.0))

	# Gözler (karakter -Z yönüne bakar)
	var eye := SphereMesh.new()
	eye.radius = 0.038
	eye.height = 0.076
	eye.radial_segments = 8
	eye.rings = 4
	_add_mesh(eye, Color(0.12, 0.12, 0.16), Vector3(-0.09, 1.86, -0.235))
	_add_mesh(eye, Color(0.12, 0.12, 0.16), Vector3(0.09, 1.86, -0.235))

	# Kaşif şapkası
	var brim := CylinderMesh.new()
	brim.top_radius = 0.43
	brim.bottom_radius = 0.43
	brim.height = 0.05
	brim.radial_segments = 12
	_add_mesh(brim, straw, Vector3(0.0, 2.04, 0.0))
	var hat := CylinderMesh.new()
	hat.top_radius = 0.24
	hat.bottom_radius = 0.28
	hat.height = 0.26
	hat.radial_segments = 12
	_add_mesh(hat, straw, Vector3(0.0, 2.16, 0.0))
	var band := CylinderMesh.new()
	band.top_radius = 0.29
	band.bottom_radius = 0.29
	band.height = 0.06
	band.radial_segments = 12
	_add_mesh(band, jacket_dark, Vector3(0.0, 2.08, 0.0))


func animate(horizontal_speed: float, max_speed: float, grounded: bool, delta: float) -> void:
	var ratio := clampf(horizontal_speed / maxf(max_speed, 0.001), 0.0, 1.0)
	_blend = lerpf(_blend, ratio, clampf(delta * 10.0, 0.0, 1.0))
	_walk_time += delta * (3.2 + ratio * 7.5)

	var swing := sin(_walk_time) * 0.62 * _blend
	if grounded:
		_leg_l.rotation.x = swing
		_leg_r.rotation.x = -swing
		_arm_l.rotation.x = -swing * 0.8
		_arm_r.rotation.x = swing * 0.8
		position.y = _base_y + absf(sin(_walk_time * 2.0)) * 0.045 * _blend
	else:
		var tuck := 0.35
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, -tuck, delta * 8.0)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, tuck, delta * 8.0)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -0.7, delta * 8.0)
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -0.7, delta * 8.0)
		position.y = _base_y


func _pivot(at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	add_child(node)
	return node


func _add_mesh(mesh: Mesh, color: Color, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	if mesh is PrimitiveMesh:
		(mesh as PrimitiveMesh).material = _material(color)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(instance)
	return instance


func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.92
	mat.metallic = 0.0
	return mat
