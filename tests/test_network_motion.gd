extends GutTest

var motion: NetworkMotion
var body: Node3D
var model: Node3D


func before_each() -> void:
	body = Node3D.new()
	model = Node3D.new()
	body.add_child(model)
	add_child_autofree(body)
	motion = NetworkMotion.new()
	motion.body = body
	motion.model = model
	add_child_autofree(motion)


func _receive(tick: int, x: float) -> void:
	motion.receive([tick, Vector3(x, 0, 0), Quaternion.IDENTITY])


func _show_at(tick: float) -> float:
	motion._shown_tick = tick
	motion._show()
	return body.position.x


func test_shows_others_between_two_snapshots() -> void:
	_receive(10, 1.0)
	_receive(12, 2.0)
	assert_almost_eq(_show_at(11.0), 1.5, 0.001)


func test_stays_at_the_last_snapshot_when_no_new_one_arrives() -> void:
	_receive(10, 1.0)
	_receive(12, 2.0)
	assert_almost_eq(_show_at(20.0), 2.0, 0.001)


func test_ignores_old_snapshots() -> void:
	_receive(12, 2.0)
	_receive(10, 1.0)
	assert_almost_eq(_show_at(12.0), 2.0, 0.001)


func test_jumps_instead_of_sliding_to_a_far_place() -> void:
	_receive(10, 0.0)
	_receive(12, 10.0)
	assert_eq(_show_at(11.9), 0.0)
	assert_eq(_show_at(12.0), 10.0)


func test_shows_others_later_when_snapshots_arrive_too_late() -> void:
	_receive(10, 1.0)
	for i in 20:
		motion._advance_time()
	assert_gt(motion._delay, NetworkMotion.MIN_DELAY_TICKS)
	assert_eq(motion._shown_tick, 10.0)


func _predict(command: int, x: float) -> void:
	body.position.x = x
	motion.remember(command)


func test_keeps_a_prediction_that_the_server_agrees_with() -> void:
	motion.predicting = true
	_predict(1, 1.0)
	_predict(2, 2.0)
	motion.receive([1, Vector3(1, 0, 0), Quaternion.IDENTITY])
	assert_eq(body.position.x, 2.0)


func test_corrects_a_wrong_prediction_out_of_sight() -> void:
	motion.predicting = true
	_predict(1, 1.0)
	_predict(2, 2.0)
	motion.receive([1, Vector3(0.5, 0, 0), Quaternion.IDENTITY])
	assert_almost_eq(body.position.x, 1.5, 0.001)
	assert_almost_eq(model.global_position.x, 2.0, 0.001, "The model only moves gradually")
	# The next answer already counts with the correction
	motion.receive([2, Vector3(1.5, 0, 0), Quaternion.IDENTITY])
	assert_almost_eq(body.position.x, 1.5, 0.001)


func test_ignores_answers_from_before_a_jump() -> void:
	motion.predicting = true
	_predict(1, 1.0)
	body.position.x = 5.0
	motion.forget()
	motion.receive([1, Vector3(1, 0, 0), Quaternion.IDENTITY])
	assert_eq(body.position.x, 5.0)
