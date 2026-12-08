extends Node

var main: Node
var _frames := 0
var _shots_dir := "user://screenshots"
var _shot_index := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots_dir))
	var packed: PackedScene = load("res://scenes/main.tscn")
	main = packed.instantiate()
	add_child(main)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 2:
		_shot("00_start")
	if _frames == 3:
		main.hud.begin_game()
	if _frames == 40:
		_shot("01_spawn")
	if _frames == 44:
		_move_player(Vector3(22.0, 5.5, 7.0), 0.15, -0.22)
	if _frames == 75:
		_shot("02_ruins")
	if _frames == 79:
		_move_player(Vector3(-13.0, 4.2, 20.0), 0.0, -0.18)
	if _frames == 110:
		_shot("03_lake")
	if _frames == 114:
		_move_player(Vector3(8.0, 12.0, 26.0), 0.55, -0.35)
	if _frames == 145:
		_shot("04_overview")
	if _frames == 149:
		var shards := get_tree().get_nodes_in_group("collectibles")
		if not shards.is_empty():
			var shard := shards[0] as Node3D
			if shard != null:
				_move_player(shard.global_position + Vector3(0.0, 0.0, 2.2), 0.0, -0.24)
	if _frames == 185:
		_shot("05_shard")
	if _frames > 200:
		get_tree().quit()


func _move_player(position: Vector3, yaw: float, pitch: float) -> void:
	main.player.global_position = position
	main.player.velocity = Vector3.ZERO
	main.player.camera_rig.set_view(yaw, pitch)


func _shot(name_value: String) -> void:
	_shot_index += 1
	var image := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [_shots_dir, name_value]
	image.save_png(path)
	print("SHOT ", ProjectSettings.globalize_path(path))
