extends CanvasLayer
## Optional camera-only introduction to the existing environments.
## No claim of historical geography, no quest flags and no changes to follow-camera state.
signal finished

const ChapterIntro := preload("res://scripts/ui/chapter_intro.gd")
const DURATION := 5.8
const PLAY_ACTIONS := ["move_left", "move_right", "move_forward", "move_back", "call_flock", "restart"]
const SHOTS := {
	1: ["Les pâturages", Vector3(-17, 26, 34), Vector3(3, 23, 30), Vector3(0, 0, -6), Vector3(0, 0, -12)],
	2: ["Le village", Vector3(8, 15, 35), Vector3(12, 12, 33), Vector3(25, 1, 21), Vector3(25, 1, 21)],
	3: ["Les chemins du village", Vector3(12, 15, 10), Vector3(15, 12, 12), Vector3(25, 1, 22), Vector3(25, 1, 22)],
	4: ["La cour de Saül", Vector3(15, 15, 20), Vector3(9, 12, 20), Vector3(0, 1, -3), Vector3(0, 1, -3)],
	5: ["La vallée d’Éla", Vector3(20, 19, 29), Vector3(13, 16, 29), Vector3(0, 1, -8), Vector3(0, 1, -8)],
	6: ["La cour du palais", Vector3(9, 8, 19), Vector3(6, 8, 18), Vector3(0, 0.8, 7), Vector3(0, 0.8, 7)],
	7: ["Le refuge", Vector3(14, 17, 25), Vector3(9, 15, 23), Vector3(0, 1, -7), Vector3(0, 1, -7)],
	8: ["La cour du roi", Vector3(-18, 19, 22), Vector3(0, 22, 27), Vector3(0, 0, -6), Vector3(0, 0, -3)],
	9: ["La cour d’accueil", Vector3(9, 12, 15), Vector3(0, 11, 8), Vector3(0, 0, -5), Vector3(0, 0, -9)],
	10: ["La cour de Nathan", Vector3(13,14,18), Vector3(8,12,16), Vector3(0,0.8,-2), Vector3(0,0.8,-2)],
	11: ["Le jardin", Vector3(12,10,17), Vector3(5,6.8,11), Vector3(0,0.8,-3), Vector3(0,0.8,-5)],
	12: ["La cour de transmission", Vector3(-15,12,20), Vector3(-6,8,12), Vector3(0,1,-2), Vector3(0,1,-3)],
}

var chapter: Node3D
var follow_camera: Camera3D
var chapter_number := 0
var cinematic_camera: Camera3D
var root_control: Control
var skip_button: Button
var _title: Label
var _context_label: Label
var _progress_track: ColorRect
var _progress_fill: ColorRect
var _top_bar: ColorRect
var _bottom_bar: ColorRect
var _elapsed := 0.0
var _active := false
var _owns_pause := false
var _hidden_layers: Array[CanvasLayer] = []
var _skip_touch := -1

func configure(scene: Node3D, camera: Camera3D, number: int) -> bool:
	if is_inside_tree() or not is_instance_valid(scene) or not is_instance_valid(camera) or not SHOTS.has(number):
		return false
	if not scene.is_ancestor_of(camera):
		return false
	chapter = scene
	follow_camera = camera
	chapter_number = number
	return true

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	root_control = Control.new()
	add_child(root_control)
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	_top_bar = ColorRect.new()
	_top_bar.color = Color("#132724dd")
	root_control.add_child(_top_bar)
	_bottom_bar = ColorRect.new()
	_bottom_bar.color = Color("#132724dd")
	root_control.add_child(_bottom_bar)
	_title = Label.new()
	_title.text = "Découverte · " + SHOTS[chapter_number][0] if SHOTS.has(chapter_number) else "Découverte"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", Color("#e1eddf"))
	_top_bar.add_child(_title)
	_context_label = Label.new()
	# Reuse the already-authored, explicitly pedagogical reflection theme
	# from the introduction. No added dialogue or theological claims.
	_context_label.text = ChapterIntro.REFLECTIONS[chapter_number][0] if ChapterIntro.REFLECTIONS.has(chapter_number) else ""
	_context_label.add_theme_color_override("font_color", Color("#dce8ce"))
	_context_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_context_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_context_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar.add_child(_context_label)
	_progress_track = ColorRect.new()
	_progress_track.color = Color("#a6c3b93a")
	_progress_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar.add_child(_progress_track)
	_progress_fill = ColorRect.new()
	_progress_fill.color = Color("#c7dbbd")
	_progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_track.add_child(_progress_fill)
	skip_button = Button.new()
	skip_button.text = "Passer  ·  Échap"
	skip_button.focus_mode = Control.FOCUS_NONE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#35574f")
	style.border_color = Color("#a6c3b9")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	skip_button.add_theme_stylebox_override("normal", style)
	_bottom_bar.add_child(skip_button)
	skip_button.pressed.connect(finish)
	root_control.resized.connect(_layout)
	_layout()
	root_control.hide()

