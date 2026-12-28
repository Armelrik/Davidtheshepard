extends Node3D
## Original, reusable low-poly shepherd-flock art.
## Meshes are baked once per fleece variant; all parts use one shared vertex-colour
## material. Ear and tail geometry is split into articulated child meshes, not
## duplicated. The visible rig has no physics bodies and never changes gameplay.

static var _sets: Dictionary = {}
static var _material: StandardMaterial3D

const FLEECE := [Color("#e8e5dd"), Color("#f4f2eb"), Color("#cfcac0")]
const FACE := [Color("#a58a74"), Color("#bcaa94"), Color("#796b61")]
const LEG := Color("#857568")
const HOOF := Color("#473d32")
const EAR_INNER := Color("#ccaaa6")
const EYE := Color("#292723")
const NOSE := Color("#604a3b")
const STATIONARY_SPEED := 0.15
const PASTURE_RADIUS := 8.0
const WATER_RADIUS := 6.0
const PEN_RADIUS := 6.5
const CALL_ATTENTION_SECONDS := 1.15

var _body: MeshInstance3D
var _head: MeshInstance3D
var _legs: Array[MeshInstance3D] = []
var _ears: Array[MeshInstance3D] = []
var _tail: MeshInstance3D
var _life_phase := 0.0
var _life_rate := 1.0
var _step := 0.0
var _walk := 0.0
var _idle := 0.0
var _rest := 0.0
var _care_configured := false
var _pasture := Vector3.ZERO
var _water := Vector3.ZERO
var _pen := Vector3.ZERO
var _care_pose: StringName = &"idle"
var _call_hold := 0.0
var _call_blend := 0.0

func build(id: int) -> void:
	var variant := posmod(id, FLEECE.size())
	if not _sets.has(variant):
		_sets[variant] = _make_set(variant)
	var models: Dictionary = _sets[variant]
	_body = _part(models["body"], Vector3.ZERO, "Fleece")
	_head = _part(models["head"], Vector3(0, 0.78, -0.43), "Head")
	# Nested below the existing body/head parts: the six original root-part
	# positions and indices remain stable for other code and testing.
	_ears.append(_part(models["ear_left"], Vector3(-0.18, 0.075, -0.03), "EarLeft", _head))
	_ears.append(_part(models["ear_right"], Vector3(0.18, 0.075, -0.03), "EarRight", _head))
	_tail = _part(models["tail"], Vector3(0, 0.73, 0.47), "Tail", _body)
	for z in [-0.31, 0.37]:
		for x in [-0.27, 0.27]:
			_legs.append(_part(models["leg"], Vector3(x, 0.52, z), "Leg"))
	_idle = float(id) * 1.73
	_step = float(id) * 0.93
	_life_phase = fposmod(float(id) * 2.399963, TAU)
	_life_rate = 0.82 + float(posmod(id * 7, 11)) * 0.035

## Landmarks are supplied by the chapter after the rig is built. No quest
## state, needs, colliders or steering data are written by this visual layer.
func configure_care_zones(pasture: Vector3, water: Vector3, pen: Vector3) -> void:
	_pasture = pasture
	_water = water
	_pen = pen
	_care_configured = true

## A new recruitment briefly perks the existing ears, without changing
## movement, orientation, care pose or need state. No Timer nodes or RNG.
func acknowledge_call() -> void:
	_call_hold = CALL_ATTENTION_SECONDS

func care_pose() -> StringName:
	return _care_pose

func _near(position: Vector3, target: Vector3, radius: float) -> bool:
	return Vector2(position.x - target.x, position.z - target.z).length_squared() <= radius * radius

func _select_pose(speed: float, recruited: bool) -> StringName:
	if speed > STATIONARY_SPEED:
		return &"walk"
	if _care_configured and is_inside_tree():
		# The radii match the visible terrain patches, not the broader objective
		# radius. Thus drinking does not animate far from the water itself.
		var position_in_world := global_position
		if _near(position_in_world, _water, WATER_RADIUS):
			return &"drink"
		if _near(position_in_world, _pasture, PASTURE_RADIUS):
			return &"graze"
		if _near(position_in_world, _pen, PEN_RADIUS):
			return &"rest"
		return &"idle"
	# Standalone art previews and previously authored fixtures retain their
	# original ambient grazing behaviour where no zones were configured.
	return &"idle" if recruited else &"graze"

