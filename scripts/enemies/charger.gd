class_name Charger
extends Walker
## Ember Salamander: patrols slowly. When Feebus is ahead at the same height
## it rears up (telegraph), then charges fast until it hits a wall or ledge,
## then rests. Two hits.

const SIGHT := 150.0
const REAR_TIME := 0.45
const CHARGE_SPEED := 150.0
const CHARGE_TIME := 1.1
const REST_TIME := 0.8
const SAL_SHEET := preload("res://assets/sprites/salamander.png")

enum State { PATROL, REAR, CHARGE, REST }
var _state := State.PATROL
var _t := 0.0

func _init() -> void:
	max_hp = 2
	body_size = Vector2(20, 8)

func _make_sprite() -> AnimatedSprite2D:
	return Sheets.sprite(SAL_SHEET, Vector2i(24, 10), [["run", 2, 8, true], ["rear", 1, 1, false]])

func _behave(delta: float) -> void:
	_t -= delta
	match _state:
		State.PATROL:
			if is_on_floor() and (is_on_wall() or not _ground_ahead()):
				facing = -facing
			velocity.x = facing * SPEED * 0.6
			if _sees_player():
				_state = State.REAR
				_t = REAR_TIME
				_sprite.play("rear")
		State.REAR:
			velocity.x = 0.0
			if _t <= 0.0:
				_state = State.CHARGE
				_t = CHARGE_TIME
				_sprite.play("run")
				_sprite.speed_scale = 2.5
		State.CHARGE:
			velocity.x = facing * CHARGE_SPEED
			if _t <= 0.0 or is_on_wall() or (is_on_floor() and not _ground_ahead()):
				_state = State.REST
				_t = REST_TIME
				velocity.x = 0.0
				_sprite.speed_scale = 0.0
		State.REST:
			velocity.x = 0.0
			if _t <= 0.0:
				_state = State.PATROL
				_sprite.speed_scale = 1.0
	_apply_gravity(delta)
	move_and_slide()

func _sees_player() -> bool:
	var p := _player()
	if p == null:
		return false
	var d := p.global_position - global_position
	return absf(d.y) < 24.0 and absf(d.x) < SIGHT and signf(d.x) == float(facing)
