class_name Obstacle
extends StaticBody3D

@export var health: int = 4

# The health that the server sends to the clients. They take the difference as damage, so the same
# animations and sounds play there
var synced_health: int:
	get:
		return health
	set(value):
		damage(health - value)

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var explode_sound: AudioStreamPlayer = $ExplodeSound

const DAMAGE_ANIMATION = "ObstacleAnimations/pulse"
const DEATH_ANIMATION = "ObstacleAnimations/death"


func damage(amount: int, _source: Node3D = null) -> void:
	if health <= 0 or amount <= 0:
		return
	health = health - amount
	animation_player.play(DAMAGE_ANIMATION)
	if health <= 0:
		_explode()


func _explode() -> void:
	collision_shape.set_deferred("disabled", true)
	animation_player.stop()
	animation_player.play(DEATH_ANIMATION)
	explode_sound.play()


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == DEATH_ANIMATION:
		# Clients that join later still get the obstacle with the level, and have to hear that it is gone
		if Lobby.is_online():
			visible = false
			return
		# The sound is longer than the animation: let it end, with the obstacle out of sight
		if explode_sound.playing:
			visible = false
			await explode_sound.finished
		queue_free()