func _layout() -> void:
	var extent := root_control.size
	var compact := extent.x < 800 or extent.y < 450
	var top_height := 32.0 if compact else 42.0
	# Preserve a >=44 px touch target even in compact landscape.
	var bar_height := 52.0 if compact else 56.0
	_top_bar.position = Vector2.ZERO
	_top_bar.size = Vector2(extent.x, top_height)
	_bottom_bar.position = Vector2(0, extent.y - bar_height)
	_bottom_bar.size = Vector2(extent.x, bar_height)
	_title.size = _top_bar.size
	_title.add_theme_font_size_override("font_size", 15 if compact else 20)
	var button_width := minf(160.0, maxf(1.0, extent.x - 16))
	skip_button.size = Vector2(button_width, bar_height - 8)
	skip_button.position = Vector2(extent.x - button_width - 8, 4)
	skip_button.add_theme_font_size_override("font_size", 14 if compact else 17)
	_context_label.position = Vector2(12, 4)
	_context_label.size = Vector2(maxf(0.0, extent.x - button_width - 32), bar_height - 10)
	_context_label.add_theme_font_size_override("font_size", 13 if compact else 16)
	_progress_track.position = Vector2(0, bar_height - 3)
	_progress_track.size = Vector2(extent.x, 3)
	_update_progress()

## Called only by the explicit invitation on the live chapter's opening card.
func start() -> bool:
	if _active or not is_inside_tree() or not is_instance_valid(chapter) or not is_instance_valid(follow_camera) or not SHOTS.has(chapter_number):
		return false
	var tree := get_tree()
	if tree.paused or tree.current_scene != chapter or get_viewport().get_camera_3d() != follow_camera:
		return false
	_clear_play_input()
	_active = true
	_owns_pause = true
	tree.paused = true
	_elapsed = 0.0
	_update_progress()
	_hide_layers(chapter)
	cinematic_camera = Camera3D.new()
	cinematic_camera.name = "EstablishingCamera"
	cinematic_camera.fov = 58.0
	cinematic_camera.near = 0.08
	add_child(cinematic_camera)
	_apply_shot(0.0)
	cinematic_camera.make_current()
	root_control.show()
	set_process(true)
	return true

func _hide_layers(node: Node) -> void:
	for child in node.get_children():
		if child == self:
			continue
		if child is CanvasLayer and child.visible:
			_hidden_layers.append(child)
			child.hide()
		_hide_layers(child)

func _apply_shot(progress: float) -> void:
	var shot: Array = SHOTS[chapter_number]
	var amount := smoothstep(0.0, 1.0, progress)
	var from: Vector3 = shot[1]
	var to: Vector3 = shot[2]
	var look_from: Vector3 = shot[3]
	var look_to: Vector3 = shot[4]
	cinematic_camera.global_position = chapter.to_global(from.lerp(to, amount))
	cinematic_camera.look_at(chapter.to_global(look_from.lerp(look_to, amount)))
	# A very mild optical approach complements the existing camera travel.
	cinematic_camera.fov = lerpf(58.0, 54.0, amount)

func _update_progress() -> void:
	if is_instance_valid(_progress_fill):
		_progress_fill.size = Vector2(_progress_track.size.x * clampf(_elapsed / DURATION, 0.0, 1.0), _progress_track.size.y)

func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += maxf(0.0, delta)
	_update_progress()
	_apply_shot(clampf(_elapsed / DURATION, 0.0, 1.0))
	if _elapsed >= DURATION:
		finish()

func is_active() -> bool:
	return _active

func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
			finish()
	elif event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.canceled and skip_button.get_global_rect().has_point(event.position) and _skip_touch == -1:
			_skip_touch = event.index
		elif event.index == _skip_touch and (not event.pressed or event.canceled):
			_skip_touch = -1
			if not event.canceled and skip_button.get_global_rect().has_point(event.position):
				finish()
	elif event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()

func _clear_play_input() -> void:
	get_tree().call_group("chapter_mobile_controls", "cancel_all")
	for action in PLAY_ACTIONS:
		if InputMap.has_action(action):
			Input.action_release(action)

func finish() -> void:
	if not _active:
		return
	_restore()
	finished.emit()

func _restore() -> void:
	_active = false
	_skip_touch = -1
	set_process(false)
	if is_instance_valid(follow_camera) and follow_camera.is_inside_tree():
		follow_camera.make_current()
	if is_instance_valid(cinematic_camera):
		cinematic_camera.queue_free()
	cinematic_camera = null
	for hidden in _hidden_layers:
		if is_instance_valid(hidden) and not hidden.is_queued_for_deletion():
			hidden.show()
	_hidden_layers.clear()
	if is_instance_valid(root_control):
		root_control.hide()
	if _owns_pause and get_tree() != null:
		_clear_play_input()
		get_tree().paused = false
	_owns_pause = false

func _exit_tree() -> void:
	if _active:
		_restore()
