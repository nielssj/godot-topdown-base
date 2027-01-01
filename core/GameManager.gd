class_name GameManager
extends Node

signal game_won
signal game_lost
signal paused_changed(paused: bool)

# True once the game is won or lost
var game_over: bool = false


func _ready() -> void:
	# Keep handling the menu and restart keys while the game is paused
	process_mode = Node.PROCESS_MODE_ALWAYS
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.died.connect(_on_enemy_died)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		set_paused(not get_tree().paused)
	elif event.is_action_pressed("restart") and can_restart():
		restart()


func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	paused_changed.emit(paused)


# The restart key is easy to hit by accident, so it does nothing during play
func can_restart() -> bool:
	return game_over or get_tree().paused


func restart() -> void:
	# The pause belongs to the tree, so it would outlive the scene
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_resumed() -> void:
	set_paused(false)


func _on_restart_requested() -> void:
	restart()


func _on_exited() -> void:
	get_tree().quit()


func _on_enemy_died() -> void:
	if _are_all_enemies_dead():
		game_over = true
		game_won.emit()


func _are_all_enemies_dead() -> bool:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_dead:
			return false
	return true


func _on_player_died() -> void:
	game_over = true
	game_lost.emit()
