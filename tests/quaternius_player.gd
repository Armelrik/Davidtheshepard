extends SceneTree
const Player := preload("res://scenes/player/player.tscn")
const Pickup := preload("res://scripts/world/story_pickup.gd")
const Controls := preload("res://scripts/core/controls.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	Controls.install()
	var player := Player.instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var visual: Node3D = player.visual
	var driver: Node3D = visual.model_driver
	if not driver.is_active():
		push_error(driver.validation_message)
		quit(1)
		return
	visual.update_pose(0.1, 0, player.speed)
	assert(driver.current_clip() == &"Idle")
	assert(not visual.body.visible)
	visual.update_pose(0.1, 2.5, player.speed)
	assert(driver.current_clip() == &"Walk")
	visual.update_pose(0.1, player.speed, player.speed)
	assert(driver.current_clip() == &"Jog_Fwd")
	visual.play_call()
	assert(driver.current_clip() == &"Interact")
	for i in range(120):
		visual.update_pose(1.0/60,0,player.speed)
	assert(driver.current_clip() == &"Idle")
	var pickup := Pickup.new()
	pickup.actor = player
	pickup.enabled = true
	root.add_child(pickup)
	pickup.global_position = player.global_position + Vector3(0,0,1.0)
	assert(player.interaction.request(player) == 2) # Result.TARGET
	assert(pickup.taken and driver.current_clip() == &"PickUp_Table")
	for i in range(120):
		visual.update_pose(1.0/60,0,player.speed)
	assert(driver.current_clip() == &"Idle")
	pickup.free()
	assert(driver.find_children("*","Skeleton3D",true,false).size()==1)
	assert(driver.find_children("*","Skeleton3D",true,false)[0].get_bone_count()==65)
	print("QUATERNIUS PLAYER: idle, walk, jog, interaction, pickup, fallback hidden, 65 bones OK")
	player.free()
	quit()