func update_pose(delta: float, speed: float, recruited: bool) -> void:
	if _body == null or not is_finite(delta) or delta <= 0.0 or not is_finite(speed) or speed < 0.0:
		return
	_care_pose = _select_pose(speed, recruited)
	_idle = fmod(_idle + delta * 0.92, TAU)
	_step = fmod(_step + minf(speed * 7.5, 28.0) * delta, TAU)
	var blend := 1.0 - exp(-10.0 * delta)
	var walking := _care_pose == &"walk"
	_call_hold = maxf(0.0, _call_hold - delta)
	_call_blend = lerpf(_call_blend, smoothstep(0.0, 0.4, _call_hold), blend)
	_walk = lerpf(_walk, clampf(speed / 1.8, 0.0, 1.0) if walking else 0.0, blend)
	# A moving body is never shown with its legs tucked. While standing, the
	# transition to and from resting is soft and only affects mesh parts.
	_rest = 0.0 if walking else lerpf(_rest, 1.0 if _care_pose == &"rest" else 0.0, blend)
	var stride := sin(_step) * _walk
	for i in range(_legs.size()):
		# Diagonal pairs alternate. Hooves rest on the ground at idle.
		var leg := _legs[i]
		var swing := stride * (0.50 if i == 0 or i == 3 else -0.50)
		var bend := (1.15 if i >= 2 else -1.15) * _rest
		leg.rotation.x = lerpf(swing, bend, _rest)
		leg.position.y = 0.52 - 0.17 * _rest
		if _rest > 0.001:
			# Bound the folded hoof above the ground during the whole transition.
			# The hoof is an ellipsoid centred at (0, -0.463, -0.019), and
			# its vertical support radius varies with rotation around X.
			var angle := leg.rotation.x
			var cy := -0.463 * cos(angle) + 0.019 * sin(angle)
			var radius := Vector2(0.057 * cos(angle), 0.115 * sin(angle)).length()
			leg.position.y = maxf(leg.position.y, -cy + radius)
	_body.position.y = absf(stride) * 0.024 + sin(_idle) * 0.008 - _rest * 0.22
	var graze := (smoothstep(0.25, 0.85, sin(_idle)) if _care_pose == &"graze" else 0.0) * (1.0 - _walk * 0.7)
	var drink := 0.0
	if _care_pose == &"drink":
		# Face the source rather than lowering the muzzle away from the pool.
		var parent_node := get_parent() as Node3D
		if is_instance_valid(parent_node):
			var toward := parent_node.to_local(_water) - position
			if Vector2(toward.x, toward.z).length_squared() > 0.01:
				rotation.y = lerp_angle(rotation.y, atan2(-toward.x, -toward.z), blend)
		drink = 0.94 + sin(_idle * 8.0) * 0.06
	var head_height := 0.78 + _body.position.y - graze * 0.16 - drink * 0.17
	var head_pitch := -graze * 1.05 - drink * 1.12 - stride * 0.10 + _rest * 0.16
	if _care_pose == &"idle" or _care_pose == &"rest":
		# Lift the muzzle gently; care poses and stride keep priority.
		head_height += _call_blend * 0.035
		head_pitch += _call_blend * 0.14
	_head.position.y = lerpf(_head.position.y, head_height, blend)
	_head.rotation.x = lerpf(_head.rotation.x, head_pitch, blend)
	_head.rotation.z = sin(_idle * 2.0) * 0.035
	_update_life(delta, blend, walking)

