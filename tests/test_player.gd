extends GutTest

var PlayerScene = preload("res://entities/characters/Player.tscn")

var player: Player

func before_each():
	# Create player instance
	player = PlayerScene.instantiate()
	add_child_autofree(player)

func after_each():
	if is_instance_valid(player) and not player.is_queued_for_deletion():
		player.queue_free()
		player = null

# Test that the player is initialized properly
func test_player_initialization():
	assert_not_null(player, "Player instance should be created")
	assert_eq(player.speed, 4.0, "Player default speed should be 4")
	assert_eq(player.fall_acceleration, 75.0, "Player default fall_acceleration should be 75")
	assert_true(player.enable_control, "Player control should be enabled by default")
	assert_false(player.animation_player.is_playing(), "No animation should be playing on init")

func test_damage_taken_plays_damage_animation():
	player.damage_taken.emit(1, null)
	assert_eq(player.animation_player.current_animation, Player.DAMAGE_ANIMATION)

func test_spawn_position_is_where_the_player_is_placed():
	var placed: Player = PlayerScene.instantiate()
	placed.position = Vector3(1, 2, 3)
	add_child_autofree(placed)
	assert_eq(placed.spawn_position, Vector3(1, 2, 3))

func test_respawn_returns_to_the_spawn_position_standing_still():
	player.spawn_position = Vector3(1, 2, 3)
	player.global_position = Vector3(0, -20, 0)
	player.velocity = Vector3(1, -30, 0)
	player.respawn()
	assert_eq(player.global_position, Vector3(1, 2, 3))
	assert_eq(player.velocity, Vector3.ZERO)

func test_set_frozen_toggles_control():
	player.set_frozen(true)
	assert_false(player.enable_control)
	player.set_frozen(false)
	assert_true(player.enable_control)

func test_freezing_releases_the_weapon():
	var fire_mode := AutoFireMode.new()
	player.weapon.fire_mode = fire_mode
	player.weapon.fire_pressed()
	player.set_frozen(true)
	assert_false(fire_mode._is_firing)

func test_pausing_releases_the_weapon():
	var fire_mode := AutoFireMode.new()
	player.weapon.fire_mode = fire_mode
	player.weapon.fire_pressed()
	player.notification(Node.NOTIFICATION_PAUSED)
	assert_false(fire_mode._is_firing)

func test_damage_plays_the_hurt_sound():
	player.damage(1)
	assert_true(player.hurt_sound.playing)

func test_death_freezes_the_player():
	player.damage(player.health)
	assert_false(player.enable_control)

func test_reviving_returns_to_the_spawn_position_with_full_health():
	var full_health := player.health
	player.damage(full_health)
	player.global_position = Vector3(5, 0, 5)
	player.revive()
	assert_false(player.is_dead)
	assert_eq(player.health, full_health)
	assert_eq(player.global_position, player.spawn_position)
	assert_true(player.enable_control)

func test_health_from_the_server_counts_as_damage():
	watch_signals(player)
	player.synced_health = player.health - 2
	assert_signal_emitted_with_parameters(player.damage_taken, [2, null])
	player.synced_health = 0
	assert_signal_emit_count(player.died, 1)

func test_health_from_the_server_revives_a_dead_player():
	player.synced_health = 0
	player.synced_health = player.max_health
	assert_false(player.is_dead)
	assert_eq(player.health, player.max_health)

func test_fire_input_shoots_until_the_player_is_dead():
	await get_tree().process_frame # The weapon makes its projectiles deferred
	player.input.fire_pressed.emit()
	assert_eq(player.weapon.get_active_count(), 1)
	assert_eq(player.animation_player.current_animation, Player.CASTING_ANIMATION)
	player.damage(player.health)
	player.input.fire_pressed.emit()
	assert_eq(player.weapon.get_active_count(), 1)
