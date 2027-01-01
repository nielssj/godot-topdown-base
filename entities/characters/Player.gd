class_name Player
extends Character

@export var speed: float = 4.0
@export var fall_acceleration: float = 75.0
@export var enable_control: bool = true
# Falling below this height puts the player back at spawn_position
@export var fall_threshold: float = -10.0

@onready var mesh = $Mesh
@onready var input: PlayerInput = $PlayerInput
@onready var weapon: Weapon = get_node_or_null("Mesh/Weapon")
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var hurt_sound: AudioStreamPlayer = $HurtSound

const CASTING_ANIMATION = "PlayerAnimations/Casting"
const DAMAGE_ANIMATION = "PlayerAnimations/Pulse"

# Where the player returns to after a fall. Starts as the position the player is placed at
var spawn_position: Vector3 = Vector3.ZERO


func _ready() -> void:
	spawn_position = global_position
	# Players walk through each other, so they cannot block a doorway or the place where others start
	for other in get_tree().get_nodes_in_group("player"):
		if other is Player and other != self:
			add_collision_exception_with(other)
			other.add_collision_exception_with(self)


func _notification(what: int) -> void:
	# A fire button let go while the game is paused is never seen, so let go of it now
	if what == NOTIFICATION_PAUSED and is_node_ready():
		_release_weapon()


# Stand still and hold fire, e.g. while a menu that does not pause the game is open
func set_frozen(frozen: bool) -> void:
	enable_control = not frozen
	if frozen:
		_release_weapon()


func _release_weapon() -> void:
	if weapon:
		weapon.fire_released()


func _physics_process(delta):
	# Clients get the position from the server
	if not multiplayer.is_server():
		return

	# Without control the player stands still, but still falls
	velocity.x = 0.0
	velocity.z = 0.0

	# Handle movement input only if control is enabled
	if enable_control:
		var direction = Vector3(input.direction.x, 0, input.direction.y)

		# Calculate effective speed based on what we're carrying
		var effective_speed = speed

		# Turn player towards current move direction
		if direction != Vector3.ZERO:
			direction = direction.normalized()
			mesh.look_at(position + direction, Vector3.UP)

		# Ground velocity
		velocity.x = direction.x * effective_speed
		velocity.z = direction.z * effective_speed

	# Downward velocity (gravity) - always apply
	velocity.y -= fall_acceleration * delta

	# Move
	move_and_slide()

	if global_position.y < fall_threshold:
		respawn()


# Put the player back at spawn_position, standing still
func respawn() -> void:
	global_position = spawn_position
	velocity = Vector3.ZERO


func _on_fire_pressed() -> void:
	if enable_control and weapon:
		weapon.fire_pressed()


func _on_fire_released() -> void:
	_release_weapon()


func _on_weapon_fired() -> void:
	animation_player.play(CASTING_ANIMATION)


func _on_damage_taken(_amount: int, _source: Node3D) -> void:
	animation_player.stop()
	animation_player.play(DAMAGE_ANIMATION)
	hurt_sound.play()


func _on_died() -> void:
	set_frozen(true)


func _on_revived() -> void:
	respawn()
	set_frozen(false)
