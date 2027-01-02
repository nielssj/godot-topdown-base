class_name Weapon
extends Node3D

## Fired a shot, on the server and on the clients
signal fired

@export var projectile_scene: PackedScene
@export var pool_size: int = 10
@export var fire_mode: FireMode

@onready var fire_sound: AudioStreamPlayer = $FireSound

var _pool: Array[Projectile] = []
var source: Node3D = null
# The client that controls this weapon. It already showed the shot itself
var predicted_by: int = 0

func _ready() -> void:
	source = _find_source()
	_build_pool.call_deferred()

func _find_source() -> Node3D:
	var n := get_parent()
	while n != null:
		if n is CharacterBody3D:
			return n
		n = n.get_parent()
	return null

func _build_pool() -> void:
	var parent: Node = get_tree().current_scene if get_tree().current_scene else get_tree().root
	for i in pool_size:
		var p: Projectile = projectile_scene.instantiate()
		parent.add_child(p)
		p.deactivate()
		_pool.append(p)

func _exit_tree() -> void:
	for p in _pool:
		if is_instance_valid(p):
			p.queue_free()
	_pool.clear()

func _physics_process(delta: float) -> void:
	fire_mode.process(self, delta)

func fire_pressed() -> bool:
	return fire_mode.fire_pressed(self)

func fire_released() -> bool:
	return fire_mode.fire_released(self)

# Fire a projectile straight ahead, here and on the clients. False if all projectiles are in use
func shoot(speed: float, lifetime: float, damage: float) -> bool:
	var pos := global_position
	var dir := -global_transform.basis.z
	if not _launch(pos, dir, speed, lifetime, damage):
		return false
	# Not rpc(), which also reaches clients that are still loading the level
	for peer_id in Lobby.loaded_peers:
		if peer_id != predicted_by:
			_launch.rpc_id(peer_id, pos, dir, speed, lifetime, damage)
	return true

@rpc("authority", "call_remote", "reliable")
func _launch(pos: Vector3, dir: Vector3, speed: float, lifetime: float, damage: float) -> bool:
	for p in _pool:
		if not p.is_active():
			p.activate(pos, dir, speed, lifetime, damage, source)
			fire_sound.play()
			fired.emit()
			return true
	return false

func get_pool_size() -> int:
	return _pool.size()

func get_active_count() -> int:
	var count := 0
	for p in _pool:
		if p.is_active():
			count += 1
	return count
