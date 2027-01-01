class_name MenuSounds
extends Node

## The sounds of a menu. Add one to each menu

@onready var move_sound: AudioStreamPlayer = $MoveSound
@onready var select_sound: AudioStreamPlayer = $SelectSound


func play_move() -> void:
	move_sound.play()


# What is picked can free the menu, e.g. a restart, so a copy outside the scene plays the sound to the end
func play_select() -> void:
	var sound: AudioStreamPlayer = select_sound.duplicate()
	sound.process_mode = Node.PROCESS_MODE_ALWAYS
	sound.finished.connect(sound.queue_free)
	get_tree().root.add_child(sound)
	sound.play()
