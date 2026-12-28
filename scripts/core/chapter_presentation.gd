extends RefCounted
## Composition only; no gameplay, persistence or access authority.
const Intro := preload("res://scripts/ui/chapter_intro.gd")
const EnvironmentAudio := preload("res://scripts/audio/environment_audio.gd")

static func install(chapter: Node, actor: CharacterBody3D, chapter_number: int) -> bool:
	if not is_instance_valid(chapter) or not chapter.is_inside_tree() or chapter.get_tree().current_scene != chapter:
		return false
	if not is_instance_valid(actor) or actor.get_parent() != chapter or chapter_number < 1 or chapter_number > 5 or chapter.has_node("EnvironmentAudio"):
		return false
	var ambience := EnvironmentAudio.new()
	ambience.name = "EnvironmentAudio"
	ambience.configure(actor, 0.35 if chapter_number == 4 else 1.0, chapter_number == 1)
	chapter.add_child(ambience)
	var intro := Intro.new()
	intro.name = "ChapterIntro"
	if intro.configure(chapter_number):
		chapter.add_child(intro)
	else:
		intro.free()
	return true
