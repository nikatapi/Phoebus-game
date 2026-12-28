class_name Walker
extends Enemy
## Syringe Stalker: a syringe of crimson fluid scuttling on six legs,
## needle first. Patrols, turns at walls and ledges. One hit to kill.
## Base class for other patrollers (Charger, GlassWalker).

const SPEED := 35.0
const SHEET := preload("res://assets/sprites/syringe.png")

var walk_speed := SPEED # subclasses change this in _init()

func _init() -> void:
	max_hp = 1
	body_size = Vector2(24, 10)

func _make_sprite() -> AnimatedSprite2D:
	return Sheets.sprite(SHEET, Vector2i(34, 14), [["walk", 4, 9, true]])

func _behave(delta: float) -> void:
	if is_on_floor() and (is_on_wall() or not _ground_ahead()):
		facing = -facing
	velocity.x = facing * walk_speed
	_apply_gravity(delta)
	move_and_slide()

func _ground_ahead() -> bool:
	var from := global_position + Vector2(facing * (body_size.x / 2.0 + 2.0), -2.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 10), 1)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()
