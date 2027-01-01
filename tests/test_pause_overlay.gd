extends GutTest

const PauseOverlayScene = preload("res://ui/pause_overlay.tscn")

var overlay: PauseOverlay


func before_each() -> void:
	overlay = PauseOverlayScene.instantiate()
	add_child_autofree(overlay)
	watch_signals(overlay)


func test_starts_hidden() -> void:
	assert_false(overlay.visible)


func test_shows_only_while_paused() -> void:
	overlay.set_open(true)
	assert_true(overlay.visible)
	assert_true(overlay.resume_button.has_focus())
	overlay.set_open(false)
	assert_false(overlay.visible)


func test_resume_button_emits_resumed() -> void:
	overlay.resume_button.pressed.emit()
	assert_signal_emitted(overlay.resumed)


func test_restart_button_emits_restart_requested() -> void:
	overlay.restart_button.pressed.emit()
	assert_signal_emitted(overlay.restart_requested)


func test_exit_button_emits_exited() -> void:
	overlay.exit_button.pressed.emit()
	assert_signal_emitted(overlay.exited)


func test_restart_text_names_the_key_or_button() -> void:
	assert_eq(PauseOverlay.restart_text(false), "RESTART [Y]")
	assert_eq(PauseOverlay.restart_text(true), "RESTART [Y]")


func test_only_the_focused_button_has_the_arrow() -> void:
	overlay.set_open(true)
	assert_eq(overlay.resume_button.text, "→ RESUME")
	overlay.exit_button.mouse_entered.emit()
	assert_eq(overlay.resume_button.text, "RESUME")
	assert_eq(overlay.exit_button.text, "→ EXIT GAME")


func test_moving_the_focus_plays_a_sound_but_opening_does_not() -> void:
	overlay.set_open(true)
	assert_false(overlay.move_sound.playing)
	overlay.restart_button.grab_focus()
	assert_true(overlay.move_sound.playing)


func test_select_sound_outlives_the_menu() -> void:
	var before := get_tree().root.get_child_count()
	overlay.restart_button.pressed.emit()
	assert_eq(get_tree().root.get_child_count(), before + 1)
	var sound: AudioStreamPlayer = get_tree().root.get_child(-1)
	assert_true(sound.playing)
	assert_eq(sound.stream, overlay.select_sound.stream)
	sound.finished.emit()
	assert_true(sound.is_queued_for_deletion())