func _update_life(delta: float, blend: float, walking: bool) -> void:
	# This is a deterministic ambient loop (no RNG or Timer) with differing
	# phase and frequency per sheep. It never writes a physics/root transform.
	_life_phase = fposmod(_life_phase + fposmod(delta, TAU / _life_rate) * _life_rate, TAU)
	var calm := 1.0 - _walk * 0.55
	var breath := (0.5 + 0.5 * sin(_life_phase * 3.0)) * 0.022 * calm
	# Only the torso expands gently, not the height, feet or head pivot.
	_body.scale = Vector3(1.0 + breath, 1.0, 1.0 + breath * 0.55)
	# Small gaze shifts for standing sheep. Keep drinking/grazing facing their
	# sources and avoid swinging heads while walking.
	var gaze := sin(_life_phase * 2.0) * 0.13 if _care_pose == &"idle" else 0.0
	_head.rotation.y = lerpf(_head.rotation.y, gaze, blend)
	for i in range(_ears.size()):
		var side := -1.0 if i == 0 else 1.0
		var phase := _life_phase + float(i) * 2.1
		# A short, smooth flick followed by a longer neutral interval.
		var twitch := smoothstep(0.78, 0.98, sin(phase * 2.0))
		var ambient := 0.035 * sin(phase * 5.0) + twitch * 0.19
		# A visible but bounded response replaces (rather than stacks on) the
		# ambient ear flick. Keep the walking animation and physics intact.
		_ears[i].rotation.z = side * lerpf(ambient, 0.47, _call_blend) * calm
		_ears[i].rotation.y = side * lerpf(twitch * 0.10, -0.10, _call_blend) * calm
	# The tail follows the body and sways gently, a little quicker on the move.
	var tail_sway := sin(_life_phase * 4.0) * 0.10
	if walking:
		tail_sway += sin(_step) * 0.12 * _walk
	_tail.rotation.y = tail_sway * (1.0 - _rest * 0.6)
	_tail.rotation.x = sin(_life_phase * 2.0) * 0.05 * calm

func _part(mesh: Mesh, position_in_rig: Vector3, part_name: String, parent: Node3D = null) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.position = position_in_rig
	(self if parent == null else parent).add_child(part)
	return part

