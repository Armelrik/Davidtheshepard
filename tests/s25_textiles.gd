extends SceneTree
## Natural textile palette and fine accessories reuse the approved cast.
const Style := preload("res://scripts/narrative/npc_cast_style.gd")
const Villager := preload("res://scenes/npc/villager.tscn")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("PASS: " if ok else "FAIL: ") + label)

func run() -> void:
	var roles: Array[StringName] = [&"saul", &"jonathan", &"nathan", &"solomon", &"elder", &"grain_resident", &"water_resident", &"court_worker", &"steward", &"guide", &"companion"]
	var colors: Array[Color] = []
	for role in roles:
		var tint := Style.fabric_tint(role)
		check(minf(tint.r, minf(tint.g, tint.b)) >= 0.65 and maxf(tint.r, maxf(tint.g, tint.b)) <= 1.30, "%s has restrained textile multipliers" % role)
		check(not colors.has(tint), "%s has unique palette" % role)
		colors.append(tint)
	for id in [&"saul_call", &"solomon_meet"]:
		var actor := Villager.instantiate()
		var data := Dialogue.new()
		data.dialogue_id = id
		data.speaker_name = "Royal"
		actor.dialogue_resource = data
		root.add_child(actor)
		var clasp := actor.find_child("BronzeClasp", true, false) as MeshInstance3D
		check(clasp != null and clasp.get_parent() is BoneAttachment3D, "%s retains animated clasp" % id)
		if clasp != null:
			var shape := clasp.mesh as SphereMesh
			var mat := clasp.material_override as StandardMaterial3D
			check(shape != null and shape.radius <= 0.04 and shape.radial_segments <= 8, "%s compact low-poly clasp" % id)
			check(mat != null and mat.roughness >= 0.9 and mat.metallic == 0.0, "%s non-glossy finish" % id)
		actor.free()
	await process_frame
	print("SPRINT25 TEXTILES: %d checks, %d failures" % [checks, failures])
	quit(failures)
