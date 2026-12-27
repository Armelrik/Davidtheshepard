extends RefCounted
## Pure, non-punitive needs model. All values measure well-being (100 = satisfied).
## This model never drives velocity, recruitment, damage, ownership or quest logic.

const INITIAL := 85.0
const ATTENTION_THRESHOLD := 50.0
const REST_SPEED_LIMIT := 1.0
const SATIETY_LOSS := 0.20
const HYDRATION_LOSS := 0.30
const ENERGY_LOSS_IDLE := 0.10
const ENERGY_LOSS_MOVING := 0.25
const SATIETY_RECOVERY := 3.0
const HYDRATION_RECOVERY := 4.0
const ENERGY_RECOVERY := 2.5

var _satiety := INITIAL
var _hydration := INITIAL
var _energy := INITIAL

func advance(seconds: float, near_pasture: bool, near_water: bool, near_pen: bool, planar_speed: float) -> void:
	if not is_finite(seconds) or seconds <= 0.0 or not is_finite(planar_speed) or planar_speed < 0.0:
		return
	var moving := planar_speed > REST_SPEED_LIMIT
	_satiety = _bounded_step(_satiety, SATIETY_RECOVERY if near_pasture else -SATIETY_LOSS, seconds)
	_hydration = _bounded_step(_hydration, HYDRATION_RECOVERY if near_water else -HYDRATION_LOSS, seconds)
	var energy_rate := ENERGY_RECOVERY if near_pen and not moving else (-ENERGY_LOSS_MOVING if moving else -ENERGY_LOSS_IDLE)
	_energy = _bounded_step(_energy, energy_rate, seconds)

func snapshot() -> Dictionary:
	return {
		"satiety": _satiety,
		"hydration": _hydration,
		"energy": _energy,
	}

func _bounded_step(value: float, rate: float, seconds: float) -> float:
	return clampf(value + rate * seconds, 0.0, 100.0)
