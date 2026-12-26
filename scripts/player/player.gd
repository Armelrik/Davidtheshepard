extends CharacterBody3D

signal flock_called(origin: Vector3)
const Geometry = preload("res://scripts/world/geometry.gd")
@export var speed := 6.5
var visual: Node3D
var stride := 0.0
var legs: Array[Node3D] = []

func _ready() -> void:
	visual = Node3D.new()
	add_child(visual)
	Geometry.cylinder(visual, Vector3(0, 0.88, 0), 0.27, 0.43, 0.95, Color("#cda36c"))
	Geometry.box(visual, Vector3(0, 0.72, 0), Vector3(0.74, 0.12, 0.62), Color("#754530"))
	Geometry.sph(visual, Vector3(0, 1.58, 0), Vector3(0.62, 0.72, 0.62), Color("#9b5b39"))
	Geometry.sph(visual, Vector3(0, 1.77, 0.07), Vector3(0.65, 0.36, 0.61), Color("#49342c"))
	Geometry.box(visual, Vector3(-0.2, 1.06, 0), Vector3(0.24, 0.65, 0.27), Color("#9b5b39"))
	for x in [-0.16, 0.16]:
		legs.append(Geometry.box(visual, Vector3(x, 0.25, 0), Vector3(0.19, 0.46, 0.25), Color("#795942")))
	Geometry.cylinder(visual, Vector3(0.53, 0.93, -0.07), 0.035, 0.045, 1.85, Color("#714e31"), 6)
	var scarf := Geometry.box(visual, Vector3(0.15, 1.03, 0.36), Vector3(0.22, 0.8, 0.08), Color("#517e86"))
	scarf.rotation.z = -0.23

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	velocity.x = direction.x * speed
	velocity.z = direction.y * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 20.0 * delta
	move_and_slide()
	if direction.length() > 0.01:
		var target := atan2(-direction.x, -direction.y)
		visual.rotation.y = lerp_angle(visual.rotation.y, target, minf(delta * 12.0, 1.0))
		stride += delta * 12.0
		legs[0].rotation.x = sin(stride) * 0.4
		legs[1].rotation.x = -sin(stride) * 0.4
	else:
		for leg in legs:
			leg.rotation.x = lerpf(leg.rotation.x, 0.0, minf(delta * 10.0, 1.0))
	if Input.is_action_just_pressed("call_flock"):
		flock_called.emit(global_position)
