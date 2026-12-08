class_name IslandWorld
extends Node3D
## Adanın dört bölgesini, arazisini, suyunu, kalıntılarını ve toplanabilirlerini kurar.
## Dünya tamamen prosedürel üretilir; bu yüzden tek bir .blend/.glb dosyası yoktur.

const COLLECTIBLE_SCENE: PackedScene = preload("res://scenes/interactables/collectible.tscn")
const TABLET_SCENE: PackedScene = preload("res://scenes/interactables/lore_tablet.tscn")

const REGION_RECTS := {
	"NW": Rect2(-64.0, -64.0, 64.0, 64.0),
	"NE": Rect2(0.0, -64.0, 64.0, 64.0),
	"SW": Rect2(-64.0, 0.0, 64.0, 64.0),
	"SE": Rect2(0.0, 0.0, 64.0, 64.0),
}
const CHUNK_CELLS := 48

var terrain: TerrainGenerator
var regions: Dictionary = {}

var _ruins: RuinsBuilder
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20240717
	terrain = TerrainGenerator.new()

	_build_regions()
	_build_terrain_chunks()
	_build_water()
	_build_distant_mountains()
	_build_ruins()

	var spots := _make_collectible_spots()
	_scatter_props(spots)
	_spawn_collectibles(spots)
	_spawn_tablet()

	GameState.quest_changed.connect(_on_quest_changed)
	GameState.register_shard_total(spots.size())


func get_spawn_position() -> Vector3:
	var point := Vector3(
		TerrainGenerator.SPAWN_CENTER.x,
		terrain.height_at(TerrainGenerator.SPAWN_CENTER.x, TerrainGenerator.SPAWN_CENTER.y) + 0.12,
		TerrainGenerator.SPAWN_CENTER.y
	)
	return point


func _build_regions() -> void:
	var container := $Regions as Node3D
	for key: String in REGION_RECTS:
		var rect: Rect2 = REGION_RECTS[key]
		var region := WorldRegion.new()
		region.name = "Region_" + key
		region.region_name = key
		region.center_xz = rect.get_center()
		region.load_distance = 145.0
		region.unload_distance = 195.0
		container.add_child(region)
		regions[key] = region


func _build_terrain_chunks() -> void:
	for key: String in regions:
		var rect: Rect2 = REGION_RECTS[key]
		var region: WorldRegion = regions[key]
		var mesh := terrain.build_chunk_mesh(rect, CHUNK_CELLS)

		var visual := MeshInstance3D.new()
		visual.name = "Terrain_" + key
		visual.mesh = mesh
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		region.add_child(visual)

		var body := StaticBody3D.new()
		body.name = "TerrainCollision_" + key
		body.collision_layer = 1
		body.collision_mask = 0
		var collider := CollisionShape3D.new()
		collider.shape = mesh.create_trimesh_shape()
		body.add_child(collider)
		region.add_child(body)


func _build_water() -> void:
	var water := WaterFeatures.new()
	water.build(self, _rng)


func _build_distant_mountains() -> void:
	var mesh := MeshFactory.make_mountain_range(8801)
	var mountains := MeshInstance3D.new()
	mountains.name = "DistantMountains"
	mountains.mesh = mesh
	mountains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mountains)


func _build_ruins() -> void:
	_ruins = RuinsBuilder.new()
	_ruins.build(regions["NE"], _rng)


func _make_collectible_spots() -> Array[Vector3]:
	var flat_spots: Array[Vector2] = [
		Vector2(5.0, 21.0),
		Vector2(-27.0, 16.0),
		Vector2(-24.0, 10.0),
		Vector2(-16.0, -18.0),
		Vector2(31.0, -24.0),
	]
	var spots: Array[Vector3] = []
	for point in flat_spots:
		var y := terrain.height_at(point.x, point.y)
		spots.append(Vector3(point.x, y + 0.04, point.y))
	spots.append(_ruins.altar_spot)
	return spots


func _scatter_props(spots: Array[Vector3]) -> void:
	var props := PropScatterer.new()
	props.populate(terrain, regions, spots, 99117)


func _spawn_collectibles(spots: Array[Vector3]) -> void:
	for i in spots.size():
		var shard := COLLECTIBLE_SCENE.instantiate() as Collectible
		shard.name = "AyTasi_%d" % (i + 1)
		shard.shard_index = i
		shard.position = spots[i]
		_region_for(spots[i].x, spots[i].z).add_child(shard)


func _spawn_tablet() -> void:
	if _ruins == null:
		return
	var tablet := TABLET_SCENE.instantiate() as LoreTablet
	tablet.name = "LoreTablet"
	tablet.position = _ruins.tablet_spot
	var dx := RuinsBuilder.CENTER.x - _ruins.tablet_spot.x
	var dz := RuinsBuilder.CENTER.y - _ruins.tablet_spot.z
	tablet.rotation.y = atan2(-dx, -dz)
	_region_for(tablet.position.x, tablet.position.z).add_child(tablet)


func _region_for(x: float, z: float) -> Node3D:
	if z < 0.0:
		return regions["NW"] if x < 0.0 else regions["NE"]
	return regions["SW"] if x < 0.0 else regions["SE"]


func _on_quest_changed(
	_title: String, _description: String, _progress: int, _goal: int, completed: bool
) -> void:
	if _ruins != null:
		_ruins.set_completed(completed)
