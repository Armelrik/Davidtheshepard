extends RefCounted
## Pure steering calculations shared by the sheep.
## The ten formation slots stay fixed in world space to avoid crossover during turns.
## AI-01 navigation will remain a separate concern: no dynamic world contracts here.

const GROUP := &"shepherd_flock"
const SLOT_COUNT := 10
const SLOT_RADIUS := 3.2
const SAFE_DISTANCE := 1.75
const LEADER_CLEARANCE := 1.65
const CRUISE_SPEED := 7.3
const CATCH_UP_SPEED := 9.0
const CATCH_UP_DISTANCE := 5.5
const FOLLOW_RESPONSE := 3.0
const SEPARATION_SPEED := 7.0

static func planar(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)

static func formation_offset(id: int) -> Vector3:
	var angle := float(posmod(id, SLOT_COUNT)) * TAU / SLOT_COUNT
	return Vector3(cos(angle), 0.0, sin(angle)) * SLOT_RADIUS

static func follow_velocity(offset: Vector3, leader_velocity: Vector3) -> Vector3:
	var speed_limit := CRUISE_SPEED
	if offset.length() > CATCH_UP_DISTANCE:
		speed_limit = CATCH_UP_SPEED
	# Feed the shepherd's movement forward so a settled flock follows coherently.
	# Position correction brings late sheep back to their own slots.
	var velocity := offset * FOLLOW_RESPONSE + planar(leader_velocity)
	if offset.length() < 0.08 and leader_velocity.length_squared() < 0.01:
		return Vector3.ZERO
	return velocity.limit_length(speed_limit)

static func separation(offset: Vector3, id: int, peer_id: int) -> Vector3:
	var distance := offset.length()
	if distance >= SAFE_DISTANCE:
		return Vector3.ZERO
	var away: Vector3
	if distance > 0.001:
		away = offset / distance
	else:
		# Deterministic opposite responses if two bodies start at identical positions.
		var low_id := mini(id, peer_id)
		var high_id := maxi(id, peer_id)
		var angle := float(low_id * 17 + high_id * 31) * 0.73
		away = Vector3(cos(angle), 0.0, sin(angle))
		if id > peer_id:
			away = -away
	var proximity := 1.0 - distance / SAFE_DISTANCE
	return away * SEPARATION_SPEED * proximity

static func leader_separation(offset: Vector3, id: int) -> Vector3:
	var distance := offset.length()
	if distance >= LEADER_CLEARANCE:
		return Vector3.ZERO
	var away := offset / distance if distance > 0.001 else formation_offset(id).normalized()
	return away * SEPARATION_SPEED * (1.0 - distance / LEADER_CLEARANCE)
