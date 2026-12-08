class_name ThirdPersonCamera
extends Node3D
## Üçüncü şahıs kamera: fare ile yaw/pitch, ışın testiyle engel önleme.
## Kamera, oyuncunun göğüs hizasındaki bir pivotun arkasında durur.

@export var distance := 4.7
@export var min_distance := 0.9
@export var mouse_sensitivity := 0.0024
@export var collision_mask: int = 1

var yaw := 0.0
var pitch := -0.18
var _pivot: Node3D
var _camera: Camera3D
var _current_distance: float = 4.7
var _player: CharacterBody3D


func _ready() -> void:
	_player = get_parent() as CharacterBody3D
	top_level = false

	_pivot = Node3D.new()
	_pivot.name = "PitchPivot"
	add_child(_pivot)

	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.fov = 68.0
	_camera.near = 0.08
	_camera.far = 400.0
	_camera.position = Vector3(0.0, 0.0, distance)
	_camera.current = true
	_pivot.add_child(_camera)

	_current_distance = distance


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		yaw -= motion.relative.x * mouse_sensitivity
		pitch -= motion.relative.y * mouse_sensitivity
		pitch = clampf(pitch, -1.05, 0.55)


func _physics_process(delta: float) -> void:
	rotation.y = yaw
	_pivot.rotation.x = pitch

	var wanted := distance
	var from := _pivot.global_position
	var back := _pivot.global_transform.basis.z.normalized()
	var to := from + back * distance

	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to, collision_mask, [_player.get_rid()])
	query.hit_from_inside = false
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var hit_distance := from.distance_to(hit.position) - 0.28
		wanted = clampf(hit_distance, min_distance, distance)

	if wanted < _current_distance:
		_current_distance = wanted  # Engele girince anında yaklaş, içinden geçme.
	else:
		_current_distance = lerpf(_current_distance, wanted, 1.0 - exp(-7.0 * delta))

	_camera.position = Vector3(0.0, 0.0, _current_distance)


func set_view(new_yaw: float, new_pitch: float) -> void:
	yaw = new_yaw
	pitch = clampf(new_pitch, -1.05, 0.55)
