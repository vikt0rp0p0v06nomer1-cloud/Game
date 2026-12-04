extends CharacterBody3D

@export var walk_speed := 5.2
@export var sprint_speed := 7.4
@export var mouse_sensitivity := 0.0022
@onready var pivot: Node3D = $Pivot
@onready var camera: Camera3D = $Pivot/Camera3D
var mobile_move := Vector2.ZERO
var look_delta := Vector2.ZERO
var is_sprinting := false
var gravity := 18.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_view(event.relative)
	if event is InputEventScreenDrag and event.position.x > get_viewport().size.x * 0.38:
		rotate_view(event.relative * 0.75)
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func rotate_view(delta: Vector2) -> void:
	rotate_y(-delta.x * mouse_sensitivity)
	pivot.rotation.x = clampf(pivot.rotation.x - delta.y * mouse_sensitivity, -1.35, 1.35)

func set_mobile_input(move: Vector2, sprint: bool) -> void:
	mobile_move = move
	is_sprinting = sprint

func _physics_process(delta: float) -> void:
	var keyboard := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	var input_dir := (mobile_move + keyboard).limit_length(1.0)
	var basis_dir := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed := sprint_speed if is_sprinting or Input.is_action_pressed("sprint") else walk_speed
	velocity.x = move_toward(velocity.x, basis_dir.x * speed, 24.0 * delta)
	velocity.z = move_toward(velocity.z, basis_dir.z * speed, 24.0 * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.2
	move_and_slide()

func get_aim_origin() -> Vector3:
	return camera.global_position

func get_aim_direction() -> Vector3:
	return -camera.global_transform.basis.z

func get_camera() -> Camera3D:
	return camera
