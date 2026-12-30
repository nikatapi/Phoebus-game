class_name StormCrow
extends Enemy
## Storm Crow (Bell Spires): perches in mid-air on the wind. When Feebus
## passes beneath, it caws (0.5 s telegraph: beak open, red eye), then dives
## at the spot where he stood, and flaps back to its perch. One hit; a stomp
## or a drumstick hit as it pulls out of the dive is the way to beat it.

const SHEET := preload("res://assets/sprites/storm_crow.png")
const SENSE_X := 150.0
const CAW := 0.5
const DIVE_SPEED := 200.0
const DIVE_MAX := 0.9
const RETURN_SPEED := 90.0
const REST := 1.2

enum Phase { PERCH, CAW, DIVE, RETURN, REST }

var phase := Phase.PERCH
var _home := Vector2.ZERO
var _target := Vector2.ZERO
var _t := 0.0

func _init() -> void:
	max_hp = 1
	body_size = Vector2(14, 10)

func _ready() -> void:
	hovers = true
	super()
	_home = global_position

func _make_sprite() -> AnimatedSprite2D:
	var s := Sheets.sprite(SHEET, Vector2i(24, 20), [["perch", 2, 3, true], ["caw", 1, 1, false], ["dive", 2, 10, true]])
	s.position = Vector2(0, 4)
	return s

func _apply_gravity(_delta: float) -> void:
	velocity.y = 0.0

func _behave(delta: float) -> void:
	_t += delta
	var p := _player()
	match phase:
		Phase.PERCH, Phase.REST:
			velocity = Vector2(0, sin(_t * 3.0) * 6.0) # riding the wind
			if p:
				facing = 1 if p.global_position.x > global_position.x else -1
			if phase == Phase.REST and _t >= REST:
				_go(Phase.PERCH)
			elif phase == Phase.PERCH and p and absf(p.global_position.x - global_position.x) < SENSE_X \
					and p.global_position.y > global_position.y + 10.0:
				_target = p.global_position + Vector2(0, -10)
				_sprite.play("caw")
				Sfx.play("crow_caw")
				_go(Phase.CAW)
		Phase.CAW:
			velocity = Vector2.ZERO
			if _t >= CAW:
				_sprite.play("dive")
				_go(Phase.DIVE)
		Phase.DIVE:
			var to := _target - global_position
			velocity = to.normalized() * DIVE_SPEED
			facing = 1 if to.x >= 0.0 else -1
			if to.length() < 6.0 or _t >= DIVE_MAX or is_on_wall() or is_on_floor():
				_go(Phase.RETURN)
		Phase.RETURN:
			var back := _home - global_position
			velocity = back.limit_length(RETURN_SPEED)
			if absf(back.x) > 2.0:
				facing = 1 if back.x > 0.0 else -1
			if back.length() < 3.0:
				global_position = _home
				_sprite.play("perch")
				_go(Phase.REST)
	move_and_slide()

func _go(next: Phase) -> void:
	phase = next
	_t = 0.0
