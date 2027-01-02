class_name NPC
extends Character

# How fast the NPC moves in meters per second
@export var speed: float = 3.0
@export var attack_range: float = 2.0
@export var resume_chase_range: float = 3.0

enum State {
	IDLE,
	CHASING,
	ATTACKING,
	DEAD,
}

# Reference to child model node
@onready var model = $Model
@onready var weapon: Weapon = get_node_or_null("Model/Weapon")
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var vision_area: Area3D = $VisionArea
@onready var death_sound: AudioStreamPlayer = $DeathSound

# The node the NPC is currently pursuing
var target: Node3D = null

var state: State = State.IDLE:
	set(value):
		# Exit functions (match on OLD state before assignment)
		if state != value:
			match state:
				State.IDLE:
					pass
				State.CHASING:
					_exit_chasing()
				State.ATTACKING:
					_exit_attacking()
		# Assign new state
		state = value
		# Enter functions (match on NEW state after assignment)
		match state:
			State.IDLE:
				_enter_idle()
			State.CHASING:
				_enter_chasing()
			State.ATTACKING:
				_enter_attacking()
			State.DEAD:
				_enter_dead()

func _ready() -> void:
	add_to_group("enemies")
	animation_player.play("RESET")


func _physics_process(_delta: float) -> void:
	# Clients get the position from the server, see NetworkMotion
	if not multiplayer.is_server():
		return

	if state in [State.CHASING, State.ATTACKING] and _is_target_gone():
		target = _find_visible_player()
		state = State.CHASING if target else State.IDLE

	# Delegate per-frame logic to the active state
	match state:
		State.IDLE:
			pass
		State.CHASING:
			_tick_chasing()
		State.ATTACKING:
			_tick_attacking()
		State.DEAD:
			pass

# The target died, or its client left the server
func _is_target_gone() -> bool:
	return not is_instance_valid(target) or (target is Character and (target as Character).is_dead)

# Another player who is already in the vision area, which only reports players who enter it
func _find_visible_player() -> Node3D:
	for body in vision_area.get_overlapping_bodies():
		if body.is_in_group("player") and not (body as Character).is_dead:
			return body
	return null

func _enter_idle() -> void:
	pass

func _enter_chasing() -> void:
	if target == null:
		return
	nav_agent.target_position = target.global_position

func _exit_chasing() -> void:
	nav_agent.target_position = Vector3.ZERO

func _enter_attacking() -> void:
	velocity = Vector3.ZERO
	if weapon:
		weapon.fire_pressed()

func _exit_attacking() -> void:
	velocity = Vector3.ZERO
	if weapon:
		weapon.fire_released()

func _enter_dead() -> void:
	velocity = Vector3.ZERO
	collision_shape.set_deferred("disabled", true)
	animation_player.stop()
	animation_player.play("NPCAnimations/Death")
	death_sound.play()

func _tick_chasing() -> void:
	if target == null:
		return

	var target_pos := target.global_position
	nav_agent.target_position = target_pos
	
	# Direct distance for the attack-range gate (not nav distance)
	var to_target := target_pos - global_position
	if to_target.length() <= attack_range:
		state = State.ATTACKING
		return
	
	# Turn model towards current target
	model.look_at(global_position + to_target.normalized(), Vector3.UP)

	# Follow nav path; fall back to direct movement when no valid waypoint
	var next_pos = nav_agent.get_next_path_position()
	var to_next = next_pos - global_position
	var direction = to_next.normalized()

	if to_next.length() < 0.1:
		direction = to_target.normalized() #  falling back to straight-line movement when no nav path is available

	velocity = direction * speed
	move_and_slide()

func _tick_attacking() -> void:
	var to_target := target.global_position - global_position
	var direction := to_target.normalized()
	model.look_at(global_position + direction, Vector3.UP)
	velocity = Vector3.ZERO
	move_and_slide()
	if to_target.length() > resume_chase_range:
		state = State.CHASING
		return
	if weapon:
		weapon.fire_pressed()

func _on_vision_area_body_entered(body: Node3D) -> void:
	# Only an idle NPC reacts to vision, and only the server decides
	if state != State.IDLE or not multiplayer.is_server():
		return
	if body.is_in_group("player"):
		target = body
		state = State.CHASING

func _on_damage_taken(_amount: int, source: Node3D) -> void:
	if source != null and state != State.DEAD:
		target = source
		state = State.CHASING
	animation_player.stop()
	animation_player.play("NPCAnimations/Pulse")

func _on_died() -> void:
	state = State.DEAD
