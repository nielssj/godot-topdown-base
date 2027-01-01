class_name VersionLabel
extends CanvasLayer

## Shows the game version in the corner. The export scripts set it to the release version.

@onready var label: Label = $Label


func _ready() -> void:
	label.text = ProjectSettings.get_setting("application/config/version")
