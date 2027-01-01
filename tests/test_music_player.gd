extends GutTest

const FADE := 0.1
const FULL := 0.5

var music: MusicPlayer


func before_each() -> void:
	music = MusicPlayer.new()
	music.stream = AudioStreamGenerator.new()
	music.volume_linear = FULL
	music.fade_seconds = FADE
	add_child_autofree(music)


func test_fade_in_starts_silent_and_ends_at_the_set_volume() -> void:
	music.fade_in()
	assert_true(music.playing)
	assert_almost_eq(music.volume_linear, 0.0, 0.001)
	await wait_seconds(FADE * 3)
	assert_almost_eq(music.volume_linear, FULL, 0.001)


func test_fade_out_stops_after_the_fade() -> void:
	music.fade_in()
	await wait_seconds(FADE * 3)
	music.fade_out()
	assert_true(music.playing, "Still playing while it fades")
	await wait_seconds(FADE * 3)
	assert_false(music.playing)


func test_fade_in_during_a_fade_out_keeps_the_track_playing() -> void:
	music.fade_in()
	await wait_seconds(FADE * 3)
	music.fade_out()
	music.fade_in()
	await wait_seconds(FADE * 3)
	assert_true(music.playing)
	assert_almost_eq(music.volume_linear, FULL, 0.001)


func test_a_looping_track_jumps_back_to_the_start_time() -> void:
	var player := MusicPlayer.new()
	player.stream = AudioStreamMP3.new()
	player.start_seconds = 5.0
	add_child_autofree(player)
	assert_eq(player.stream.loop_offset, 5.0)


func _use_silent_track() -> void:
	# 10 s of silence, so there is a position to resume from
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(80000)
	wav.data = data
	music.stream = wav


func _play_and_fade_out() -> void:
	music.fade_in()
	await wait_seconds(FADE * 5)
	music.fade_out()
	await wait_seconds(FADE * 3)


func test_a_faded_out_track_resumes_where_it_went_silent() -> void:
	_use_silent_track()
	await _play_and_fade_out()
	music.fade_in()
	assert_gt(music.get_playback_position(), FADE)


func test_a_rewound_track_starts_from_the_beginning() -> void:
	_use_silent_track()
	await _play_and_fade_out()
	music.rewind()
	music.fade_in()
	assert_lt(music.get_playback_position(), FADE)


func test_rewind_during_a_fade_out_is_not_overwritten() -> void:
	_use_silent_track()
	music.fade_in()
	await wait_seconds(FADE * 5)
	music.rewind()
	music.fade_out()
	await wait_seconds(FADE * 3)
	music.fade_in()
	assert_lt(music.get_playback_position(), FADE)
