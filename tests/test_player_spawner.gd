extends GutTest


func test_first_player_starts_at_the_marker() -> void:
	assert_eq(PlayerSpawner.spawn_offset(0), Vector3.ZERO)


func test_next_players_start_apart_from_each_other() -> void:
	var offsets := range(PlayerSpawner.SPAWNS_IN_CIRCLE + 1).map(PlayerSpawner.spawn_offset)
	for i in offsets.size():
		for j in i:
			assert_gt(offsets[i].distance_to(offsets[j]), 0.6)


func test_places_repeat_when_the_circle_is_full() -> void:
	assert_eq(PlayerSpawner.spawn_offset(PlayerSpawner.SPAWNS_IN_CIRCLE + 1), Vector3.ZERO)
