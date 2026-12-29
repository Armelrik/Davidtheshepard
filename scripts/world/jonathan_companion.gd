extends "res://scripts/narrative/villager.gd"
## A short authored support action on the clear side of the courtyard.
## No collision/path guessing: the chapter chooses unobstructed waypoints.
const Bundle := preload("res://scripts/world/jonathan_delivery.gd")
const DELIVERY_SPEED := 2.2
signal arrived
var delivery_started := false
var carrying_bundle := false
var delivery_complete := false
var source_point: Vector3
var drop_point: Vector3
var _parcel: Node3D
var _ground_bundle: Node3D

func _ready() -> void:
	super._ready()
	_parcel = Bundle.make_bundle(_visual)
	_parcel.position = Vector3(0,0.82,0.48)
	_parcel.scale = Vector3.ONE * 0.67
	_parcel.hide()

func start_delivery(source: Vector3, destination: Vector3, source_bundle: Node3D) -> bool:
	if delivery_started or delivery_complete or not source.is_finite() or not destination.is_finite():
		return false
	source_point = source
	drop_point = destination
	_ground_bundle = source_bundle
	delivery_started = true
	return true

func _physics_process(delta: float) -> void:
	_walking = false
	if not delivery_started or delivery_complete or get_tree().paused or not is_finite(delta) or delta <= 0.0:
		return
	var target := drop_point if carrying_bundle else source_point
	var planar := target - global_position
	if planar.length() > 0.03:
		global_position = global_position.move_toward(target, DELIVERY_SPEED * delta)
		_walking = true
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(planar.x, planar.z), clampf(delta * 6.0, 0.0, 1.0))
		return
	if not carrying_bundle:
		carrying_bundle = true
		if is_instance_valid(_ground_bundle):
			_ground_bundle.hide()
		_parcel.show()
	else:
		carrying_bundle = false
		delivery_complete = true
		_parcel.hide()
		arrived.emit()
