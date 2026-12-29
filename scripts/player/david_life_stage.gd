extends RefCounted
## Purely cosmetic, actor-local variations of the approved David character.
## Reuses the same skeleton, animation clips and collision across every chapter.
## No imported mesh or texture is edited. Runtime details follow the animated rig.

const DAVID_MODEL := "res://assets/models/quaternius/David_Prototype.glb"
const YOUNG := 0
const KING := 1
const ELDER := 2

var _stage := -1
var _mount_id := 0
var _surfaces: Array = []
var _details: Array[Node3D] = []
var _texture_cache := {}

func sync(driver: Node3D, visual: Node3D, stage: int) -> void:
	var mount := driver.get_node_or_null("ImportedModel") as Node3D
	var mount_id := mount.get_instance_id() if is_instance_valid(mount) else 0
	if _stage == stage and _mount_id == mount_id:
		return
	_restore()
	_stage = stage
	_mount_id = mount_id
	if stage == YOUNG:
		return
	# Generic replacement models retain their authored appearance.
	if is_instance_valid(mount) and driver.model_scene != null and driver.model_scene.resource_path == DAVID_MODEL:
		_style_imported(mount, stage)
	# Prepare the procedural fallback independently; its existing visibility
	# is managed by DavidVisual, including after an imported-model rebuild.
	_style_fallback(visual, stage)

func _restore() -> void:
	for entry in _surfaces:
		if is_instance_valid(entry[0]):
			entry[0].set_surface_override_material(entry[1], entry[2])
	_surfaces.clear()
	for detail in _details:
		if is_instance_valid(detail):
			detail.free()
	_details.clear()

func _override(mesh: MeshInstance3D, surface: int, material: StandardMaterial3D) -> void:
	_surfaces.append([mesh, surface, mesh.get_surface_override_material(surface)])
	mesh.set_surface_override_material(surface, material)

func _style_imported(mount: Node3D, stage: int) -> void:
	var materials := {}
	for node in mount.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface) as StandardMaterial3D
			if source == null:
				continue
			var role := source.resource_name.to_lower()
			var cloth := role.begins_with("mi_peasant")
			var hair := role.begins_with("mi_hair") and stage == ELDER
			if not cloth and not hair:
				continue
			var key := source.get_instance_id()
			if not materials.has(key):
				var variant := source.duplicate(false) as StandardMaterial3D
				variant.albedo_texture = _recolored_texture(source.albedo_texture, stage, hair)
				# Preserve a distinct color even if an external platform cannot
				# read the source texture. Other maps remain exactly as authored.
				if variant.albedo_texture == null:
					variant.albedo_color = Color("#b5b3aa") if hair else _cloth_color(stage)
				materials[key] = variant
			_override(mesh, surface, materials[key])
	var skeletons := mount.find_children("*", "Skeleton3D", true, false)
	if skeletons.size() != 1:
		return
	var skeleton := skeletons[0] as Skeleton3D
	# Measurements taken from the CC0 model's rest silhouette (metres).
	# The older king retains the same unobtrusive leather belt and circlet.
	_add_bone_band(skeleton, "Head", "LifeStageCirclet", Vector3(0, 1.595, -0.015),
		0.086, 0.102, Vector3(1.0, 2.0, 0.99), Color("#b29b6b"))
	_add_bone_band(skeleton, "spine_01", "LifeStageBelt", Vector3(0, 0.957, 0),
		0.138, 0.154, Vector3(1, 3.5, 0.92), Color("#624a35"))

func _cloth_color(stage: int) -> Color:
	return Color("#8399a6") if stage == KING else Color("#a0a698")

func _recolored_texture(texture: Texture2D, stage: int, hair: bool) -> Texture2D:
	if texture == null:
		return null
	var cache_key := "%s/%d/%s" % [texture.get_instance_id(), stage, hair]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key]
	var source := texture.get_image()
	if source == null or source.is_empty():
		return null
	var image := source.duplicate() as Image
	if image.is_compressed() and image.decompress() != OK:
		return null
	image.convert(Image.FORMAT_RGBA8)
	# Small runtime textures retain albedo variation while keeping mobile/Web
	# memory bounded. Normal and AO maps continue to supply original detail.
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			var luminance := pixel.get_luminance()
			var tint: Color
			if hair:
				var brightness := clampf(0.52 + luminance * 1.2, 0.52, 0.9)
				tint = Color(brightness, brightness * 0.98, brightness * 0.94, pixel.a)
			else:
				# Light woven cloth changes hue; dark seams/leather stay close
				# to the source texture. Keep the original value variation.
				var weight := smoothstep(0.12, 0.44, luminance) * 0.92
				var palette := _cloth_color(stage) * clampf(0.52 + luminance * 1.0, 0.55, 1.18)
				palette.a = pixel.a
				tint = pixel.lerp(palette, weight)
			image.set_pixel(x, y, tint)
	image.generate_mipmaps()
	var result := ImageTexture.create_from_image(image)
	_texture_cache[cache_key] = result
	return result

func _style_fallback(visual: Node3D, stage: int) -> void:
	for branch in [visual.get_node("BodyRig"), visual.get_node("LeftHip"), visual.get_node("RightHip")]:
		for node in branch.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			for surface in mesh.mesh.get_surface_count():
				var source := mesh.get_active_material(surface) as StandardMaterial3D
				if source == null:
					continue
				var role := source.resource_name.to_lower()
				var tint: Color
				match role:
					"linen", "teal":
						tint = _cloth_color(stage)
					"linenshade", "teallight":
						tint = _cloth_color(stage).darkened(0.17)
					"embroidered", "bronze":
						tint = Color("#b29b6b")
					"hair", "hairlight":
						if stage != ELDER:
							continue
						tint = Color("#99968e") if role == "hair" else Color("#cac5b7")
					_:
						continue
				var material := source.duplicate(false) as StandardMaterial3D
				material.albedo_color = tint
				_override(mesh, surface, material)
	var circlet := _make_band("LifeStageCirclet", 0.235, 0.259, Vector3(1, 1.4, 1.02), Color("#b29b6b"))
	circlet.position = Vector3(0, 0.38, -0.012)
	visual.get_node("BodyRig/HeadPivot").add_child(circlet)
	_details.append(circlet)
	var belt := _make_band("LifeStageBelt", 0.193, 0.213, Vector3(1, 2.4, 0.97), Color("#624a35"))
	belt.position = Vector3(0, 0.88, 0)
	visual.get_node("BodyRig").add_child(belt)
	_details.append(belt)

func _add_bone_band(skeleton: Skeleton3D, bone: String, band_name: String, center: Vector3,
		inner_radius: float, outer_radius: float, proportions: Vector3, color: Color) -> void:
	var index := skeleton.find_bone(bone)
	if index < 0:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = band_name + "Attachment"
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	var band := _make_band(band_name, inner_radius, outer_radius, proportions, color)
	attachment.add_child(band)
	# Rest-space measurements are converted to bone-local space before animation.
	band.transform = skeleton.get_bone_global_rest(index).affine_inverse() * Transform3D(Basis.from_scale(proportions), center)
	_details.append(attachment)

func _make_band(band_name: String, inner_radius: float, outer_radius: float, proportions: Vector3, color: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = outer_radius
	mesh.rings = 20
	mesh.ring_segments = 6
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	material.metallic_specular = 0.18
	var instance := MeshInstance3D.new()
	instance.name = band_name
	instance.mesh = mesh
	instance.material_override = material
	instance.scale = proportions
	return instance
