class_name InputNames
extends RefCounted

## Short, generic display names for input buttons, shared by any UI that names a binding.

const DEVICE_KEYBOARD := 0
const DEVICE_JOYPAD := 1
const STICK_SWITCH_THRESHOLD := 0.5

const JOY_BUTTON_NAMES := {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "D-pad Up",
	JOY_BUTTON_DPAD_DOWN: "D-pad Down",
	JOY_BUTTON_DPAD_LEFT: "D-pad Left",
	JOY_BUTTON_DPAD_RIGHT: "D-pad Right",
}


static func joy_button_name(button_index: int) -> String:
	return JOY_BUTTON_NAMES.get(button_index, "Button %d" % button_index)


## Readable name of the keyboard key bound to an input action (falls back to the action name)
static func get_action_key_text(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			# Built-in actions such as ui_cancel bind a key code, not a physical key
			if event.physical_keycode == KEY_NONE:
				return event.as_text_keycode()
			return event.as_text_physical_keycode()
	return String(action)


## Short name of the controller button bound to an input action (falls back to the action name)
static func get_action_button_text(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			return joy_button_name(event.button_index)
	return String(action)


## Key or controller button name for an action, depending on the device in use
static func get_action_prompt_text(action: StringName, joypad: bool) -> String:
	return get_action_button_text(action) if joypad else get_action_key_text(action)


## Device an input event shows the player is using, or -1 if it is not a switch
static func input_device(event: InputEvent) -> int:
	if event is InputEventKey or event is InputEventMouseButton:
		return DEVICE_KEYBOARD if event.pressed else -1
	if event is InputEventJoypadButton:
		return DEVICE_JOYPAD if event.pressed else -1
	if event is InputEventJoypadMotion:
		return DEVICE_JOYPAD if absf(event.axis_value) > STICK_SWITCH_THRESHOLD else -1
	return -1
