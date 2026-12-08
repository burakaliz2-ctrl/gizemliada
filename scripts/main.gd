extends Node3D
## Oyunun giriş noktası. Atmosferi, adayı, oyuncuyu ve arayüzü bir araya getirir.

const ISLAND_SCENE: PackedScene = preload("res://scenes/world/island.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const HUD_SCENE: PackedScene = preload("res://ui/hud.tscn")

var island: IslandWorld
var player: PlayerController
var hud: CanvasLayer


func _enter_tree() -> void:
	GameState.reset()


func _ready() -> void:
	_setup_atmosphere()

	island = ISLAND_SCENE.instantiate() as IslandWorld
	island.name = "Island"
	add_child(island)

	player = PLAYER_SCENE.instantiate() as PlayerController
	player.name = "Player"
	add_child(player)
	player.set_spawn(island.get_spawn_position())
	player.camera_rig.set_view(0.0, -0.2)

	hud = HUD_SCENE.instantiate() as CanvasLayer
	hud.name = "HUD"
	add_child(hud)


func _setup_atmosphere() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.19, 0.4, 0.64)
	sky_material.sky_horizon_color = Color(0.78, 0.85, 0.84)
	sky_material.sky_curve = 0.11
	sky_material.sky_energy_multiplier = 0.95
	sky_material.ground_bottom_color = Color(0.1, 0.18, 0.22)
	sky_material.ground_horizon_color = Color(0.62, 0.72, 0.7)
	sky_material.ground_curve = 0.08
	sky_material.sun_angle_max = 24.0
	sky_material.sun_curve = 0.12

	var sky := Sky.new()
	sky.sky_material = sky_material

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 1.0
	environment.ambient_light_energy = 0.95
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.05
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.64, 0.73, 0.78)
	environment.fog_light_energy = 0.8
	environment.fog_density = 0.0032
	environment.fog_sky_affect = 0.45
	environment.fog_aerial_perspective = 0.25

	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-50.0, -38.0, 0.0)
	sun.light_color = Color(1.0, 0.93, 0.79)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 78.0
	sun.directional_shadow_split_1 = 0.25
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.name = "SkyFill"
	fill.rotation_degrees = Vector3(-26.0, 142.0, 0.0)
	fill.light_color = Color(0.62, 0.78, 0.95)
	fill.light_energy = 0.24
	fill.shadow_enabled = false
	add_child(fill)
