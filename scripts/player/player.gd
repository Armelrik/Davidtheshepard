extends CharacterBody3D

signal flock_called(origin: Vector3)

const Interaction = preload("res://scripts/player/interaction.gd")

@export var speed := 6.5
## Visual only: 0 shepherd, 1 king, 2 elder. Set before entering the scene.
@export_range(0, 2, 1) var life_stage := 0
var view_yaw := 0.0
@onready var visual: Node3D = $Visual
@onready var interaction: Node3D = $Interaction

func _ready() -> void:
	visual.set_life_stage(life_stage)
	interaction.target_interacted.connect(_on_target_interacted)

func _on_target_interacted(target: Node3D) -> void:
	# Accepted interactions orient only the visible model. Dialogues may have
	# paused the tree synchronously before the router emits this signal.
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	var local_target := to_local(target.global_position)
	if local_target.is_finite() and Vector2(local_target.x, local_target.z).length_squared() > 0.0001:
		visual.rotation.y = atan2(-local_target.x, -local_target.z)
	if not get_tree().paused and target.has_method("interaction_gesture") and target.interaction_gesture() == &"pickup":
		visual.play_pickup()

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var world_direction := Vector3(direction.x, 0.0, direction.y).rotated(Vector3.UP, view_yaw)
	velocity.x = world_direction.x * speed
	velocity.z = world_direction.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 20.0 * delta
	move_and_slide()

	if direction.length() > 0.01:
		var target := atan2(-world_direction.x, -world_direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, target, 1.0 - exp(-12.0 * delta))

	var actual := get_real_velocity()
	var planar_speed := Vector2(actual.x, actual.z).length()
	visual.update_pose(delta, planar_speed, speed)

	if Input.is_action_just_pressed("call_flock") and interaction.request(self) == Interaction.Result.FLOCK:
		visual.play_call()
		flock_called.emit(global_position)
