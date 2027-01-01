extends GutTest

var stepper: StickStepper


func before_each() -> void:
	stepper = StickStepper.new()


func test_small_movement_does_not_step() -> void:
	assert_eq(stepper.feed(StickStepper.PRESS_THRESHOLD - 0.01), 0)


func test_a_push_steps_once() -> void:
	assert_eq(stepper.feed(0.7), 1)
	assert_eq(stepper.feed(0.8), 0)
	assert_eq(stepper.feed(1.0), 0)


func test_a_push_up_steps_back() -> void:
	assert_eq(stepper.feed(-0.9), -1)


func test_steps_again_only_after_a_release() -> void:
	stepper.feed(1.0)
	stepper.feed(StickStepper.RELEASE_THRESHOLD + 0.01)
	assert_eq(stepper.feed(1.0), 0)
	stepper.feed(StickStepper.RELEASE_THRESHOLD - 0.01)
	assert_eq(stepper.feed(1.0), 1)


func test_does_not_repeat_at_rest() -> void:
	assert_eq(stepper.tick(10.0), 0)


func test_repeats_while_held() -> void:
	stepper.feed(-1.0)
	assert_eq(stepper.tick(StickStepper.REPEAT_DELAY - 0.01), 0)
	assert_eq(stepper.tick(0.02), -1)
	assert_eq(stepper.tick(StickStepper.REPEAT_INTERVAL - 0.02), 0)
	assert_eq(stepper.tick(0.02), -1)


func test_a_new_push_waits_for_the_delay_again() -> void:
	stepper.feed(1.0)
	stepper.tick(StickStepper.REPEAT_DELAY - 0.01)
	stepper.feed(0.0)
	stepper.feed(1.0)
	assert_eq(stepper.tick(StickStepper.REPEAT_DELAY - 0.01), 0)
