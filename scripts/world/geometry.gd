extends RefCounted

static func mesh(parent: Node3D, shape: Mesh, pos: Vector3, color: Color, size_scale := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	node.material_override = material
	node.position = pos
	node.scale = size_scale
	parent.add_child(node)
	return node

static func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, solid := false) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	var node := mesh(parent, shape, pos, color)
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		var collider := CollisionShape3D.new()
		var boxshape := BoxShape3D.new()
		boxshape.size = size
		collider.shape = boxshape
		body.add_child(collider)
		parent.add_child(body)
	return node

static func sph(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radial_segments = 8
	shape.rings = 4
	return mesh(parent, shape, pos, color, size)

static func cylinder(parent: Node3D, pos: Vector3, top: float, bottom: float, height: float, color: Color, segments := 8) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = height
	shape.radial_segments = segments
	return mesh(parent, shape, pos, color)
