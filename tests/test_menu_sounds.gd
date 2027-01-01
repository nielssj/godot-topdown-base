extends GutTest

const MenuSoundsScene = preload("res://ui/menu_sounds.tscn")


func test_select_sound_outlives_the_menu() -> void:
	var sounds: MenuSounds = MenuSoundsScene.instantiate()
	add_child_autofree(sounds)
	var before := get_tree().root.get_child_count()
	sounds.play_select()
	assert_eq(get_tree().root.get_child_count(), before + 1)
	var sound: AudioStreamPlayer = get_tree().root.get_child(-1)
	assert_true(sound.playing)
	assert_eq(sound.stream, sounds.select_sound.stream)
	sound.finished.emit()
	assert_true(sound.is_queued_for_deletion())
