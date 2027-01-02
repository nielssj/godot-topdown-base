class_name GameManager
extends Node

signal game_won
signal game_lost
## On a server the game goes on after a loss
signal player_revived
signal paused_changed(paused: bool)
signal level_select_changed(open: bool)

@export var level_loader: LevelLoader
# A server starts the level again this long after it is won
@export var next_round_seconds: float = 5.0

# True once the game is won or lost. The first result stands, so a projectile still in the air
# cannot turn a loss into a win
var game_over: bool = false
# True while the level selector is open. The game is paused then
var selecting_level: bool = false
# True while the pause menu is open. On a server the game goes on behind it
var menu_open: bool = false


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
		set_paused(not menu_open)
	elif event.is_action_pressed("restart") and can_restart():
		restart()


func set_paused(paused: bool) -> void:
	menu_open = paused
	get_tree().paused = paused and not Lobby.is_online()
	paused_changed.emit(paused)


func set_selecting_level(open: bool) -> void:
	selecting_level = open
	level_select_changed.emit(open)


# The restart key is easy to hit by accident, so it does nothing during play. On a server the level
# belongs to everyone
func can_restart() -> bool:
	return not Lobby.is_online() and not selecting_level and (game_over or menu_open)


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
	if Lobby.is_online():
		Lobby.leave_game()
		Lobby.return_to_menu()
	else:
		set_selecting_level(true)


func _on_join_requested(address: String) -> void:
	# The server answers with its level, which Lobby loads
	Lobby.join_game(address)


func _on_level_selected(index: int) -> void:
	# It may still be connecting
	Lobby.leave_game()
	ChosenLevel.index = index
	# Let the click that picked the level pass, or the new player fires with it
	await get_tree().physics_frame
	await get_tree().process_frame
	restart()


func _on_level_select_cancelled() -> void:
	Lobby.leave_game()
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
		if Lobby.is_hosting():
			get_tree().create_timer(next_round_seconds).timeout.connect(Lobby.restart_game)


func _are_all_enemies_dead() -> bool:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_dead:
			return false
	return true


func _on_player_died() -> void:
	if game_over:
		return
	game_over = not Lobby.is_online()
	game_lost.emit()


func _on_player_revived() -> void:
	player_revived.emit()
