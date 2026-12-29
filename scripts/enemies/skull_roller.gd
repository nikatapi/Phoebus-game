class_name SkullRoller
extends Walker
## Skull Roller (Root Catacombs): a mossy skull that rolls fast along the
## ground. It turns at ledges, but when it slams into a wall it is dazed for
## a moment (stars circling) before rolling back: the safe time to hit it.
## One hit. The frames turn the face clockwise (rolling right); the base
## class flips the sprite when it rolls left, which reverses the turn.

const ROLL_SHEET := preload("res://assets/sprites/skull_roller.png")
const ROLL_SPEED := 78.0
const DAZE_TIME := 0.8

var _daze := 0.0

func _init() -> void:
	max_hp = 1
	body_size = Vector2(12, 12)
	walk_speed = ROLL_SPEED

func _make_sprite() -> AnimatedSprite2D:
	return Sheets.sprite(ROLL_SHEET, Vector2i(16, 16), [["roll", 4, 12, true], ["dazed", 2, 6, true]])

func _behave(delta: float) -> void:
	if _daze > 0.0:
		_daze -= delta
		velocity.x = 0.0
		_apply_gravity(delta)
		move_and_slide()
		if _daze <= 0.0:
			facing = -facing
			_sprite.play("roll")
		return
	if is_on_floor() and is_on_wall():
		_daze = DAZE_TIME
		_sprite.play("dazed")
		Sfx.play("skull_bonk")
		return
	if is_on_floor() and not _ground_ahead():
		facing = -facing
	velocity.x = facing * walk_speed
	_apply_gravity(delta)
	move_and_slide()
