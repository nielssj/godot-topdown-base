class_name PauseOverlay
extends CanvasLayer

## The pause menu. It only reports what the player picks; GameManager acts on it.

signal resumed
signal restart_requested
signal level_select_requested
signal exited

# In a browser, only characters in the font itself are drawn. The default font has no →
const FOCUS_ARROW = "» "

@onready var resume_button: Button = $UIContainer/VBoxContainer/ResumeButton
@onready var restart_button: Button = $UIContainer/VBoxContainer/RestartButton
@onready var levels_button: Button = $UIContainer/VBoxContainer/LevelsButton
@onready var exit_button: Button = $UIContainer/VBoxContainer/ExitButton
@onready var sounds: MenuSounds = $MenuSounds

# True when the last input came from a controller
var use_joypad: bool = false

# Button texts without the focus arrow
var _button_texts: Dictionary[Button, String] = {}
# True while the menu sets its first focus, which is not a move by the player
var _opening: bool = false


func _ready() -> void:
	# The menu has to work while the game is paused
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	use_joypad = not Input.get_connected_joypads().is_empty()
	_setup_button(resume_button, "RESUME", resumed)
	_setup_button(restart_button, restart_text(use_joypad), restart_requested)
	_setup_button(levels_button, "LEAVE SERVER" if Lobby.is_online() else "LEVELS", level_select_requested)
	# The level belongs to everyone on the server
	restart_button.visible = not Lobby.is_online()
	_setup_button(exit_button, "EXIT GAME", exited)
	exit_button.visible = GameManager.can_quit()


func _input(event: InputEvent) -> void:
	# Track the device even while hidden, so the prompt is right when the menu appears
	var device := InputNames.input_device(event)
	if device != -1:
		set_use_joypad(device == InputNames.DEVICE_JOYPAD)

	# B resumes. Controller only: Escape is the "menu" action, which GameManager handles
	if visible and event is InputEventJoypadButton and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resumed.emit()


## Switch the device named on the restart button
func set_use_joypad(value: bool) -> void:
	if value == use_joypad:
		return
	use_joypad = value
	_set_button_text(restart_button, restart_text(use_joypad))


## Restart button text, naming the key or button that restarts
static func restart_text(joypad: bool) -> String:
	return "RESTART [%s]" % InputNames.get_action_prompt_text("restart", joypad)


func _setup_button(button: Button, text: String, picked: Signal) -> void:
	_set_button_text(button, text)
	button.focus_entered.connect(_on_focus_entered.bind(button))
	button.focus_exited.connect(_update_button.bind(button))
	# The mouse moves the same focus, so only one button is ever marked
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(_on_pressed.bind(picked))


func _on_focus_entered(button: Button) -> void:
	_update_button(button)
	if not _opening:
		sounds.play_move()


func _on_pressed(picked: Signal) -> void:
	sounds.play_select()
	picked.emit()


func _set_button_text(button: Button, text: String) -> void:
	_button_texts[button] = text
	_update_button(button)


func _update_button(button: Button) -> void:
	button.text = (FOCUS_ARROW if button.has_focus() else "") + _button_texts[button]


## Show or hide the menu. It opens with "resume" focused
func set_open(open: bool) -> void:
	visible = open
	if open:
		_opening = true
		resume_button.grab_focus()
		_opening = false


# The level selector takes the place of the menu
func _on_level_select_changed(open: bool) -> void:
	set_open(not open)
