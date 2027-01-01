extends GutTest


func test_joy_button_name_uses_the_generic_name() -> void:
	assert_eq(InputNames.joy_button_name(JOY_BUTTON_START), "Start")
	assert_eq(InputNames.joy_button_name(JOY_BUTTON_DPAD_LEFT), "D-pad Left")


func test_joy_button_name_falls_back_to_the_index() -> void:
	assert_eq(InputNames.joy_button_name(99), "Button 99")


func test_action_key_text_names_the_keyboard_key() -> void:
	assert_eq(InputNames.get_action_key_text("restart"), "Y")


func test_action_key_text_names_a_key_bound_by_key_code() -> void:
	# ui_cancel binds Escape by key code (no physical key)
	assert_eq(InputNames.get_action_key_text("ui_cancel"), "Escape")


func test_action_key_text_falls_back_to_action_name() -> void:
	assert_eq(InputNames.get_action_key_text("action_that_does_not_exist"), "action_that_does_not_exist")


func test_action_button_text_names_the_controller_button() -> void:
	assert_eq(InputNames.get_action_button_text("restart"), "Y")


func test_action_button_text_falls_back_to_action_name() -> void:
	assert_eq(InputNames.get_action_button_text("action_that_does_not_exist"), "action_that_does_not_exist")


func test_action_prompt_text_picks_key_or_button() -> void:
	assert_eq(InputNames.get_action_prompt_text("ui_cancel", false), "Escape")
	assert_eq(InputNames.get_action_prompt_text("restart", true), "Y")


func _key(pressed: bool) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = KEY_A
	e.pressed = pressed
	return e


func _motion(value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = value
	return e


func test_input_device_keyboard_events() -> void:
	assert_eq(InputNames.input_device(_key(true)), InputNames.DEVICE_KEYBOARD)
	var click := InputEventMouseButton.new()
	click.pressed = true
	assert_eq(InputNames.input_device(click), InputNames.DEVICE_KEYBOARD)
	assert_eq(InputNames.input_device(_key(false)), -1)
	assert_eq(InputNames.input_device(InputEventMouseMotion.new()), -1)


func test_input_device_joypad_events() -> void:
	var button := InputEventJoypadButton.new()
	button.pressed = true
	assert_eq(InputNames.input_device(button), InputNames.DEVICE_JOYPAD)
	assert_eq(InputNames.input_device(_motion(0.8)), InputNames.DEVICE_JOYPAD)
	assert_eq(InputNames.input_device(_motion(-0.8)), InputNames.DEVICE_JOYPAD)
	assert_eq(InputNames.input_device(_motion(0.2)), -1)
