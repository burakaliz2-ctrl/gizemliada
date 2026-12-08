class_name Collectible
extends Node3D
## Toplanabilir Ay Taşı. Oyuncu E ile etkileşime girince görev ilerler.
## Görsel tamamen kodla üretilir; sahne yalnızca kök düğümü taşır.

var shard_index := 0
var is_collected := false

var _visual: Node3D
var _halo: Sprite3D
var _ring: MeshInstance3D
var _time := 0.0
var _base_height := 0.72


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("collectibles")
	_build_visual()


func _process(delta: float) -> void:
	if is_collected:
		return
	_time += delta
	_visual.position.y = _base_height + sin(_time * 1.9) * 0.1
	_visual.rotation.y += delta * 1.35
	var pulse := 1.0 + sin(_time * 2.6) * 0.06
	_ring.scale = Vector3(pulse, 1.0, pulse)
	if _halo != null:
		_halo.modulate.a = 0.38 + sin(_time * 2.2) * 0.1


func get_interact_prompt() -> String:
	return "E   Ay Taşı Topla"


func interact(_player: Node) -> void:
	if is_collected:
		return
	is_collected = true
	GameState.collect_shard()

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_visual, "position:y", _visual.position.y + 1.1, 0.4)
	tween.tween_property(_visual, "scale", Vector3.ZERO, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(_ring, "scale", Vector3.ZERO, 0.3)
	if _halo != null:
		tween.tween_property(_halo, "modulate:a", 0.0, 0.3)
	tween.finished.connect(queue_free)


func _build_visual() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	_visual.position.y = _base_height
	add_child(_visual)

	var crystal := MeshInstance3D.new()
	crystal.name = "Crystal"
	crystal.mesh = MeshFactory.make_crystal()
	crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(crystal)

	var ring := TorusMesh.new()
	ring.inner_radius = 0.5
	ring.outer_radius = 0.62
	ring.rings = 20
	ring.ring_segments = 4
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.35, 0.95, 1.0)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.2, 0.8, 1.0)
	ring_mat.emission_energy_multiplier = 1.4
	ring_mat.roughness = 0.4
	ring.material = ring_mat
	_ring = MeshInstance3D.new()
	_ring.name = "GroundRing"
	_ring.mesh = ring
	_ring.position.y = 0.06
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 0.9))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)

	_halo = Sprite3D.new()
	_halo.name = "Halo"
	_halo.texture = tex
	_halo.pixel_size = 0.035
	_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_halo.modulate = Color(0.35, 0.9, 1.0, 0.45)
	_halo.position.y = 0.9
	_halo.no_depth_test = false
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo)
