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


func test_levels_button_emits_level_select_requested() -> void:
	overlay.levels_button.pressed.emit()
	assert_signal_emitted(overlay.level_select_requested)


func test_exit_button_emits_exited() -> void:
	overlay.exit_button.pressed.emit()
	assert_signal_emitted(overlay.exited)


func test_restart_text_names_the_key_or_button() -> void:
	assert_eq(PauseOverlay.restart_text(false), "RESTART [Y]")
	assert_eq(PauseOverlay.restart_text(true), "RESTART [Y]")


func test_only_the_focused_button_has_the_arrow() -> void:
	overlay.set_open(true)
	assert_eq(overlay.resume_button.text, "» RESUME")
	overlay.exit_button.mouse_entered.emit()
	assert_eq(overlay.resume_button.text, "RESUME")
	assert_eq(overlay.exit_button.text, "» EXIT GAME")


func test_moving_the_focus_plays_a_sound_but_opening_does_not() -> void:
	overlay.set_open(true)
	assert_false(overlay.sounds.move_sound.playing)
	overlay.restart_button.grab_focus()
	assert_true(overlay.sounds.move_sound.playing)


func test_up_from_resume_skips_a_hidden_exit_button() -> void:
	overlay.set_open(true)
	overlay.exit_button.visible = false
	assert_eq(overlay.resume_button.find_valid_focus_neighbor(SIDE_TOP), overlay.levels_button)
	assert_eq(overlay.levels_button.find_valid_focus_neighbor(SIDE_BOTTOM), overlay.resume_button)
