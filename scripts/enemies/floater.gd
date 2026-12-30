class_name Floater
extends Enemy
## Plague Mote (Drowned Crypt): a floating virus. Hovers and bobs around its
## home point, drifts slowly toward Feebus when he comes close, and returns
## home when he leaves. Ignores gravity; walls still stop it. One hit, and it
## can be stomped like any enemy.

const SHEET := preload("res://assets/sprites/mote.png")
const BOB_AMP := 6.0
const BOB_SPEED := 2.2
const PATROL := 40.0       # half-width of the idle drift
const PATROL_SPEED := 0.6  # radians per second of the idle drift
const SENSE := 120.0
const LEASH := 170.0
const CHASE_SPEED := 32.0
const RETURN_SPEED := 40.0

var _home := Vector2.ZERO
var _t := 0.0

func _init() -> void:
	max_hp = 1
	body_size = Vector2(12, 12)

func _ready() -> void:
	hovers = true
	super()
	_home = global_position
	_t = randf() * TAU

func _make_sprite() -> AnimatedSprite2D:
	# Feet origin on the cell's bottom row, the body spans the middle.
	var s := Sheets.sprite(SHEET, Vector2i(20, 20), [["float", 4, 6, true]])
	s.position = Vector2(0, 4)
	return s

func _apply_gravity(_delta: float) -> void:
	velocity.y = 0.0 # floats

func _behave(delta: float) -> void:
	_t += delta
	var target := _home + Vector2(sin(_t * PATROL_SPEED) * PATROL, sin(_t * BOB_SPEED) * BOB_AMP)
	var speed := RETURN_SPEED
	var p := _player()
	if p:
		var chest := p.global_position + Vector2(0, -12)
		if chest.distance_to(global_position) < SENSE and chest.distance_to(_home) < LEASH:
			target = chest
			speed = CHASE_SPEED
	var to := target - global_position
	velocity = to.limit_length(speed) if to.length() > 1.0 else Vector2.ZERO
	if absf(velocity.x) > 2.0:
		facing = 1 if velocity.x > 0.0 else -1
	move_and_slide()
