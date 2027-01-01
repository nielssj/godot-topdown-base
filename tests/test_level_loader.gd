extends GutTest

const PlayerScene = preload("res://entities/characters/Player.tscn")

var player: Player


func before_each() -> void:
	ChosenLevel.index = -1
	player = PlayerScene.instantiate()
	add_child_autofree(player)


func after_each() -> void:
	ChosenLevel.index = -1


func _make_config(title: String, work_in_progress: bool = false) -> LevelConfig:
	var level := Node3D.new()
	level.name = title
	var spawn := Marker3D.new()
	spawn.name = LevelLoader.PLAYER_SPAWN
	spawn.position = Vector3(1, 2, 3)
	level.add_child(spawn)
	spawn.owner = level
	var config := LevelConfig.new()
	config.title = title
	config.scene = PackedScene.new()
	config.scene.pack(level)
	config.work_in_progress = work_in_progress
	level.free()
	return config


func _add_loader(start_level_index: int) -> LevelLoader:
	var loader := LevelLoader.new()
	loader.levels = [_make_config("First"), _make_config("Second")]
	loader.start_level_index = start_level_index
	loader.player = player
	add_child_autofree(loader)
	return loader


func test_adds_only_the_start_level() -> void:
	var loader := _add_loader(1)
	assert_eq(loader.get_child_count(), 1)
	assert_eq(loader.current_level.name, &"Second")


func test_chosen_level_goes_before_the_start_level() -> void:
	ChosenLevel.index = 0
	var loader := _add_loader(1)
	assert_eq(loader.current_level.name, &"First")


func test_start_level_stays_chosen_after_a_reload() -> void:
	_add_loader(1)
	assert_eq(ChosenLevel.index, 1)


func test_loads_nothing_without_a_valid_level() -> void:
	assert_null(_add_loader(-1).current_level)
	ChosenLevel.index = 2
	assert_null(_add_loader(-1).current_level)


func test_player_starts_and_respawns_at_the_marker() -> void:
	_add_loader(0)
	assert_eq(player.global_position, Vector3(1, 2, 3))
	assert_eq(player.spawn_position, Vector3(1, 2, 3))


func test_work_in_progress_levels_are_only_playable_in_debug_builds() -> void:
	var finished := _make_config("Finished")
	var unfinished := _make_config("Unfinished", true)
	var levels: Array[LevelConfig] = [unfinished, finished]
	assert_eq(LevelLoader.playable_levels(levels, true), levels)
	assert_eq(LevelLoader.playable_levels(levels, false), [finished] as Array[LevelConfig])
