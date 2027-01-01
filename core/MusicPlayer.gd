class_name MusicPlayer
extends AudioStreamPlayer

## A looping music track that fades in and out. It fades up to the volume set on the node.
## After a fade out it resumes where it went silent, until rewind() is called.

@export var fade_seconds: float = 1.0
# Where the track starts, and where it jumps back to when it loops (skips an intro). MP3 and Ogg only
@export var start_seconds: float = 0.0

@onready var _full_volume: float = volume_linear

var _tween: Tween

# Where the next fade in starts playing
var _resume_seconds: float = 0.0
# False after rewind(), so a fade out still under way does not save the old position
var _remember_position: bool = false


func _ready() -> void:
	_resume_seconds = start_seconds
	if stream is AudioStreamMP3 or stream is AudioStreamOggVorbis:
		stream.loop_offset = start_seconds


## Resume from silence, or carry on from the current volume if already playing
func fade_in() -> void:
	_kill_tween()
	_remember_position = true
	if not playing:
		volume_linear = 0.0
		play(_resume_seconds)
	_tween = create_tween()
	_tween.tween_property(self, "volume_linear", _full_volume, fade_seconds)


## Fade to silence, then stop
func fade_out() -> void:
	if not playing:
		return
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(self, "volume_linear", 0.0, fade_seconds)
	_tween.tween_callback(_stop_and_remember)


## The next time the track starts, it starts from the beginning (start_seconds).
## A track that keeps playing is not interrupted
func rewind() -> void:
	_resume_seconds = start_seconds
	_remember_position = false


func _stop_and_remember() -> void:
	if _remember_position:
		_resume_seconds = get_playback_position()
	stop()


func _kill_tween() -> void:
	if _tween != null:
		_tween.kill()
