class_name GameManager
extends Node

signal game_won
signal game_lost
signal paused_changed(paused: bool)
signal level_select_changed(open: bool)

@export var level_loader: LevelLoader

# True once the game is won or lost. The first result stands, so a projectile still in the air
# cannot turn a loss into a win
var game_over: bool = false
# True while the level selector is open. The game is paused then
var selecting_level: bool = false


func _ready() -> void:
	# Keep handling the menu and restart keys while the game is paused
	process_mode = Node.PROCESS_MODE_ALWAYS
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.died.connect(_on_enemy_died)
	if level_loader and level_loader.current_level == null:
		# Nothing to play until a level is chosen
		get_tree().paused = true
		set_selecting_level(true)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("menu") and not selecting_level:
		set_paused(not get_tree().paused)
	elif event.is_action_pressed("restart") and can_restart():
		restart()


func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	paused_changed.emit(paused)


func set_selecting_level(open: bool) -> void:
	selecting_level = open
	level_select_changed.emit(open)


# The restart key is easy to hit by accident, so it does nothing during play
func can_restart() -> bool:
	return not selecting_level and (game_over or get_tree().paused)


func restart() -> void:
	# The pause belongs to the tree, so it would outlive the scene
	get_tree().paused = false
	get_tree().reload_current_scene()


# In a browser, quitting only stops the game and leaves a frozen page
static func can_quit() -> bool:
	return not OS.has_feature("web")


func _on_resumed() -> void:
	set_paused(false)


func _on_restart_requested() -> void:
	restart()


func _on_level_select_requested() -> void:
	set_selecting_level(true)


func _on_level_selected(index: int) -> void:
	ChosenLevel.index = index
	# Let the click that picked the level pass, or the new player fires with it
	await get_tree().physics_frame
	await get_tree().process_frame
	restart()


func _on_level_select_cancelled() -> void:
	if level_loader.current_level:
		set_selecting_level(false)
	elif can_quit():
		get_tree().quit()


func _on_exited() -> void:
	get_tree().quit()


func _on_enemy_died() -> void:
	if not game_over and _are_all_enemies_dead():
		game_over = true
		game_won.emit()


func _are_all_enemies_dead() -> bool:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_dead:
			return false
	return true


func _on_player_died() -> void:
	if game_over:
		return
	game_over = true
	game_lost.emit()
