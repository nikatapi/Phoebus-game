class_name RootSnapper
extends Enemy
## Root Snapper (Root Catacombs): a gnarled root-maw buried in the soil.
## Only a twitching root tip shows. When Feebus comes close the soil
## rumbles (0.5 s telegraph), then it bursts up and snaps for a while
## before sinking back. Harmless and unhittable while buried; two hits
## while it is up.

const SHEET := preload("res://assets/sprites/root_snapper.png")
const SENSE := Vector2(60, 48)  # half-width, height of the trigger box
const RUMBLE := 0.5
const RISE := 0.18
const UP := 1.3
const REST := 0.9

enum Phase { BURIED, RUMBLE, RISE, UP, REST }

var phase := Phase.BURIED
var _t := 0.0
var _shape: CollisionShape2D

func _init() -> void:
	max_hp = 2
	body_size = Vector2(14, 26)

func _ready() -> void:
	hovers = true
	super()
	_shape = _hurtbox.get_child(0) as CollisionShape2D

func _make_sprite() -> AnimatedSprite2D:
	return Sheets.sprite(SHEET, Vector2i(24, 34), [["buried", 2, 3, true], ["rise", 3, 16, false], ["snap", 2, 7, true]])

func _apply_gravity(_delta: float) -> void:
	velocity.y = 0.0 # rooted

func is_up() -> bool:
	return phase == Phase.RISE or phase == Phase.UP

func _behave(delta: float) -> void:
	_t += delta
	var p := _player()
	match phase:
		Phase.BURIED:
			if p and absf(p.global_position.x - global_position.x) < SENSE.x \
					and global_position.y - p.global_position.y < SENSE.y and p.global_position.y <= global_position.y + 4.0:
				_go(Phase.RUMBLE)
				_sprite.speed_scale = 6.0
				Sfx.play("root_rumble")
		Phase.RUMBLE:
			_sprite.position.x = sin(_t * 70.0) * 1.0
			if _t >= RUMBLE:
				_sprite.position.x = 0.0
				_sprite.speed_scale = 1.0
				_sprite.play("rise")
				_go(Phase.RISE)
		Phase.RISE:
			if _t >= RISE:
				_sprite.play("snap")
				_go(Phase.UP)
		Phase.UP:
			if _t >= UP:
				_sprite.play("buried")
				_go(Phase.REST)
		Phase.REST:
			if _t >= REST:
				_go(Phase.BURIED)

func _go(next: Phase) -> void:
	phase = next
	_t = 0.0

func _check_contact() -> void:
	if is_up():
		super()

func hurt(amount: int, from: Vector2) -> void:
	if not is_up():
		return
	super(amount, from)
