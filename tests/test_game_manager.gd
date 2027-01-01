extends GutTest

const NpcScene = preload("res://entities/characters/NPC.tscn")

var gm: GameManager


func before_each() -> void:
	gm = GameManager.new()
	add_child_autofree(gm)


func after_each() -> void:
	get_tree().paused = false


func _add_npc(dead: bool = false) -> NPC:
	var npc: NPC = NpcScene.instantiate()
	add_child_autofree(npc)
	npc.is_dead = dead
	return npc


func test_no_enemies_counts_as_all_dead() -> void:
	assert_true(gm._are_all_enemies_dead())


func test_alive_enemy_means_not_all_dead() -> void:
	_add_npc(false)
	assert_false(gm._are_all_enemies_dead())


func test_dead_enemy_counts_as_all_dead() -> void:
	_add_npc(true)
	assert_true(gm._are_all_enemies_dead())


func test_mix_of_alive_and_dead_is_not_all_dead() -> void:
	_add_npc(true)
	_add_npc(false)
	assert_false(gm._are_all_enemies_dead())


func test_last_enemy_death_emits_game_won() -> void:
	var npc := _add_npc()
	npc.died.connect(gm._on_enemy_died)
	watch_signals(gm)
	npc.is_dead = true
	npc.died.emit()
	assert_signal_emitted(gm.game_won)


func test_partial_enemy_death_does_not_emit_game_won() -> void:
	var dead_npc := _add_npc()
	_add_npc()
	dead_npc.died.connect(gm._on_enemy_died)
	watch_signals(gm)
	dead_npc.is_dead = true
	dead_npc.died.emit()
	assert_signal_not_emitted(gm.game_won)


func test_player_death_emits_game_lost() -> void:
	watch_signals(gm)
	gm._on_player_died()
	assert_signal_emitted(gm.game_lost)


func test_set_paused_pauses_the_tree_and_reports_it() -> void:
	watch_signals(gm)
	gm.set_paused(true)
	assert_true(get_tree().paused)
	assert_signal_emitted_with_parameters(gm.paused_changed, [true])
	gm.set_paused(false)
	assert_false(get_tree().paused)
	assert_signal_emitted_with_parameters(gm.paused_changed, [false])


func test_keeps_running_while_paused() -> void:
	gm.set_paused(true)
	assert_true(gm.can_process())


func test_cannot_restart_by_key_during_play() -> void:
	assert_false(gm.can_restart())


func test_can_restart_by_key_while_paused() -> void:
	gm.set_paused(true)
	assert_true(gm.can_restart())


func test_cannot_restart_by_key_in_the_level_selector() -> void:
	gm.set_paused(true)
	gm.set_selecting_level(true)
	assert_false(gm.can_restart())


func test_opens_the_level_selector_paused_when_no_level_is_loaded() -> void:
	var manager := GameManager.new()
	manager.level_loader = autofree(LevelLoader.new())
	watch_signals(manager)
	add_child_autofree(manager)
	assert_true(get_tree().paused)
	assert_signal_emitted_with_parameters(manager.level_select_changed, [true])


func test_cancelling_returns_to_the_pause_menu() -> void:
	gm.level_loader = autofree(LevelLoader.new())
	gm.level_loader.current_level = autofree(Node3D.new())
	gm.set_paused(true)
	gm.set_selecting_level(true)
	watch_signals(gm)
	gm._on_level_select_cancelled()
	assert_signal_emitted_with_parameters(gm.level_select_changed, [false])
	assert_true(get_tree().paused)


func test_can_restart_by_key_after_a_loss() -> void:
	gm._on_player_died()
	assert_true(gm.can_restart())


func test_can_restart_by_key_after_a_win() -> void:
	var npc := _add_npc()
	npc.died.connect(gm._on_enemy_died)
	npc.is_dead = true
	npc.died.emit()
	assert_true(gm.can_restart())


func test_a_loss_cannot_turn_into_a_win() -> void:
	gm._on_player_died()
	watch_signals(gm)
	gm._on_enemy_died()
	assert_signal_not_emitted(gm.game_won)


func test_a_win_cannot_turn_into_a_loss() -> void:
	gm._on_enemy_died()
	watch_signals(gm)
	gm._on_player_died()
	assert_signal_not_emitted(gm.game_lost)
