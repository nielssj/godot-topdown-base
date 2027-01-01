class_name StickStepper
extends RefCounted

## Turns an analog stick axis into menu steps: one per push, then repeating while the stick is
## held, like a key. For controls that step on every stick event, such as ItemList.

const PRESS_THRESHOLD = 0.5
# Lower than PRESS_THRESHOLD, so a stick trembling around one value does not step again
const RELEASE_THRESHOLD = 0.3
const REPEAT_DELAY = 0.4
const REPEAT_INTERVAL = 0.15

var _held_direction: int = 0
var _repeat_timer: float = 0.0


## Takes the axis value of a stick event. Returns -1 or 1 when it starts a push, otherwise 0
func feed(axis_value: float) -> int:
	if _held_direction == 0:
		if absf(axis_value) >= PRESS_THRESHOLD:
			_held_direction = int(signf(axis_value))
			_repeat_timer = REPEAT_DELAY
			return _held_direction
	elif absf(axis_value) < RELEASE_THRESHOLD:
		_held_direction = 0
	return 0


## Call every frame. Returns -1 or 1 when a held stick repeats, otherwise 0
func tick(delta: float) -> int:
	if _held_direction == 0:
		return 0
	_repeat_timer -= delta
	if _repeat_timer > 0.0:
		return 0
	_repeat_timer += REPEAT_INTERVAL
	return _held_direction
