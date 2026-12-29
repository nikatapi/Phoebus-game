class_name BellMimic
extends Enemy
## Bell Mimic (Bell Spires): a small verdigris bell that hops after Feebus
## on its clapper. It crouches for 0.4 s before each hop (the telegraph),
## leaps toward him and lands with a clang. Two hits.

const SHEET := preload("res://assets/sprites/bell_mimic.png")
const SENSE := 140.0
const CROUCH := 0.4
const HOP := Vector2(85, -230)
const LANDED_REST := 0.6

enum Phase { IDLE, CROUCH, AIR, REST }

var phase := Phase.IDLE
var _t := 0.0

func _init() -> void:
	max_hp = 2
	body_size = Vector2(12, 16)

func _make_sprite() -> AnimatedSprite2D:
	return Sheets.sprite(SHEET, Vector2i(20, 22), [["idle", 2, 2, true], ["crouch", 1, 1, false], ["hop", 1, 1, false]])

func _behave(delta: float) -> void:
	_t += delta
	var p := _player()
	match phase:
		Phase.IDLE, Phase.REST:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if phase == Phase.REST and _t >= LANDED_REST:
				_go(Phase.IDLE)
			elif phase == Phase.IDLE and p and absf(p.global_position.x - global_position.x) < SENSE \
					and absf(p.global_position.y - global_position.y) < 80.0 and is_on_floor():
				facing = 1 if p.global_position.x > global_position.x else -1
				_sprite.play("crouch")
				_go(Phase.CROUCH)
		Phase.CROUCH:
			velocity.x = 0.0
			if _t >= CROUCH:
				velocity = Vector2(facing * HOP.x, HOP.y)
				_sprite.play("hop")
				_go(Phase.AIR)
		Phase.AIR:
			if is_on_wall():
				velocity.x = 0.0
			if _t > 0.1 and is_on_floor():
				Sfx.play("bell_clang")
				_sprite.play("idle")
				_go(Phase.REST)
	_apply_gravity(delta)
	move_and_slide()

func _go(next: Phase) -> void:
	phase = next
	_t = 0.0