static func _make_set(variant: int) -> Dictionary:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 1.0
	var wool: Color = FLEECE[variant]
	var skin: Color = FACE[variant]
	var body := _builder()
	# Sweeping main silhouette with individually sculpted, overlapping fleece clumps.
	_oval(body, Vector3(0, 0.70, 0.02), Vector3(0.46, 0.42, 0.59), wool.darkened(0.065), 10, 5)
	for side in [-1.0, 1.0]:
		for row in range(3):
			var z := -0.34 + float(row) * 0.33
			_oval(body, Vector3(side * 0.33, 0.70, z), Vector3(0.20, 0.25, 0.27), wool.lightened(0.015 * row), 8, 4)
		_oval(body, Vector3(side * 0.24, 0.90, -0.21), Vector3(0.24, 0.25, 0.31), wool.lightened(0.04), 8, 4)
		_oval(body, Vector3(side * 0.23, 0.89, 0.27), Vector3(0.26, 0.24, 0.29), wool.lightened(0.025), 8, 4)
		_oval(body, Vector3(side * 0.21, 0.48, 0.27), Vector3(0.23, 0.17, 0.28), wool.darkened(0.02), 8, 4)
	for z in [-0.29, 0.04, 0.35]:
		_oval(body, Vector3(0, 1.00, z), Vector3(0.28, 0.20, 0.28), wool.lightened(0.045), 8, 4)
	var tail := _builder()
	_oval(tail, Vector3(0, 0, 0.16), Vector3(0.16, 0.18, 0.24), wool, 8, 4, Basis(Vector3.RIGHT, -0.4))
	# Long young sheep face, wool crest, swept ears and dark button eyes.
	var head := _builder()
	_oval(head, Vector3(0, -0.01, -0.13), Vector3(0.23, 0.25, 0.26), skin, 10, 5)
	_oval(head, Vector3(0, -0.08, -0.34), Vector3(0.18, 0.17, 0.20), skin.lightened(0.055), 10, 4)
	_oval(head, Vector3(0, 0.17, -0.08), Vector3(0.23, 0.16, 0.22), wool, 8, 4)
	_oval(head, Vector3(-0.09, 0.19, -0.20), Vector3(0.13, 0.12, 0.16), wool.lightened(0.06), 8, 4)
	_oval(head, Vector3(0.10, 0.20, -0.12), Vector3(0.14, 0.13, 0.16), wool.lightened(0.04), 8, 4)
	var ears: Array[SurfaceTool] = []
	for side in [-1.0, 1.0]:
		var ear := _builder()
		var tilt := Basis(Vector3.FORWARD, side * 0.42)
		_oval(ear, Vector3(side * 0.12, 0, 0), Vector3(0.22, 0.075, 0.12), skin.darkened(0.15), 8, 4, tilt)
		_oval(ear, Vector3(side * 0.15, -0.01, -0.085), Vector3(0.14, 0.043, 0.044), EAR_INNER, 8, 4, tilt)
		ears.append(ear)
		_oval(head, Vector3(side * 0.207, 0.035, -0.213), Vector3(0.042, 0.056, 0.043), EYE, 8, 4)
		_oval(head, Vector3(side * 0.228, 0.052, -0.229), Vector3(0.012, 0.014, 0.012), Color("#eee8db"), 6, 3)
		_oval(head, Vector3(side * 0.066, -0.082, -0.504), Vector3(0.035, 0.021, 0.018), NOSE, 6, 3)
	_oval(head, Vector3(0, -0.169, -0.455), Vector3(0.087, 0.014, 0.032), NOSE, 6, 3)
	# Four shared articulated legs: a wool cuff, tapered shank and broad hoof.
	var leg := _builder()
	_oval(leg, Vector3(0, -0.035, 0), Vector3(0.13, 0.15, 0.13), wool, 8, 4)
	_oval(leg, Vector3(0, -0.23, 0), Vector3(0.075, 0.25, 0.081), LEG.lerp(skin, 0.45), 8, 4)
	_oval(leg, Vector3(0, -0.463, -0.019), Vector3(0.095, 0.057, 0.115), HOOF, 8, 4)
	return {"body": _finish(body), "head": _finish(head), "leg": _finish(leg),
		"tail": _finish(tail), "ear_left": _finish(ears[0]), "ear_right": _finish(ears[1])}

static func _builder() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_material)
	return surface

static func _finish(surface: SurfaceTool) -> ArrayMesh:
	# A single material surface per piece: nine draw calls per animal before shadows.
	surface.index()
	return surface.commit()

static func _point(radial: int, ring: int, segments: int, rings: int) -> Vector3:
	var t := PI * float(ring) / float(rings)
	var p := TAU * float(radial % segments) / float(segments)
	return Vector3(sin(t) * cos(p), cos(t), sin(t) * sin(p))

static func _oval(surface: SurfaceTool, center: Vector3, radii: Vector3, tint: Color, segments: int, rings: int, orientation := Basis.IDENTITY) -> void:
	for y in range(rings):
		for x in range(segments):
			var a := _point(x, y, segments, rings)
			var b := _point(x + 1, y, segments, rings)
			var c := _point(x, y + 1, segments, rings)
			var d := _point(x + 1, y + 1, segments, rings)
			if y != 0:
				_triangle(surface, [a, b, d], center, radii, tint, orientation)
			if y != rings - 1:
				_triangle(surface, [a, d, c], center, radii, tint, orientation)

static func _triangle(surface: SurfaceTool, points: Array[Vector3], center: Vector3, radii: Vector3, tint: Color, orientation: Basis) -> void:
	var a := orientation * (points[0] * radii)
	var b := orientation * (points[1] * radii)
	var c := orientation * (points[2] * radii)
	var outward := (b - a).cross(c - a).normalized()
	# Godot's front face is clockwise; retain outward normal, reverse order as needed.
	if outward.dot(a + b + c) > 0.0:
		var temporary := b
		b = c
		c = temporary
	else:
		outward = -outward
	for vertex in [a, b, c]:
		surface.set_color(tint)
		surface.set_normal(outward)
		surface.add_vertex(center + vertex)
