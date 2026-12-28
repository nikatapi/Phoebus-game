class_name Shooter
extends Enemy
## Drake Whelp: perched. Faces Feebus when he is in range, its throat and
## chest glow as a warning, then it spits a slow fireball. Two hits.

const RANGE := 230.0
const FIRE_INTERVAL := 2.2
const TELEGRAPH := 0.45
const SHOT_SPEED := 110.0
const FIRE_POSE := 0.2
const SHEET := preload("res://assets/sprites/drake.png")

var _timer := 1.0
var _pose := 0.0

func _init() -> void:
	max_hp = 2
	body_size = Vector2(16, 18)

func _make_sprite() -> AnimatedSprite2D:
	return Sheets.sprite(SHEET, Vector2i(24, 22),
		[["idle", 1, 1, true], ["warn", 2, 10, true], ["fire", 1, 1, false]])

func _behave(delta: float) -> void:
	_apply_gravity(delta)
	velocity.x = 0.0
	move_and_slide()
	_pose -= delta
	var p := _player()
	if p == null:
		return
	var to_p := p.global_position - global_position
	if absf(to_p.x) > RANGE or absf(to_p.y) > 80.0:
		_timer = minf(_timer + delta, FIRE_INTERVAL) # rearm slowly while idle
		_set_anim("idle")
		return
	facing = 1 if to_p.x > 0.0 else -1
	_timer -= delta
	if _pose > 0.0:
		_set_anim("fire")
	elif _timer <= TELEGRAPH:
		_set_anim("warn")
	else:
		_set_anim("idle")
	if _timer <= 0.0:
		_fire()
		_timer = FIRE_INTERVAL

func _set_anim(a: String) -> void:
	if _sprite.animation != a:
		_sprite.play(a)

func _fire() -> void:
	var shot := Projectile.new()
	shot.velocity = Vector2(facing * SHOT_SPEED, 0.0)
	shot.position = global_position + Vector2(facing * 10, -14)
	get_parent().add_child(shot)
	_pose = FIRE_POSE
