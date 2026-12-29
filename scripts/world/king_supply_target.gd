extends Node3D
## A visual stock or community station. Only the chapter changes inventory.
const G := preload("res://scripts/world/geometry.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
const GRAIN := 0
const WATER := 1
signal requested(target: Node3D)
var actor: Node3D
var kind := GRAIN
var is_stock := true
var enabled := false
var units: Array[Node3D] = []
var status: Label3D
var water_surface: MeshInstance3D
var amount := 0

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	if is_stock:
		G.box(self,Vector3(0,0.12,0),Vector3(2.4,0.24,1.5),Color("#8c7c69"))
		for i in range(2):
			_add_unit(Vector3(-0.55+i*1.1,0.24,0))
	elif kind == GRAIN:
		G.box(self,Vector3(0,0.72,0),Vector3(2.6,0.22,1.44),Color("#84715b"),true)
		for x in [-1.05,1.05]:
			G.box(self,Vector3(x,0.30,0),Vector3(0.25,0.6,1.22),Color("#84715b"))
		G.box(self,Vector3(0,0.85,0),Vector3(2.3,0.06,1.2),Color("#829887"))
		for i in range(2):
			_add_unit(Vector3(-0.55+i*1.1,0.88,0))
	else:
		# Open blue basin with a visible rise in water level as jugs arrive.
		G.box(self,Vector3(0,0.20,0),Vector3(2.6,0.4,1.7),Color("#a6aba6"),true)
		for x in [-1.21,1.21]:
			G.box(self,Vector3(x,0.56,0),Vector3(0.18,0.34,1.7),Color("#c6cbc8"))
		for z in [-0.76,0.76]:
			G.box(self,Vector3(0,0.56,z),Vector3(2.4,0.34,0.18),Color("#c6cbc8"))
		water_surface = G.box(self,Vector3(0,0.42,0),Vector3(2.15,0.02,1.3),Color("#77afbb"))
		for i in range(2):
			_add_unit(Vector3(-0.60+i*1.2,0,-1.2))
	status = Label3D.new()
	status.position.y = 2.0
	status.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	status.font_size = 34
	status.pixel_size = 0.0058
	status.outline_size = 8
	status.modulate = Color("#f1f5ee")
	add_child(status)
	set_amount(amount)

func _add_unit(pos: Vector3) -> void:
	var unit := make_unit(self,kind)
	unit.position = pos
	units.append(unit)

static func make_unit(parent: Node3D, resource: int) -> Node3D:
	var unit := Node3D.new()
	parent.add_child(unit)
	if resource == GRAIN:
		G.cylinder(unit,Vector3(0,0.14,0),0.43,0.31,0.28,Color("#8b6650"),10)
		G.sph(unit,Vector3(0,0.30,0),Vector3(0.66,0.28,0.63),Color("#c9ae76"))
		for x in [-0.20,0.0,0.20]:
			G.sph(unit,Vector3(x,0.39,0.04),Vector3(0.16,0.12,0.24),Color("#e2ca95"))
	else:
		G.sph(unit,Vector3(0,0.30,0),Vector3(0.67,0.54,0.67),Color("#789da5"))
		G.cylinder(unit,Vector3(0,0.58,0),0.16,0.20,0.23,Color("#93b4b7"))
		G.cylinder(unit,Vector3(0,0.7,0),0.20,0.20,0.05,Color("#547d86"))
		G.box(unit,Vector3(0.32,0.45,0),Vector3(0.16,0.31,0.10),Color("#547d86"))
	return unit

func set_amount(value: int) -> void:
	amount = clampi(value,0,2)
	for i in range(units.size()):
		units[i].visible = i < amount
	if is_instance_valid(water_surface):
		water_surface.visible = amount > 0
		water_surface.position.y = 0.41+0.12*amount
	if is_instance_valid(status):
		var title := "Grain" if kind == GRAIN else "Eau"
		if is_stock:
			status.text = "%s · réserve %d" % [title,amount]
		else:
			status.text = "%s · %d/2" % [("Table" if kind == GRAIN else "Bassin"),amount]

func can_interact(candidate: Node3D) -> bool:
	return enabled and is_inside_tree() and not get_tree().paused and is_instance_valid(candidate) and candidate == actor and candidate.is_inside_tree() and global_position.distance_to(candidate.global_position) <= Interaction.TARGET_RADIUS

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate):
		return false
	requested.emit(self)
	return true

func interaction_gesture() -> StringName:
	return &"pickup" if is_stock else &"deposit"
