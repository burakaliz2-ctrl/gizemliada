class_name LoreTablet
extends Node3D
## Antik taş tablet; E ile okunabilir. Tekrar okunabilir bir çevre etkileşimi.

var lore_text := (
	"“Ada, onu dinleyenlere yol gösterir. Fırtına Ay Taşları'nı dört bir yana savurdu; "
	+ "parçalar yeniden bir araya geldiğinde sunak yeniden ışıyacak.”"
)


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interact_prompt() -> String:
	return "E   Taş Tableti Oku"


func interact(_player: Node) -> void:
	GameState.notification.emit(lore_text)


func _build_visual() -> void:
	var stone := MeshFactory.stone_material()
	var dark := MeshFactory.stone_dark_material()
	var rune := MeshFactory.rune_material(Color(0.4, 1.0, 0.88))

	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(1.5, 0.25, 0.8)
	base_mesh.material = dark
	base.mesh = base_mesh
	base.position.y = 0.12
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(base)

	var slab := MeshInstance3D.new()
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(1.25, 1.75, 0.24)
	slab_mesh.material = stone
	slab.mesh = slab_mesh
	slab.position = Vector3(0.0, 1.05, 0.0)
	slab.rotation.x = -0.1
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(slab)

	for i in 4:
		var line := MeshInstance3D.new()
		var line_mesh := BoxMesh.new()
		line_mesh.size = Vector3(0.72 - i * 0.1, 0.035, 0.02)
		line_mesh.material = rune
		line.mesh = line_mesh
		line.position = Vector3(rng_offset(i), 1.48 - i * 0.22, -0.13)
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)

	var symbol := MeshInstance3D.new()
	var symbol_mesh := BoxMesh.new()
	symbol_mesh.size = Vector3(0.16, 0.42, 0.02)
	symbol_mesh.material = rune
	symbol.mesh = symbol_mesh
	symbol.position = Vector3(0.0, 0.62, -0.13)
	symbol.rotation.z = 0.7
	symbol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(symbol)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.3, 1.9, 0.7)
	collider.shape = shape
	collider.position.y = 0.95
	body.add_child(collider)
	add_child(body)


func rng_offset(index: int) -> float:
	return -0.12 + float(index % 3) * 0.03
