extends RefCounted
## Composition only; no gameplay, persistence or access authority.
const Intro := preload("res://scripts/ui/chapter_intro.gd")
const Cinematic := preload("res://scripts/ui/chapter_cinematic.gd")
const EnvironmentAudio := preload("res://scripts/audio/environment_audio.gd")

static func install(chapter: Node, actor: CharacterBody3D, chapter_number: int) -> bool:
	if not is_instance_valid(chapter) or not chapter.is_inside_tree() or chapter.get_tree().current_scene != chapter:
		return false
	if not is_instance_valid(actor) or actor.get_parent() != chapter or chapter_number < 1 or chapter_number > 12 or chapter.has_node("EnvironmentAudio"):
		return false
	var ambience := EnvironmentAudio.new()
	ambience.name = "EnvironmentAudio"
	ambience.configure(actor, 0.35 if chapter_number == 4 else 1.0, chapter_number == 1)
	chapter.add_child(ambience)
	var intro := Intro.new()
	intro.name = "ChapterIntro"
	if intro.configure(chapter_number):
		var camera := chapter.get_viewport().get_camera_3d()
		if chapter is Node3D and is_instance_valid(camera) and chapter.is_ancestor_of(camera):
			var cinematic := Cinematic.new()
			cinematic.name = "ChapterCinematic"
			if cinematic.configure(chapter, camera, chapter_number):
				intro.enable_preview(cinematic.start)
				chapter.add_child(intro)
				chapter.add_child(cinematic)
				return true
			cinematic.free()
		chapter.add_child(intro)
	else:
		intro.free()
	return true
