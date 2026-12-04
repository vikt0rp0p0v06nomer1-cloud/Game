extends CharacterBody3D

signal eliminated(enemy: Node3D)
@export var health := 100.0
@export var move_speed := 1.7
var target: Node3D
var attack_cooldown := 0.0
var gravity := 18.0

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	var to_target := target.global_position - global_position
	to_target.y = 0
	if to_target.length() > 2.2:
		var dir := to_target.normalized()
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z))
	else:
		velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
	attack_cooldown -= delta
	if attack_cooldown <= 0.0 and to_target.length() < 2.5:
		attack_cooldown = 1.2
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.2
	move_and_slide()

func take_damage(amount: float) -> void:
	health -= amount
	if health <= 0:
		eliminated.emit(self)
		queue_free()
