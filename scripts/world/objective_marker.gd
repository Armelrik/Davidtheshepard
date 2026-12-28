extends Node3D
## A small, camera-facing chevron hovering above the active objective.
## Root remains at the destination so existing quest logic is unchanged.
const HEIGHT := 3.05
const BOB_AMPLITUDE := 0.09
const BOB_PERIOD := 2.8
const OUTLINE_COLOR := Color("#315e59")
const FACE_COLOR := Color("#f3f5e8")
const SHAPE := [
	Vector2(-0.31, 0.10), Vector2(-0.20, 0.21), Vector2(0.0, -0.015),
	Vector2(0.20, 0.21), Vector2(0.31, 0.10), Vector2(0.0, -0.24)
]

var glyph: MeshInstance3D
var _phase := 0.0

func _ready() -> void:
	glyph = MeshInstance3D.new()
	glyph.name = "Chevron"
	var arrow_mesh := ArrayMesh.new()
	_add_face(arrow_mesh, 1.0, 0.0, OUTLINE_COLOR)
	_add_face(arrow_mesh, 0.64, 0.008, FACE_COLOR)
	glyph.mesh = arrow_mesh
	glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glyph.position.y = HEIGHT
	add_child(glyph)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(glyph):
		return
	_phase = fposmod(_phase + delta * TAU / BOB_PERIOD, TAU)
	glyph.position.y = HEIGHT + BOB_AMPLITUDE * sin(_phase)

func _add_face(mesh: ArrayMesh, scale_factor: float, depth: float, tint: Color) -> void:
	var polygon := PackedVector2Array()
	var vertices := PackedVector3Array()
	for point: Vector2 in SHAPE:
		var scaled := point * scale_factor
		polygon.append(scaled)
		vertices.append(Vector3(scaled.x, scaled.y, depth))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(polygon)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
