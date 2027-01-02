extends GutTest

const LevelSelectorScene = preload("res://ui/level_selector.tscn")

var loader: LevelLoader
var selector: LevelSelector


func before_each() -> void:
	loader = autofree(LevelLoader.new())
	for title in ["First", "Second", "Third"]:
		var config := LevelConfig.new()
		config.title = title
		loader.levels.append(config)
	selector = LevelSelectorScene.instantiate()
	selector.level_loader = loader
	add_child_autofree(selector)
	watch_signals(selector)


func after_each() -> void:
	ChosenLevel.index = -1


func _selected() -> Array:
	return Array(selector.level_list.get_selected_items())


func test_starts_hidden() -> void:
	assert_false(selector.visible)


func test_lists_the_levels_with_the_first_selected() -> void:
	selector.set_open(true)
	assert_true(selector.visible)
	assert_eq(selector.level_list.item_count, 3)
	assert_eq(selector.level_list.get_item_text(1), "Second")
	assert_eq(_selected(), [0])


func test_opens_with_the_level_in_play_selected() -> void:
	ChosenLevel.index = 2
	selector.set_open(true)
	assert_eq(_selected(), [2])


func test_opens_without_levels() -> void:
	loader.levels.clear()
	selector.set_open(true)
	selector._move_selection(1)
	assert_eq(_selected(), [])


func test_picking_a_level_reports_it_once() -> void:
	selector.set_open(true)
	selector.level_list.item_activated.emit(1)
	selector.level_list.item_activated.emit(1)
	assert_signal_emitted_with_parameters(selector.level_selected, [1])
	assert_signal_emit_count(selector.level_selected, 1)
	assert_false(selector.visible)


func test_only_the_left_mouse_button_picks() -> void:
	selector.set_open(true)
	selector.level_list.item_clicked.emit(1, Vector2.ZERO, MOUSE_BUTTON_RIGHT)
	assert_signal_not_emitted(selector.level_selected)
	selector.level_list.item_clicked.emit(1, Vector2.ZERO, MOUSE_BUTTON_LEFT)
	assert_signal_emitted_with_parameters(selector.level_selected, [1])


func test_steps_stop_at_the_ends_of_the_list() -> void:
	selector.set_open(true)
	selector._move_selection(-1)
	assert_eq(_selected(), [0])
	assert_false(selector.sounds.move_sound.playing)
	selector._move_selection(1)
	assert_eq(_selected(), [1])
	assert_true(selector.sounds.move_sound.playing)


func test_hint_names_what_closing_does() -> void:
	assert_eq(LevelSelector.hint_text(true, true), "BACK [Escape / B]")
	assert_eq(LevelSelector.hint_text(false, true), "EXIT GAME [Escape / B]")


func test_hint_offers_no_exit_when_the_game_cannot_quit() -> void:
	assert_eq(LevelSelector.hint_text(true, false), "BACK [Escape / B]")
	assert_eq(LevelSelector.hint_text(false, false), "")


func test_joining_reports_the_address() -> void:
	selector.set_open(true)
	selector.address_edit.text = "example.com:7001"
	selector.join_button.pressed.emit()
	assert_signal_emitted_with_parameters(selector.join_requested, ["example.com:7001"])
	selector.address_edit.text_submitted.emit("example.com:7001")
	assert_signal_emit_count(selector.join_requested, 2)


func test_shows_the_connection_status() -> void:
	Lobby.status_changed.emit("Connecting")
	assert_eq(selector.status_label.text, "Connecting")
