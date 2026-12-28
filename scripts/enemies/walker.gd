class_name Walker
extends Enemy
## Ash Serpent: patrols, turns at walls and ledges. One hit to kill.

const SPEED := 35.0
const SHEET := preload("res://assets/sprites/serpent.png")

var walk_speed := SPEED # subclasses change this in _init()

func _init() -> void:
	max_hp = 1
	body_size = Vector2(20, 8)

func _make_sprite() -> AnimatedSprite2D:
	return Sheets.sprite(SHEET, Vector2i(26, 10), [["slither", 4, 7, true]])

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
