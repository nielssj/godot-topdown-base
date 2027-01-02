extends GutTest

var input: PlayerInput


func before_each() -> void:
	input = PlayerInput.new()
	add_child_autofree(input)


func _send(count: int) -> void:
	for i in count:
		input.last_command += 1
		input.receive_command(input.last_command, Vector2.RIGHT, false)


func _numbers(commands: Array[Array]) -> Array:
	return commands.map(func(command: Array) -> int: return command[0])


func test_direction_is_at_most_one_long() -> void:
	input.receive_command(1, Vector2(30, 40), false)
	assert_almost_eq(input.take_commands()[0][1], Vector2(0.6, 0.8), Vector2(0.001, 0.001))


func test_direction_has_to_be_a_real_number() -> void:
	input.receive_command(1, Vector2(NAN, INF), false)
	assert_eq(input.take_commands()[0][1], Vector2.ZERO)


func test_runs_one_command_per_tick_in_order() -> void:
	_send(2)
	assert_eq(_numbers(input.take_commands()), [1])
	assert_eq(_numbers(input.take_commands()), [2])
	assert_eq(input.take_commands(), [] as Array[Array])
	assert_eq(input.last_command, 2)


func test_more_commands_do_not_make_the_player_faster() -> void:
	_send(20)
	for i in 10:
		assert_eq(input.take_commands().size(), 1)


func test_catches_up_after_a_gap_in_the_connection() -> void:
	for i in 10:
		input.take_commands()
	_send(10)
	assert_eq(_numbers(input.take_commands()), [1, 2])


func test_skips_commands_when_too_many_are_waiting() -> void:
	_send(PlayerInput.MAX_WAITING_COMMANDS + 5)
	assert_eq(_numbers(input.take_commands()), [6])


func test_fire_is_reported_when_it_changes() -> void:
	watch_signals(input)
	input.set_fire(true)
	input.set_fire(true)
	assert_signal_emit_count(input.fire_pressed, 1)
	input.set_fire(false)
	assert_signal_emit_count(input.fire_released, 1)


func test_turning_off_lets_go_of_all_controls() -> void:
	input.set_fire(true)
	input.enabled = false
	assert_false(input.read_fire())
	assert_eq(input.read_direction(), Vector2.ZERO)
