extends Node3D
## Optional, session-local discovery. Geometry is decorative; existing world
## colliders, navigation, chapter progression and checkpoints remain untouched.
const Interaction := preload("res://scripts/player/interaction.gd")
const MobileControls := preload("res://scripts/ui/mobile_controls.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const DialogueData := preload("res://resources/dialogues/dialogue_data.gd")
const LOCATION := Vector3(-23.0, 0.0, 29.0)
const HINT_DISTANCE := 9.0
const WAYPOINTS := [Vector3(17, 0, -6), Vector3(13, 0, -5.2), Vector3(8, 0, -3.2), Vector3(4, 0, -1.0), Vector3.ZERO]
const REFLECTION_ID: StringName = &"scenic_olive_reflection"

signal discovered
var actor: Node3D
var presenter: Presenter
var visited := false
var _pending := false
var _reflection: DialogueData
var _hint: Label3D
var _prompt: Label3D

func _ready() -> void:
	name = "ScenicDiscovery"
	position = LOCATION
	add_to_group(Interaction.TARGET_GROUP)
	_build_trail()
	_build_landmark()
	_hint = _label("Sentier des oliviers", 1.65, 29)
	_prompt = _label("Découvrir" if MobileControls.enabled() else "E : découvrir", 1.25, 23)
	_reflection = DialogueData.new()
	_reflection.dialogue_id = REFLECTION_ID
	_reflection.speaker_name = "Le sentier des oliviers"
	_reflection.line_ids = PackedStringArray(["discover", "reflect"])
	_reflection.lines = PackedStringArray([
		"Cette halte imaginée invite à observer la nature et à penser à chaque brebis du troupeau.",
		"Bien après David, Jésus enseignera qu'il est le bon berger. Il connaît ses brebis et prend soin d'elles. Pensons aussi aux personnes qui nous sont confiées."
	])
	_reflection.biblical_reference = "Jean 10:11–15 — lien thématique, paraphrase."
	if is_instance_valid(presenter):
		presenter.dialogue_closed.connect(_on_dialogue_closed)

func interaction_caption() -> String:
	return "Découvrir"

func can_interact(candidate: Node3D) -> bool:
	if visited or _pending or not is_instance_valid(actor) or candidate != actor or not actor.is_inside_tree() or not is_instance_valid(presenter):
		return false
	if actor.get_parent() == null or not actor.get_parent().is_ancestor_of(self):
		return false
	return actor.global_position.distance_squared_to(global_position) <= Interaction.TARGET_RADIUS * Interaction.TARGET_RADIUS and presenter.can_open(_reflection)

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate):
		return false
	_pending = true
	if presenter.open_dialogue(_reflection):
		return true
	_pending = false
	return false

func _on_dialogue_closed(id: StringName, completed: bool) -> void:
	if not _pending or id != REFLECTION_ID:
		return
	_pending = false
	if completed and not visited:
		visited = true
		_hint.text = "Sentier découvert"
		_prompt.hide()
		discovered.emit()

func _process(_delta: float) -> void:
	if not is_instance_valid(actor):
		_hint.hide()
		_prompt.hide()
		return
	var distance := actor.global_position.distance_to(global_position)
	var router: Node = actor.get("interaction")
	_prompt.visible = can_interact(actor) and is_instance_valid(router) and router.nearest_target(actor) == self
	_hint.visible = distance < HINT_DISTANCE and (distance > Interaction.TARGET_RADIUS or _prompt.visible or visited)

func _label(text: String, height: float, font_size: int) -> Label3D:
	var label := Label3D.new()
	label.position = Vector3(0, height, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.text = text
	label.font_size = font_size
	label.outline_size = 6
	label.modulate = Color("#eef2dc")
	label.pixel_size = 0.005
	label.visible = false
	add_child(label)
	return label

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, outward: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.dot(outward) < 0.0:
		var temp := b
		b = c
		c = temp
		normal = -normal
	for vertex in [a, b, c]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(vertex)

func _mesh(node_name: String, st: SurfaceTool, shadow := true) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	mesh.mesh = st.commit()
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	return mesh

func _build_trail() -> void:
	# Authored narrow curve skirts the shelter's north side and the olive trunks.
	# Surface only, 3 cm above the existing flat ground; no CollisionShape3D.
	var curve := Curve3D.new()
	curve.bake_interval = 0.6
	for i in range(WAYPOINTS.size()):
		var before: Vector3 = WAYPOINTS[maxi(i - 1, 0)]
		var after: Vector3 = WAYPOINTS[mini(i + 1, WAYPOINTS.size() - 1)]
		var tangent := (after - before).normalized() * 1.0
		curve.add_point(WAYPOINTS[i], -tangent, tangent)
	var points := curve.get_baked_points()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lefts := PackedVector3Array()
	var rights := PackedVector3Array()
	for i in range(points.size()):
		var direction := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var lateral := Vector3(-direction.z, 0, direction.x)
		var width := 0.6 + 0.09 * sin(float(i) * 1.3)
		lefts.append(points[i] + lateral * width + Vector3.UP * 0.031)
		rights.append(points[i] - lateral * width + Vector3.UP * 0.031)
	for i in range(points.size() - 1):
		var tone := Color("#b2a894").lerp(Color("#9b9481"), 0.35 + sin(float(i) * 1.8) * 0.06)
		_triangle(st, lefts[i], rights[i], lefts[i + 1], tone, Vector3.UP)
		_triangle(st, rights[i], rights[i + 1], lefts[i + 1], tone.lightened(0.018), Vector3.UP)
	_mesh("OliveTrail", st, false)

func _stone(st: SurfaceTool, at: Vector3, radius: Vector2, height: float, tint: Color, phase: float) -> void:
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for i in range(6):
		var angle := TAU * float(i) / 6.0 + phase
		var variation := 1.0 + 0.13 * sin(float(i) * 2.5 + phase)
		var edge := Vector3(cos(angle) * radius.x * variation, 0, sin(angle) * radius.y * variation)
		low.append(at + edge)
		high.append(at + edge * 0.78 + Vector3.UP * height)
	for i in range(6):
		var j := (i + 1) % 6
		var outward := (low[i] + low[j]) * 0.5 - at
		_triangle(st, low[i], high[i], high[j], tint, outward)
		_triangle(st, low[i], high[j], low[j], tint.darkened(0.08), outward)
		_triangle(st, at + Vector3.UP * (height * 1.04), high[i], high[j], tint.lightened(0.09), Vector3.UP)

func _build_landmark() -> void:
	# Arc of small stones west of the discovery point and a modest stone pile.
	# The east approach and central walking area stay entirely open.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(9):
		var angle := PI * 0.52 + float(i) * PI * 0.96 / 8.0
		var at := Vector3(cos(angle) * 2.3, 0.019, sin(angle) * 2.1)
		var radius := Vector2(0.24 + 0.08 * sin(float(i) * 2.1), 0.25)
		_stone(st, at, radius, 0.10 + 0.05 * float(i % 3), Color("#aca99a"), float(i) * 0.61)
	var widths := [Vector2(0.61, 0.43), Vector2(0.51, 0.37), Vector2(0.34, 0.27), Vector2(0.21, 0.17)]
	var heights := [0.23, 0.19, 0.15, 0.13]
	var y := 0.018
	for i in range(widths.size()):
		_stone(st, Vector3(-2.2 + 0.04 * sin(i), y, 0.0), widths[i], heights[i], Color("#b8b2a0").darkened(i * 0.025), float(i) * 0.41)
		y += heights[i] * 0.95
	_mesh("LimestoneLandmark", st)
