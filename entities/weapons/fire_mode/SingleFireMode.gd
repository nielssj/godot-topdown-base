class_name SingleFireMode
extends FireMode

@export var projectile_speed: float = 20.0
@export var projectile_lifetime: float = 3.0
@export var projectile_damage: float = 1.0

func fire_pressed(weapon: Weapon) -> bool:
	return weapon.shoot(projectile_speed, projectile_lifetime, projectile_damage)
