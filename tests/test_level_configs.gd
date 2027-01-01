extends GutTest

const CONFIGS_DIR = "res://levels/configs/"


func test_every_level_has_a_title_and_a_player_spawn() -> void:
	for file in DirAccess.get_files_at(CONFIGS_DIR):
		var config: LevelConfig = load(CONFIGS_DIR + file)
		assert_ne(config.title, "", "%s needs a title" % file)
		var level: Node = autofree(config.scene.instantiate())
		assert_not_null(level.get_node_or_null(LevelLoader.PLAYER_SPAWN), "%s needs a player spawn" % file)
