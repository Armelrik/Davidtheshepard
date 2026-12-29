extends Node3D
## Stylised, original low-poly costume; not an archaeological reconstruction.
## Visual-only: the chapter owns the arcade encounter and its progression.
const Geometry := preload("res://scripts/world/geometry.gd")
const BRONZE := Color("#af854d")
const LIGHT_BRONZE := Color("#d1ad69")
const DARK_BRONZE := Color("#765849")
const CLOTH := Color("#345568")
const LEATHER := Color("#50392e")
const SKIN := Color("#b78560")
const HAIR := Color("#352a29")

var defeated := false
var _model: Node3D
var _label: Label3D

func _ready() -> void:
	_model = Node3D.new()
	_model.name = "Warrior"
	add_child(_model)
	_build_costume()
	_label = Label3D.new()
	_label.text = "Goliath"
	_label.position.y = 4.65
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 34
	_label.outline_size = 8
	_label.modulate = Color("#f5ead0")
	add_child(_label)
	if defeated:
		_apply_defeat()

func _build_costume() -> void:
	# Large boots, leather leggings, segmented bronze greaves.
	for side in [-1, 1]:
		var x := float(side) * 0.36
		Geometry.box(_model, Vector3(x,0.19,0.15),Vector3(0.52,0.38,0.76),LEATHER)
		Geometry.cylinder(_model,Vector3(x,0.73,0),0.23,0.19,0.9,LEATHER)
		Geometry.box(_model,Vector3(x,0.75,0.19),Vector3(0.36,0.72,0.13),BRONZE)
		Geometry.sph(_model,Vector3(x,1.14,0.20),Vector3(0.43,0.37,0.30),LIGHT_BRONZE)
		Geometry.cylinder(_model,Vector3(x,1.43,0),0.27,0.25,0.72,CLOTH)
	# A broad navy tunic, bronze belt and subtly flared chest armour.
	Geometry.cylinder(_model,Vector3(0,1.88,0),0.61,0.78,0.74,CLOTH)
	for side in [-1, 1]:
		for i in range(3):
			var x := float(side) * (0.18 + i * 0.19)
			Geometry.box(_model,Vector3(x,1.83,0.54),Vector3(0.14,0.5,0.11),DARK_BRONZE)
	Geometry.cylinder(_model,Vector3(0,2.25,0),0.58,0.57,0.27,LEATHER)
	Geometry.box(_model,Vector3(0,2.25,0.57),Vector3(0.31,0.2,0.1),LIGHT_BRONZE)
	Geometry.cylinder(_model,Vector3(0,2.76,0),0.79,0.56,0.92,BRONZE)
	# Shoulder pieces and scale-like decorative front plates.
	for row in range(3):
		for col in range(5):
			var x := (col - 2) * 0.22
			var y := 2.45 + row * 0.24
			var z := 0.56 + row * 0.055 - absf(x) * 0.18
			Geometry.box(_model,Vector3(x,y,z),Vector3(0.20,0.18,0.12), LIGHT_BRONZE if row % 2 == 0 else BRONZE)
	for side in [-1, 1]:
		var sign_x := float(side)
		Geometry.sph(_model,Vector3(sign_x * 0.88,3.02,0),Vector3(0.8,0.55,0.72),LIGHT_BRONZE)
		var upper := Geometry.cylinder(_model,Vector3(sign_x * 1.01,2.62,0),0.22,0.18,0.65,SKIN)
		upper.rotation.z = sign_x * 0.15
		Geometry.cylinder(_model,Vector3(sign_x * 1.07,2.14,0.1),0.19,0.17,0.58,BRONZE)
		Geometry.sph(_model,Vector3(sign_x * 1.07,1.78,0.12),Vector3(0.37,0.38,0.39),SKIN)
	# The shield is a decorative silhouette with concentric bronze trim.
	var shield := Geometry.cylinder(_model,Vector3(-1.04,2.32,0.49),0.66,0.66,0.15,DARK_BRONZE,12)
	shield.rotation.x = PI * 0.5
	var shield_face := Geometry.cylinder(_model,Vector3(-1.04,2.32,0.59),0.55,0.55,0.10,CLOTH,12)
	shield_face.rotation.x = PI * 0.5
	Geometry.sph(_model,Vector3(-1.04,2.32,0.68),Vector3(0.39,0.39,0.23),LIGHT_BRONZE)
	# Human face, low-poly helmet and cloth plume. Facing the player (+Z).
	Geometry.cylinder(_model,Vector3(0,3.25,0),0.20,0.22,0.30,SKIN)
	Geometry.sph(_model,Vector3(0,3.62,0),Vector3(0.73,0.85,0.69),SKIN)
	Geometry.sph(_model,Vector3(0,3.43,0.23),Vector3(0.59,0.38,0.40),HAIR)
	for side in [-1,1]:
		var x := float(side) * 0.15
		Geometry.box(_model,Vector3(x,3.72,0.30),Vector3(0.11,0.055,0.045),HAIR)
	Geometry.sph(_model,Vector3(0,3.62,0.35),Vector3(0.15,0.21,0.16),SKIN)
	Geometry.sph(_model,Vector3(0,3.83,-0.01),Vector3(0.83,0.67,0.80),BRONZE)
	Geometry.box(_model,Vector3(0,3.86,0.30),Vector3(0.73,0.13,0.12),LIGHT_BRONZE)
	for side in [-1,1]:
		Geometry.box(_model,Vector3(float(side)*0.35,3.67,0.06),Vector3(0.12,0.39,0.48),BRONZE)
	Geometry.sph(_model,Vector3(0,4.18,-0.07),Vector3(0.21,0.35,0.67),CLOTH)

## Cinematic preview of the authored fall; no physics bodies or damage.
## Only the final pose sets defeated and publishes the final label.
func animate_defeat(progress: float) -> void:
	if defeated or not is_instance_valid(_model):
		return
	var t := clampf(progress, 0.0, 1.0)
	if t >= 1.0:
		defeat()
		return
	var stagger := smoothstep(0.0, 0.25, t)
	var collapse := smoothstep(0.25, 0.88, t)
	_model.rotation.z = lerpf(-0.15 * stagger, -PI * 0.5, collapse)
	_model.rotation.x = -sin(t * PI) * 0.10
	_model.position = Vector3(-1.5 * collapse, 1.32 * collapse, -0.26 * sin(t * PI))
	_label.position.y = lerpf(4.65, 2.65, collapse)

func react_miss(progress: float) -> void:
	if defeated or not is_instance_valid(_model):
		return
	var sway := sin(clampf(progress, 0.0, 1.0) * PI)
	_model.rotation.y = 0.10 * sway
	_model.position.x = -0.10 * sway

func reset_reaction() -> void:
	if defeated or not is_instance_valid(_model):
		return
	_model.transform = Transform3D.IDENTITY
	_label.position = Vector3(0, 4.65, 0)

func defeat() -> void:
	if defeated:
		return
	defeated = true
	if is_instance_valid(_model):
		_apply_defeat()

func _apply_defeat() -> void:
	# A non-graphic, resting silhouette; no wounds, gore or death effects.
	_model.rotation = Vector3(0, 0, -PI * 0.5)
	_model.position = Vector3(-1.5,1.32,0)
	_label.position = Vector3(0.75,2.65,0)
	_label.text = "Goliath · vaincu"
