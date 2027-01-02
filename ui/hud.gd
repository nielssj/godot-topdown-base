class_name HUD
extends CanvasLayer

@onready var win_message: Control = $CenterContainer/WinMessage
@onready var lose_message: Control = $CenterContainer/LoseMessage

@export var game_manager: GameManager


func _ready() -> void:
	self.visible = false
	win_message.visible = false
	lose_message.visible = false
	if Lobby.is_online():
		$CenterContainer/WinMessage/VBoxContainer/RestartLabel.text = "The next round starts soon"
		$CenterContainer/LoseMessage/VBoxContainer/RestartLabel.text = "You will be back soon"
	if game_manager:
		game_manager.game_won.connect(_on_game_won)
		game_manager.game_lost.connect(_on_game_lost)
		game_manager.player_revived.connect(_on_player_revived)
		game_manager.paused_changed.connect(_on_paused_changed)


func _on_game_won() -> void:
	self.visible = true
	win_message.visible = true
	# On a server a player can be dead when the others win
	lose_message.visible = false


func _on_game_lost() -> void:
	self.visible = true
	lose_message.visible = true


func _on_player_revived() -> void:
	lose_message.visible = false
	self.visible = win_message.visible


# The pause menu takes the place of the message
func _on_paused_changed(paused: bool) -> void:
	self.visible = not paused and (win_message.visible or lose_message.visible)
