extends CharacterBody3D

const Geometry = preload("res://scripts/world/geometry.gd")
@export var sheep_id := 0
var following := false
var leader: Node3D
var home := Vector3.ZERO
var visual: Node3D
var phase := 0.0
var lost_marker: MeshInstance3D

func _ready() -> void:
	home = global_position
	phase = float(sheep_id) * 1.73
	visual = Node3D.new()
	add_child(visual)
	Geometry.sph(visual, Vector3(0, 0.66, 0.03), Vector3(1.02, 0.88, 1.30), Color("#f3ebd7"))
	Geometry.sph(visual, Vector3(0, 0.68, -0.60), Vector3(0.55, 0.65, 0.55), Color("#b38e70"))
	for x in [-0.30, 0.30]:
		Geometry.sph(visual, Vector3(x, 0.78, -0.53), Vector3(0.35, 0.20, 0.35), Color("#9b7659"))
		for z in [-0.31, 0.38]:
			Geometry.box(visual, Vector3(x, 0.24, z), Vector3(0.15, 0.47, 0.16), Color("#806c57"))
	lost_marker = Geometry.sph(visual, Vector3(0, 1.45, 0), Vector3(0.21, 0.21, 0.21), Color("#e6bc51"))
	lost_marker.visible = sheep_id == 9

func recruit(player: Node3D) -> void:
	leader = player
	following = true
	lost_marker.visible = false

func _physics_process(delta: float) -> void:
	phase += delta * 0.48
	var target := home + Vector3(cos(phase) * 1.4, 0, sin(phase) * 1.4)
	if following and is_instance_valid(leader):
		var angle := float(sheep_id) * TAU / 10.0
		var radius := 2.4 + (sheep_id % 3) * 0.85
		target = leader.global_position + Vector3(cos(angle) * radius, 0, sin(angle) * radius)
	var offset := target - global_position
	offset.y = 0.0
	var direction := offset.normalized() if offset.length() > 0.35 else Vector3.ZERO
	var pace := 7.3 if following else 0.8
	velocity.x = direction.x * pace
	velocity.z = direction.z * pace
	velocity.y = 0.0 if is_on_floor() else velocity.y - delta * 20.0
	move_and_slide()
	if direction.length_squared() > 0.01:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-direction.x, -direction.z), minf(delta * 8.0, 1.0))
