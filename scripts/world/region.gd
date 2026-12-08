class_name WorldRegion
extends Node3D
## Ada, dört bölgeye ayrılmıştır. Her bölge kendi arazi parçasını, bitkilerini
## ve çarpışmalarını taşır. İleride bölge yükleme için mesafe eşikleri burada.

@export var region_name := ""
@export var center_xz := Vector2.ZERO
@export var load_distance := 140.0
@export var unload_distance := 190.0

var _active := true


func update_streaming(player_position: Vector3) -> void:
	var distance := Vector2(player_position.x, player_position.z).distance_to(center_xz)
	if _active and distance > unload_distance:
		_set_active(false)
	elif not _active and distance <= load_distance:
		_set_active(true)


func _set_active(value: bool) -> void:
	if _active == value:
		return
	_active = value
	visible = value
	# Gelecekte burada bölgenin kaynaklarını boşaltmak / yeniden yüklemek için
	# ResourceLoader kullanılabilir. Prototipte görünürlük yeterlidir.


func get_is_active() -> bool:
	return _active
