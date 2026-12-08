extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	_build_environment()
	_build_island()
	_build_decorations()
	_spawn_player()
	_build_hud()

func _material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.43, 0.72)
	sky_material.sky_horizon_color = Color(0.65, 0.83, 0.91)
	sky_material.ground_bottom_color = Color(0.12, 0.28, 0.31)
	sky_material.ground_horizon_color = Color(0.62, 0.78, 0.76)
	sky_material.sun_angle_max = 18.0
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.82, 0.95)
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = environment
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

	var water := MeshInstance3D.new()
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(240, 240)
	water.mesh = water_mesh
	water.position.y = -0.35
	var water_mat := _material(Color(0.055, 0.43, 0.62), 0.28)
	water_mat.metallic = 0.12
	water.material_override = water_mat
	add_child(water)

func _build_island() -> void:
	# Pale sand foundation and a raised green center create a simple readable shoreline.
	_add_cylinder("SandIsland", 30.0, 2.2, Vector3(0, -1.15, 0), Color(0.88, 0.75, 0.49))
	_add_cylinder("GrassPlateau", 26.5, 0.32, Vector3(0, -0.08, 0), Color(0.31, 0.57, 0.29))
	# Small uneven grass patches soften the otherwise clean circular edge.
	for i in range(18):
		var angle := TAU * float(i) / 18.0
		var radius := rng.randf_range(24.8, 26.1)
		var patch := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = rng.randf_range(1.2, 2.2)
		mesh.height = 0.28
		patch.mesh = mesh
		patch.position = Vector3(cos(angle) * radius, -0.02, sin(angle) * radius)
		patch.scale.y = 0.18
		patch.material_override = _material(Color(0.34, rng.randf_range(0.53, 0.63), 0.27))
		add_child(patch)

func _add_cylinder(label: String, radius: float, height: float, pos: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 64
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material(color)
	body.add_child(mesh_instance)
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	shape.shape = cylinder
	body.add_child(shape)
	add_child(body)

func _build_decorations() -> void:
	# Trees are deliberately kept away from the central starting clearing.
	for i in range(34):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(9.0, 22.5)
		var p := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		if p.length() < 8.0:
			continue
		_add_tree(p, rng.randf_range(0.8, 1.35))
	for i in range(24):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(7.0, 25.0)
		_add_rock(Vector3(cos(angle) * radius, 0.0, sin(angle) * radius), rng.randf_range(0.45, 1.15))
	_add_landmark(Vector3(-13, 0, -12))

func _add_tree(pos: Vector3, size: float) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * size
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 2.8
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.35
	trunk.material_override = _material(Color(0.38, 0.22, 0.12))
	tree.add_child(trunk)
	for j in range(3):
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 1.25 - j * 0.12
		crown_mesh.height = 1.9
		crown.mesh = crown_mesh
		crown.position = Vector3(rng.randf_range(-0.32, 0.32), 2.55 + j * 0.55, rng.randf_range(-0.25, 0.25))
		crown.material_override = _material([Color(0.12, 0.39, 0.22), Color(0.17, 0.48, 0.25), Color(0.24, 0.55, 0.29)][j])
		tree.add_child(crown)
	add_child(tree)

func _add_rock(pos: Vector3, size: float) -> void:
	var rock := StaticBody3D.new()
	rock.position = pos + Vector3(0, size * 0.42, 0)
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 1.55
	mesh_instance.mesh = mesh
	mesh_instance.scale = Vector3(1.25, 0.8, 0.9)
	mesh_instance.rotation_degrees = Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 180), rng.randf_range(-10, 10))
	mesh_instance.material_override = _material(Color(0.39, 0.43, 0.43))
	rock.add_child(mesh_instance)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = size * 0.85
	shape.shape = sphere
	shape.scale = Vector3(1.25, 0.8, 0.9)
	rock.add_child(shape)
	add_child(rock)

func _add_landmark(pos: Vector3) -> void:
	var marker := Node3D.new()
	marker.position = pos
	var stone := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.2, 2.5, 1.0)
	stone.mesh = box
	stone.position.y = 1.2
	stone.material_override = _material(Color(0.48, 0.46, 0.39))
	marker.add_child(stone)
	var rune := MeshInstance3D.new()
	var rune_mesh := BoxMesh.new()
	rune_mesh.size = Vector3(0.12, 1.1, 0.08)
	rune.mesh = rune_mesh
	rune.position = Vector3(0, 1.3, -0.54)
	rune.material_override = _material(Color(0.25, 0.82, 0.95), 0.35)
	marker.add_child(rune)
	add_child(marker)

func _spawn_player() -> void:
	var player := CharacterBody3D.new()
	player.set_script(PLAYER_SCRIPT)
	player.name = "Player"
	player.position = Vector3(0, 1.2, 4)
	add_child(player)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	var label := Label.new()
	label.text = "GİZEMLİ ADA   •   Keşfe başla\nWASD: Hareket   Shift: Koş   Space: Zıpla\nFare: Kamerayı döndür   ESC: Fareyi serbest bırak"
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(0.95, 0.97, 0.91))
	panel.add_child(label)
	layer.add_child(panel)
	add_child(layer)
