extends Node3D
## Altındaki WorldRegion düğümlerini oyuncuya olan uzaklığa göre yönetir.
## Bu prototipte tüm bölgeler görünür kalır; eşikler ileride düşürülebilir.

@export var check_interval := 0.35

var _player: Node3D
var _timer := 0.0


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = check_interval

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		return

	for child in get_children():
		if child is WorldRegion:
			(child as WorldRegion).update_streaming(_player.global_position)
