extends RefCounted
## Individual settled posture. A transient expression of safety in a calm flock,
## not a progression score, a need to satisfy, or a modifier to recruitment.

const MAX_BIAS := 0.17
const CALM_SPEED := 0.20
const NEAR_SLOT := 0.65
const COMPANION_RADIUS := 4.5
var _id: int
var _comfort := 0.0

func _init(id: int) -> void:
	_id = id

func advance(delta: float, leader_speed: float, slot_error: float, nearest_companion: float, detouring: bool) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	# Infinity is a valid nearest-companion value: no fellow follower present.
	if not is_finite(leader_speed) or not is_finite(slot_error) or is_nan(nearest_companion) or leader_speed < 0.0 or slot_error < 0.0 or nearest_companion < 0.0:
		return
	var settled := not detouring and leader_speed <= CALM_SPEED and slot_error <= NEAR_SLOT and nearest_companion <= COMPANION_RADIUS
	# Individual response rates make a flock settle asynchronously, yet deterministically.
	var rate := 0.38 + float(posmod(_id * 7, 9)) * 0.035
	_comfort = move_toward(_comfort, 1.0 if settled else 0.0, delta * (rate if settled else 3.0))

func comfort() -> float:
	return _comfort

func resting_offset(slot: Vector3) -> Vector3:
	# Stay within a small safe fraction of the existing fixed slots; no crossover.
	var radial := Vector3(slot.x, 0.0, slot.z).normalized()
	var tangent := Vector3(-radial.z, 0.0, radial.x)
	var inward := 0.09 + float(posmod(_id * 3, 5)) * 0.015
	var lateral := float(posmod(_id * 5, 7) - 3) * 0.01
	return (-radial * inward + tangent * lateral).limit_length(MAX_BIAS) * _comfort

func attentive() -> bool:
	# Some individuals calmly watch their shepherd, while others look around.
	return _comfort > 0.70 and posmod(_id, 3) != 1
