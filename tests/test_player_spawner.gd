extends GutTest


func test_first_player_starts_at_the_marker() -> void:
	assert_eq(PlayerSpawner.spawn_offset(0), Vector3.ZERO)


func test_next_players_start_apart_from_each_other() -> void:
	var offsets := range(PlayerSpawner.SPAWNS_IN_CIRCLE + 1).map(PlayerSpawner.spawn_offset)
	for i in offsets.size():
		for j in i:
			assert_gt(offsets[i].distance_to(offsets[j]), 0.6)


func test_picks_the_first_free_place() -> void:
	var start := Vector3(1, 0, 1)
	assert_eq(PlayerSpawner.pick_spawn(start, []), start)
	assert_eq(PlayerSpawner.pick_spawn(start, [start]), start + PlayerSpawner.spawn_offset(1))
	# The first player left
	assert_eq(PlayerSpawner.pick_spawn(start, [start + PlayerSpawner.spawn_offset(1)]), start)


func test_shares_places_when_all_are_taken() -> void:
	var taken: Array[Vector3] = []
	for place in PlayerSpawner.SPAWNS_IN_CIRCLE + 1:
		taken.append(PlayerSpawner.spawn_offset(place))
	assert_eq(PlayerSpawner.pick_spawn(Vector3.ZERO, taken), Vector3.ZERO)
	taken.append(Vector3.ZERO)
	assert_eq(PlayerSpawner.pick_spawn(Vector3.ZERO, taken), PlayerSpawner.spawn_offset(1))
