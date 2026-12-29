extends RefCounted
## Stable, cosmetic casting for the later story chapters. The silhouettes use
## approved Quaternius CC0 rigs already present in the project. Palette and
## little garment clasp are illustrative choices, not historical assertions.

const MODELS := "res://assets/models/quaternius/"
const CLASP_NAME := "StoryClasp"

# Dialogue IDs take priority over translated speaker names. Only explicit
# story IDs/prefixes get authored styles; generic villages retain their look.
static func role_for(id: StringName, speaker: String) -> StringName:
	var key := String(id).to_lower()
	var name := speaker.strip_edges().to_lower()
	if key in ["saul_call", "mercy_saul"] or key.begins_with("saul_"):
		return &"saul"
	if key == "jonathan_friendship_worker":
		return &"court_worker"
	if key.begins_with("jonathan_friendship_"):
		return &"jonathan"
	if key in ["nathan_visit", "nathan_confront", "nathan_acknowledge"]:
		return &"nathan"
	if key in ["king_recognition", "king_responsibility"]:
		return &"elder"
	if key == "king_grain_need":
		return &"grain_resident"
	if key == "king_water_need":
		return &"water_resident"
	if key.begins_with("solomon_"):
		return &"solomon"
	if key == "palace_steward":
		return &"steward"
	if key == "mercy_guide":
		return &"guide"
	if key == "mercy_companion":
		return &"companion"
	if key.begins_with("jesse_"):
		return &"jesse"
	if key.begins_with("samuel_"):
		return &"samuel"
	if key.begins_with("brother_"):
		return &"brother"
	# Fallback for editor-authored NPCs which do not have a story ID.
	match name:
		"saül", "saul": return &"saul"
		"jonathan": return &"jonathan"
		"nathan": return &"nathan"
		"salomon", "solomon": return &"solomon"
		"isaï": return &"jesse"
		"samuel": return &"samuel"
		"un frère": return &"brother"
		"un ancien": return &"elder"
	if "villageoise" in name or name in ["la potière", "la voisine"]:
		return &"villageoise"
	return &"villager"

static func model_path(role: StringName) -> String:
	match role:
		&"jesse", &"saul", &"elder": return MODELS + "Isaie.glb"
		&"samuel", &"nathan": return MODELS + "Samuel.glb"
		&"brother", &"jonathan", &"solomon": return MODELS + "Brother.glb"
		&"villageoise", &"grain_resident": return MODELS + "Villageoise.glb"
	return MODELS + "Villager.glb"

# Cloth multipliers (not skin/eye/hair). Later NPCs have deliberately
# distinct, natural textile combinations. Restrained multipliers avoid
# the vivid green/teal highlights seen in the Sprint 24 royal courts;
# original UV detail, normal and AO maps stay intact.
static func fabric_tint(role: StringName) -> Color:
	match role:
		&"saul": return Color(0.73, 0.88, 1.28)
		&"jonathan": return Color(1.16, 0.84, 0.78)
		&"nathan": return Color(0.77, 0.92, 0.85)
		&"solomon": return Color(0.83, 1.08, 1.17)
		&"elder": return Color(1.08, 1.14, 1.23)
		&"grain_resident": return Color(1.16, 1.00, 0.78)
		&"water_resident": return Color(0.84, 1.10, 1.18)
		&"court_worker": return Color(1.10, 0.84, 0.80)
		&"steward": return Color(0.93, 1.10, 1.20)
		&"guide": return Color(1.00, 0.98, 1.21)
		&"companion": return Color(0.88, 1.08, 0.81)
	return Color.WHITE

static func fallback_fabric(role: StringName, original: Color) -> Color:
	match role:
		&"saul": return Color("#777d9a")
		&"jonathan": return Color("#a97567")
		&"nathan": return Color("#809684")
		&"solomon": return Color("#6a9399")
		&"elder": return Color("#bca78b")
		&"grain_resident": return Color("#b9a16e")
		&"water_resident": return Color("#799894")
		&"court_worker": return Color("#b78b71")
		&"steward": return Color("#8499a5")
		&"guide": return Color("#a2919b")
		&"companion": return Color("#899671")
	return original

# Applied only to an active, approved imported rig. The driver has already
# duplicated the matte material; duplicate again per actor and fabric group.
# Don't mutate base GLB materials, skin, hair, eyes, trousers or footwear.
static func apply(model_root: Node3D, role: StringName) -> void:
	if not is_instance_valid(model_root):
		return
	var tint := fabric_tint(role)
	if tint == Color.WHITE:
		return
	var cache: Dictionary = {}
	for child in model_root.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var part := String(mesh.name).to_lower()
		if mesh.mesh == null or not (part.ends_with("_body") or part.ends_with("_arms")):
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var original := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			var active := mesh.get_active_material(surface) as StandardMaterial3D
			if original == null or active == null or not original.resource_name.to_lower().begins_with("mi_peasant"):
				continue
			var key := original.get_instance_id()
			if not cache.has(key):
				var tailored := active.duplicate(false) as StandardMaterial3D
				tailored.albedo_color = original.albedo_color * tint
				cache[key] = tailored
			mesh.set_surface_override_material(surface, cache[key])
	if role in [&"saul", &"solomon"]:
		_add_clasp(model_root, role)

# Decorative garment clasp bound to the existing chest bone; the rest-space
# transform is derived from the known rig, including its bone basis. No
# collider, scripts or animation tracks, and no global-transform overrides.
static func _add_clasp(model_root: Node3D, role: StringName) -> void:
	var skeletons := model_root.find_children("*", "Skeleton3D", true, false)
	if skeletons.size() != 1:
		return
	var skeleton := skeletons[0] as Skeleton3D
	var bone := skeleton.find_bone("spine_03")
	if bone < 0 or skeleton.has_node(CLASP_NAME):
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = CLASP_NAME
	attachment.bone_name = skeleton.get_bone_name(bone)
	skeleton.add_child(attachment)
	var clasp := MeshInstance3D.new()
	clasp.name = "BronzeClasp"
	var shape := SphereMesh.new()
	shape.radius = 0.037
	shape.height = 0.074
	shape.radial_segments = 8
	shape.rings = 4
	clasp.mesh = shape
	var finish := StandardMaterial3D.new()
	finish.albedo_color = Color("#937a53") if role == &"saul" else Color("#a48a61")
	finish.roughness = 0.92
	finish.metallic = 0.0
	clasp.material_override = finish
	attachment.add_child(clasp)
	var rest := skeleton.get_bone_global_rest(bone)
	var chest := Transform3D(Basis.from_scale(Vector3(1.0, 0.85, 0.25)), Vector3(-0.10, 1.40, 0.168))
	clasp.transform = rest.affine_inverse() * chest
