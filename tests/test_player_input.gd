extends GutTest

var input: PlayerInput


func before_each() -> void:
	input = PlayerInput.new()
	add_child_autofree(input)


func test_direction_is_at_most_one_long() -> void:
	input._set_direction(Vector2(30, 40))
	assert_almost_eq(input.direction, Vector2(0.6, 0.8), Vector2(0.001, 0.001))


func test_direction_has_to_be_a_real_number() -> void:
	input._set_direction(Vector2(NAN, INF))
	assert_eq(input.direction, Vector2.ZERO)


func test_turning_off_lets_go_of_the_fire_button() -> void:
	watch_signals(input)
	input.enabled = false
	assert_signal_emitted(input.fire_released)


func test_input_of_another_client_is_not_read_here() -> void:
	input.set_multiplayer_authority(2)
	input.direction = Vector2.RIGHT
	input._physics_process(0.0)
	assert_eq(input.direction, Vector2.RIGHT)


func test_player_stops_when_the_client_is_silent() -> void:
	input.set_multiplayer_authority(2)
	input._set_direction(Vector2.RIGHT)
	input._physics_process(PlayerInput.SILENCE_SECONDS + 0.1)
	assert_eq(input.direction, Vector2.ZERO)
