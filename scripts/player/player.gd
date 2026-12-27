extends CharacterBody3D

signal flock_called(origin: Vector3)

const Interaction = preload("res://scripts/player/interaction.gd")

@export var speed := 6.5
@onready var visual: Node3D = $Visual
@onready var interaction: Node3D = $Interaction

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	velocity.x = direction.x * speed
	velocity.z = direction.y * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 20.0 * delta
	move_and_slide()

	if direction.length() > 0.01:
		var target := atan2(-direction.x, -direction.y)
		visual.rotation.y = lerp_angle(visual.rotation.y, target, 1.0 - exp(-12.0 * delta))

	var actual := get_real_velocity()
	var planar_speed := Vector2(actual.x, actual.z).length()
	visual.update_pose(delta, planar_speed, speed)

	if Input.is_action_just_pressed("call_flock") and interaction.request(self) == Interaction.Result.FLOCK:
		visual.play_call()
		flock_called.emit(global_position)
