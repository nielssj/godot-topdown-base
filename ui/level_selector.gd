class_name LevelSelector
extends CanvasLayer

## Lists the playable levels, and has a field to join a server. It only reports what the player picks;
## GameManager loads the level or joins.

signal level_selected(index: int)
signal join_requested(address: String)
signal cancelled

@export var level_loader: LevelLoader

@onready var level_list: ItemList = $UIContainer/LevelList
@onready var address_edit: LineEdit = $UIContainer/JoinRow/AddressEdit
@onready var join_button: Button = $UIContainer/JoinRow/JoinButton
@onready var status_label: Label = $UIContainer/StatusLabel
@onready var hint_label: Label = $UIContainer/HintLabel
@onready var sounds: MenuSounds = $MenuSounds

var _stepper: StickStepper


func _ready() -> void:
	# The game is paused while the selector is open
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	level_list.item_selected.connect(_on_item_selected)
	level_list.item_clicked.connect(_on_item_clicked)
	# Enter, Space or A
	level_list.item_activated.connect(_pick)
	join_button.pressed.connect(_join)
	address_edit.text_submitted.connect(_join.unbind(1))
	$UIContainer/JoinRow.visible = Lobby.can_join()
	status_label.text = Lobby.status
	Lobby.status_changed.connect(status_label.set_text)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cancelled.emit()
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_Y:
		# The list would step on every event of the stick
		get_viewport().set_input_as_handled()
		_move_selection(_stepper.feed(event.axis_value))


func _process(delta: float) -> void:
	if visible:
		_move_selection(_stepper.tick(delta))


## Show or hide the selector. It opens with the level in play selected, or else the first
func set_open(open: bool) -> void:
	visible = open
	if not open:
		return
	_stepper = StickStepper.new()
	hint_label.text = hint_text(level_loader.current_level != null, GameManager.can_quit())
	level_list.clear()
	for config in level_loader.get_playable_levels():
		level_list.add_item(config.title)
	level_list.grab_focus()
	if level_list.item_count > 0:
		_select(maxi(ChosenLevel.index, 0))


## Names the keys that close the selector. Without a level in play there is nothing to go back to,
## so they exit the game. Empty if that is not possible either
static func hint_text(can_go_back: bool, can_quit: bool) -> String:
	if not can_go_back and not can_quit:
		return ""
	return "%s [%s / %s]" % ["BACK" if can_go_back else "EXIT GAME",
			InputNames.get_action_key_text("ui_cancel"), InputNames.get_action_button_text("ui_cancel")]


func _move_selection(step: int) -> void:
	if step == 0 or level_list.item_count == 0:
		return
	var current := level_list.get_selected_items()[0]
	var target := clampi(current + step, 0, level_list.item_count - 1)
	if target != current:
		_select(target)
		sounds.play_move()


func _select(index: int) -> void:
	level_list.select(mini(index, level_list.item_count - 1))
	level_list.ensure_current_is_visible()


# The player moved the selection, with keys, d-pad or mouse
func _on_item_selected(_index: int) -> void:
	sounds.play_move()


func _on_item_clicked(index: int, _at_position: Vector2, mouse_button_index: int) -> void:
	if mouse_button_index == MOUSE_BUTTON_LEFT:
		_pick(index)


func _join() -> void:
	sounds.play_select()
	join_requested.emit(address_edit.text)


func _pick(index: int) -> void:
	# A double click picks twice
	if not visible:
		return
	visible = false
	sounds.play_select()
	level_selected.emit(index)
