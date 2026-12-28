extends Node3D
## Original non-solid garden interaction targets. The service owns their state.
const Geometry := preload("res://scripts/world/geometry.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
const MobileControls := preload("res://scripts/ui/mobile_controls.gd")

enum Role { WELL, GARDEN }
var role: Role = Role.WELL
var service: Node
var actor: Node3D
var jug: Node3D
var soil: MeshInstance3D
var _prompt: Label3D
var _hint: Label3D
var watered := false

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	if role == Role.GARDEN:
		_build_planter()
	jug = Node3D.new()
	jug.name = "WaterJug"
	jug.position = Vector3(-1.25, 0.02, -0.5) if role == Role.WELL else Vector3(-1.15, 0.02, 0.10)
	add_child(jug)
	_build_jug()
	_hint = _label(1.50 if role == Role.GARDEN else 1.86, 27)
	_prompt = _label(1.12 if role == Role.GARDEN else 1.46, 22)
	var action := "Puiser" if role == Role.WELL else "Arroser"
	_prompt.text = action if MobileControls.enabled() else "E : " + action.to_lower()
	set_watered(false)

func can_interact(candidate: Node3D) -> bool:
	return is_instance_valid(service) and service.can_interact_target(role, candidate)

func interact(candidate: Node3D) -> bool:
	return is_instance_valid(service) and service.begin_dialogue(role, candidate)

func set_watered(value: bool) -> void:
	watered = value
	if is_instance_valid(jug):
		jug.visible = not value if role == Role.WELL else value
	if is_instance_valid(soil):
		soil.material_override.albedo_color = Color("#685748") if value else Color("#a4937d")

func _process(_delta: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(service):
		_hint.hide()
		_prompt.hide()
		return
	_hint.text = service.target_hint(role)
	# At close range show only the router's selected target, reducing overlapping labels.
	var nearby := can_interact(actor)
	_prompt.visible = nearby and is_instance_valid(actor.get("interaction")) and actor.interaction.nearest_target(actor) == self
	var distance := actor.global_position.distance_to(global_position)
	_hint.visible = not _hint.text.is_empty() and distance < 8.0 and (distance > Interaction.TARGET_RADIUS or _prompt.visible)

func _label(height: float, font_size: int) -> Label3D:
	var label := Label3D.new()
	label.position.y = height
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = font_size
	label.outline_size = 6
	label.modulate = Color("#f1f5f2")
	label.pixel_size = 0.0045
	label.visible = false
	add_child(label)
	return label

func _build_jug() -> void:
	var clay := Color("#a17b68")
	Geometry.cylinder(jug, Vector3(0, 0.22, 0), 0.20, 0.14, 0.44, clay, 9)
	Geometry.sph(jug, Vector3(0, 0.35, 0), Vector3(0.47, 0.5, 0.47), clay)
	Geometry.cylinder(jug, Vector3(0, 0.58, 0), 0.11, 0.16, 0.23, clay, 9)
	Geometry.cylinder(jug, Vector3(0, 0.70, 0), 0.15, 0.15, 0.045, clay.lightened(0.14), 9)
	Geometry.cylinder(jug, Vector3(0, 0.726, 0), 0.105, 0.105, 0.015, Color("#456b75"), 9)
	for i in range(5):
		var a := PI * float(i) / 5.0
		var b := PI * float(i + 1) / 5.0
		var left := Vector3(0.19 + sin(a) * 0.14, 0.40 + cos(a) * 0.16, 0)
		var right := Vector3(0.19 + sin(b) * 0.14, 0.40 + cos(b) * 0.16, 0)
		var bar := Geometry.box(jug, (left + right) * 0.5, Vector3(0.045, left.distance_to(right) + 0.018, 0.06), clay)
		bar.rotation.z = atan2(-(right - left).x, (right - left).y)

func _build_planter() -> void:
	var limestone := Color("#a59a8b")
	soil = Geometry.box(self, Vector3(0, 0.12, 0), Vector3(1.75, 0.24, 1.06), Color("#a4937d"))
	for x in [-1, 1]:
		Geometry.box(self, Vector3(x * 0.9, 0.11, 0), Vector3(0.14, 0.21, 1.2), limestone)
	for z in [-1, 1]:
		for i in range(5):
			Geometry.box(self, Vector3(-0.74 + i * 0.37, 0.11, z * 0.57), Vector3(0.35, 0.21, 0.14), limestone.lightened(float(i % 3) * 0.035))
	for x in [-0.56, 0.0, 0.56]:
		for z in [-0.25, 0.25]:
			Geometry.cylinder(self, Vector3(x, 0.33, z), 0.022, 0.027, 0.22, Color("#66794f"), 6)
			for side in [-1, 1]:
				var leaf := Geometry.sph(self, Vector3(x + side * 0.085, 0.40, z), Vector3(0.22, 0.085, 0.13), Color("#75815a"))
				leaf.rotation.z = side * 0.35
