class_name Character
extends CharacterBody3D

@export var health: int = 10

var is_dead: bool = false

@onready var max_health: int = health

# The health that the server sends to the clients. They take the difference as damage, so the same
# animations and sounds play there
var synced_health: int:
	get:
		return health
	set(value):
		if value < health:
			damage(health - value)
		elif is_dead and value > 0:
			revive()
		health = value

signal damage_taken(amount: int, source: Node3D)
signal died
signal revived

func damage(amount: int, source: Node3D = null) -> void:
	if not is_dead:
		health -= amount
		damage_taken.emit(amount, source)
		if health <= 0:
			is_dead = true
			died.emit()

func revive() -> void:
	health = max_health
	is_dead = false
	revived.emit()
