class_name PlayerController
extends CharacterBody3D
## CharacterBody3D tabanlı oyuncu: yürüme, koşma, zıplama, kamera yönüne dönme
## ve yakındaki etkileşimli nesneleri E ile kullanma.

const WALK_SPEED := 5.0
const SPRINT_SPEED := 8.2
const GROUND_ACCEL := 34.0
const AIR_ACCEL := 11.0
const GROUND_DECEL := 42.0
const AIR_DECEL := 4.0
const JUMP_VELOCITY := 6.2
const GRAVITY := 18.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.12
const INTERACT_RANGE := 3.4
const INTERACT_HEIGHT := 2.5

var spawn_position := Vector3(0.0, 8.0, 0.0)
var _jump_buffer := 0.0
var _coyote := 0.0
var _focus: Node3D = null
var _focus_prompt := ""

@onready var model: PlayerModel = $Model
@onready var camera_rig: ThirdPersonCamera = $CameraRig


func _ready() -> void:
	add_to_group("player")
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(48.0)
	floor_stop_on_slope = true


func set_spawn(point: Vector3) -> void:
	spawn_position = point
	global_position = point
	velocity = Vector3.ZERO


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	_apply_movement(delta)
	_update_focus()
	_handle_interaction()

	move_and_slide()

	if global_position.y < -0.6:
		respawn()

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	model.animate(horizontal_speed, SPRINT_SPEED, is_on_floor(), delta)


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		_coyote = COYOTE_TIME
	else:
		_coyote = maxf(0.0, _coyote - delta)
		velocity.y -= GRAVITY * delta

	if Input.is_action_just_pressed("jump"):
		_jump_buffer = JUMP_BUFFER
	else:
		_jump_buffer = maxf(0.0, _jump_buffer - delta)

	if _jump_buffer > 0.0 and _coyote > 0.0:
		velocity.y = JUMP_VELOCITY
		_jump_buffer = 0.0
		_coyote = 0.0


func _apply_movement(delta: float) -> void:
	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_back", "move_forward")
	)

	var cam_basis := camera_rig.global_transform.basis
	var forward := -cam_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := cam_basis.x
	right.y = 0.0
	right = right.normalized()

	var direction := Vector3.ZERO
	if input.length_squared() > 0.01:
		direction = (right * input.x + forward * input.y).normalized()

	var sprinting := Input.is_action_pressed("sprint")
	var target_speed := SPRINT_SPEED if sprinting else WALK_SPEED
	var target_velocity := direction * target_speed

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var rate: float
	if is_on_floor():
		rate = GROUND_ACCEL if direction != Vector3.ZERO else GROUND_DECEL
	else:
		rate = AIR_ACCEL if direction != Vector3.ZERO else AIR_DECEL
	horizontal = horizontal.move_toward(target_velocity, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if direction.length_squared() > 0.01:
		var target_yaw := atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(
			model.rotation.y, target_yaw, 1.0 - exp(-13.0 * delta)
		)


func _update_focus() -> void:
	var best: Node3D = null
	var best_distance := INTERACT_RANGE
	for node in get_tree().get_nodes_in_group("interactable"):
		if not is_instance_valid(node) or not node is Node3D:
			continue
		var candidate := node as Node3D
		if candidate.is_queued_for_deletion():
			continue
		if not candidate.has_method("get_interact_prompt") or not candidate.has_method("interact"):
			continue
		if absf(candidate.global_position.y - global_position.y) > INTERACT_HEIGHT:
			continue
		var d := global_position.distance_to(candidate.global_position)
		if d < best_distance:
			best_distance = d
			best = candidate

	var prompt := ""
	if best != null:
		prompt = str(best.call("get_interact_prompt"))

	if best != _focus or prompt != _focus_prompt:
		_focus = best
		_focus_prompt = prompt
		GameState.set_prompt(prompt)


func _handle_interaction() -> void:
	if _focus == null or _focus_prompt.is_empty():
		return
	if not Input.is_action_just_pressed("interact"):
		return
	if not GameState.game_is_running:
		return
	_focus.call("interact", self)
	_focus = null
	_focus_prompt = ""
	GameState.set_prompt("")


func respawn() -> void:
	global_position = spawn_position
	velocity = Vector3.ZERO
	GameState.notification.emit("Dalgalar seni kıyıya geri bıraktı.")
