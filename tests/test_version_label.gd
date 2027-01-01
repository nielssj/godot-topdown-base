extends GutTest

const VersionLabelScene = preload("res://ui/version_label.tscn")


func test_shows_the_project_version() -> void:
	var version_label: VersionLabel = VersionLabelScene.instantiate()
	add_child_autofree(version_label)
	assert_eq(version_label.label.text, ProjectSettings.get_setting("application/config/version"))
