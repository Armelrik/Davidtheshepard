extends SceneTree

const Marker := preload("res://scripts/world/objective_marker.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("Objective marker: " + label)

func _run() -> void:
	var marker := Marker.new()
	root.add_child(marker)
	marker.set_process(false)
	var glyph := marker.glyph
	_check(glyph != null and glyph.mesh != null, "creates glyph")
	_check(marker.get_child_count() == 1, "no column or unnecessary nodes")
	_check(marker.find_children("*", "CollisionObject3D", true, false).is_empty(), "non-colliding")
	_check(marker.find_children("*", "Light3D", true, false).is_empty(), "no dynamic light")
	var aabb := glyph.mesh.get_aabb()
	_check(aabb.size.x <= 0.65 and aabb.size.y <= 0.5 and aabb.size.z <= 0.02, "compact chevron dimensions")
	_check(glyph.position.y <= 3.15 and glyph.position.y >= 2.85, "compact NPC clearance")
	_check(glyph.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadows")
	_check(glyph.mesh.get_surface_count() == 2, "two-tone contrast")
	for index in range(glyph.mesh.get_surface_count()):
		var material := glyph.mesh.surface_get_material(index) as StandardMaterial3D
		_check(material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "consistent palette at night/day")
		_check(material.billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED, "camera-facing from all angles")
	var destination := Vector3(12.0, 0.0, -4.0)
	marker.position = destination
	_check(marker.global_position.is_equal_approx(destination), "root keeps destination")
	var initial_y := glyph.position.y
	marker._process(Marker.BOB_PERIOD * 0.25)
	_check(is_equal_approx(glyph.position.y, initial_y + Marker.BOB_AMPLITUDE), "subtle bob")
	_check(marker.position.is_equal_approx(destination), "bob does not move destination")
	marker.hide()
	_check(not glyph.is_visible_in_tree(), "inherits objective visibility")
	var hidden_y := glyph.position.y
	marker._process(Marker.BOB_PERIOD * 0.25)
	_check(is_equal_approx(glyph.position.y, hidden_y), "hidden marker keeps animation dormant")
	marker.show()
	_check(glyph.is_visible_in_tree(), "can be shown again")
	print("Objective marker: %d checks, %d failures." % [checks, failures])
	marker.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
