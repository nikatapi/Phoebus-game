class_name Player
extends CharacterBody2D
## Feebus the goldfinch. Movement is tuned to forgive touch controls:
## coyote time, jump buffering, variable jump height, one flutter, glide.

const RUN_SPEED := 140.0
const ACCEL := 1000.0
const AIR_ACCEL := 750.0
const FRICTION := 1200.0
const GRAVITY := 950.0
const MAX_FALL := 330.0
const GLIDE_FALL := 55.0
const JUMP_VELOCITY := -310.0
const FLUTTER_VELOCITY := -250.0
const JUMP_CUT := 0.45
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.15

const DASH_SPEED := 380.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.45

const KILL_Y := 600.0

const BASE_HEARTS := 3
const CONTROLLERS_PER_FEATHER := 3
const INVULN_TIME := 1.0
const HURT_LOCK := 0.25
const KNOCKBACK := Vector2(170, -190)
const STOMP_BOUNCE := -260.0

const PECK_TIME := 0.12
const PECK_COOLDOWN := 0.28
## Tall enough to reach from head height down to the ground, so low
## enemies (serpents, salamanders) are hit as well as tall ones.
const PECK_RANGE := Vector2(24, 24)

## Physics layers: 1 world, 2 player, 3 enemies, 4 enemy projectiles.
const MASK_WORLD := 1
const MASK_ENEMY := 4
const MASK_ENEMY_SHOT := 8

signal health_changed(hearts: int, max_hearts: int)
## Emitted with the Interactable in reach, or null when there is none.
signal interactable_changed(obj: Interactable)
signal died

var spawn_point := Vector2.ZERO
var interactable: Interactable = null
var facing := 1
var max_flutters := 1

var _coyote := 0.0
var _buffer := 0.0
var _flutters := 0
var _gliding := false
var _dash_time := 0.0
var _dash_cooldown := 0.0

var hearts := BASE_HEARTS
var _invuln := 0.0
var _hurt_lock := 0.0
var _peck_time := 0.0
var _peck_cooldown := 0.0

## Every few controllers collected adds a feather (hit point).
func max_hearts() -> int:
	return BASE_HEARTS + GameState.controllers.size() / CONTROLLERS_PER_FEATHER

func _ready() -> void:
	hearts = max_hearts()
	GameState.collected.connect(_on_collected)
	spawn_point = global_position
	_build_sprite()
	collision_layer = 2
	collision_mask = MASK_WORLD

func _process(delta: float) -> void:
	_update_animation()
	if _invuln > 0.0:
		_invuln -= delta
		modulate.a = 0.35 if fmod(_invuln, 0.12) < 0.06 else 1.0
	else:
		modulate.a = 1.0

func _physics_process(delta: float) -> void:
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	_peck_cooldown = maxf(_peck_cooldown - delta, 0.0)
	_hurt_lock = maxf(_hurt_lock - delta, 0.0)
	if _peck_time > 0.0:
		_peck_time -= delta

	if _hurt_lock <= 0.0:
		if Input.is_action_just_pressed("swap_power"):
			GameState.swap_active()
		if Input.is_action_just_pressed("power"):
			_use_power()
		if Input.is_action_just_pressed("attack"):
			# The attack button doubles as "use" while standing at something.
			if is_instance_valid(interactable) and is_on_floor():
				velocity.x = 0.0
				interactable.interact(self)
			else:
				_peck()

	if _dash_time > 0.0:
		_dash_time -= delta
		velocity = Vector2(facing * DASH_SPEED, 0.0)
		move_and_slide()
		_hit_in_front(Vector2(facing * 14, -8), Vector2(20, 16), MASK_ENEMY | MASK_ENEMY_SHOT, 1)
		return

	if _hurt_lock > 0.0:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		move_and_slide()
		return

	_horizontal(delta)
	_vertical(delta)
	move_and_slide()

	if global_position.y > KILL_Y:
		_fell_in_pit()

func _horizontal(delta: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	var accel := ACCEL if is_on_floor() else AIR_ACCEL
	if absf(dir) > 0.1:
		velocity.x = move_toward(velocity.x, dir * RUN_SPEED, accel * delta)
		var new_facing := 1 if dir > 0.0 else -1
		if new_facing != facing:
			facing = new_facing
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

func _vertical(delta: float) -> void:
	if is_on_floor():
		_coyote = COYOTE_TIME
		_flutters = max_flutters
	else:
		_coyote -= delta

	if Input.is_action_just_pressed("jump"):
		_buffer = JUMP_BUFFER
	else:
		_buffer -= delta

	if _buffer > 0.0:
		if _coyote > 0.0:
			velocity.y = JUMP_VELOCITY
			_coyote = 0.0
			_buffer = 0.0
			Sfx.play("jump")
		elif _flutters > 0:
			velocity.y = FLUTTER_VELOCITY
			_flutters -= 1
			_buffer = 0.0
			Sfx.play("flutter")

	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT

	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)

	_gliding = not is_on_floor() and velocity.y > 0.0 and Input.is_action_pressed("jump")
	if _gliding:
		velocity.y = minf(velocity.y, GLIDE_FALL)

func _use_power() -> void:
	match GameState.active_sign():
		"aries":
			if _dash_cooldown <= 0.0:
				_dash_time = DASH_TIME * (1.3 if GameState.is_in_season("aries") else 1.0)
				_dash_cooldown = DASH_COOLDOWN
				_break_walls_ahead()
		_:
			pass # Other signs are implemented as their worlds are built.

func _break_walls_ahead() -> void:
	for body in _query(Vector2(facing * 24, -8), Vector2(40, 16), MASK_WORLD, false):
		if body.has_method("smash"):
			body.call("smash")

# --- Combat -----------------------------------------------------------------

func _peck() -> void:
	if _peck_cooldown > 0.0:
		return
	_peck_cooldown = PECK_COOLDOWN
	_peck_time = PECK_TIME
	var hits := _hit_in_front(Vector2(facing * (6 + PECK_RANGE.x / 2.0), -PECK_RANGE.y / 2.0), PECK_RANGE,
		MASK_ENEMY | MASK_ENEMY_SHOT, 1)
	Sfx.play("headbutt_hit" if hits > 0 else "headbutt")

## Returns how many things were hit.
func _hit_in_front(offset: Vector2, size: Vector2, mask: int, damage: int) -> int:
	var hits := 0
	for target in _query(offset, size, mask, true):
		if target.has_method("hurt"):
			target.call("hurt", damage, global_position)
			hits += 1
	return hits

func _query(offset: Vector2, size: Vector2, mask: int, areas: bool) -> Array[Object]:
	var query := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	query.shape = shape
	query.transform = Transform2D(0.0, global_position + offset)
	query.collision_mask = mask
	query.collide_with_bodies = true
	query.collide_with_areas = areas
	var out: Array[Object] = []
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 16):
		var c: Object = hit["collider"]
		if c != null and c not in out:
			out.append(c)
	return out

## 0..1 readiness of the active power, for the HUD bar.
func power_ready_ratio() -> float:
	if GameState.active_sign() == "":
		return 0.0
	return 1.0 - clampf(_dash_cooldown / DASH_COOLDOWN, 0.0, 1.0)

func is_dashing() -> bool:
	return _dash_time > 0.0

## Called by enemies on contact. Returns true if the hit landed.
func take_damage(amount: int, from: Vector2) -> bool:
	if _invuln > 0.0 or is_dashing() or hearts <= 0:
		return false
	hearts = maxi(hearts - amount, 0)
	health_changed.emit(hearts, max_hearts())
	if hearts == 0:
		_die()
		return true
	_invuln = INVULN_TIME
	_hurt_lock = HURT_LOCK
	var away := 1.0 if global_position.x >= from.x else -1.0
	velocity = Vector2(away * KNOCKBACK.x, KNOCKBACK.y)
	return true

## Called by enemies when Feebus lands on them.
func stomp_bounce() -> void:
	velocity.y = STOMP_BOUNCE
	Sfx.play("headbutt_hit")
	_flutters = max_flutters # reward: stomping refreshes the flutter

func _on_collected(kind: String, _id: String) -> void:
	if kind == "controller" and GameState.controllers.size() % CONTROLLERS_PER_FEATHER == 0:
		heal_full() # new feather arrives filled

func set_interactable(obj: Interactable) -> void:
	interactable = obj
	interactable_changed.emit(obj)

func clear_interactable(obj: Interactable) -> void:
	if interactable == obj:
		interactable = null
		interactable_changed.emit(null)

func heal_full() -> void:
	hearts = max_hearts()
	health_changed.emit(hearts, max_hearts())

## Deep water (Drowned Crypt) counts as a pit.
func drown() -> void:
	_fell_in_pit()

func _fell_in_pit() -> void:
	# A pit costs one heart and returns you to the last checkpoint.
	hearts = maxi(hearts - 1, 0)
	if hearts == 0:
		_die()
		return
	health_changed.emit(hearts, max_hearts())
	_reset_to_checkpoint()
	_invuln = INVULN_TIME

func _die() -> void:
	died.emit()
	_reset_to_checkpoint()
	heal_full()
	_invuln = INVULN_TIME

func _reset_to_checkpoint() -> void:
	global_position = spawn_point
	velocity = Vector2.ZERO
	_dash_time = 0.0
	_hurt_lock = 0.0

func respawn() -> void:
	_reset_to_checkpoint()

# --- Sprite ----------------------------------------------------------------
# Sheet generated by tools/sprites/feebus.py: 32x40 cells, one animation per
# row, feet on the bottom pixel row. Keep ANIMS in the same order as there.

const SHEET := preload("res://assets/sprites/feebus.png")
const CELL := Vector2i(32, 40)
const ANIMS := [ # name, frames, fps, loop
	["idle", 2, 3.0, true],
	["run", 4, 10.0, true],
	["jump", 1, 1.0, false],
	["fall", 1, 1.0, false],
	["glide", 2, 6.0, true],
	["attack", 2, 14.0, false],
	["hurt", 1, 1.0, false],
]

var _sprite: AnimatedSprite2D

func _build_sprite() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for row in ANIMS.size():
		var a: Array = ANIMS[row]
		frames.add_animation(a[0])
		frames.set_animation_speed(a[0], a[2])
		frames.set_animation_loop(a[0], a[3])
		for col in int(a[1]):
			var t := AtlasTexture.new()
			t.atlas = SHEET
			t.region = Rect2(col * CELL.x, row * CELL.y, CELL.x, CELL.y)
			frames.add_frame(a[0], t)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = frames
	_sprite.centered = false
	_sprite.offset = Vector2(-CELL.x / 2.0, -CELL.y)
	add_child(_sprite)
	_sprite.play("idle")

func _update_animation() -> void:
	_sprite.flip_h = facing < 0
	var anim := "idle"
	if _hurt_lock > 0.0:
		anim = "hurt"
	elif _peck_time > 0.0:
		anim = "attack"
	elif is_dashing():
		anim = "run"
	elif is_on_floor():
		anim = "run" if absf(velocity.x) > 10.0 else "idle"
	elif _gliding:
		anim = "glide"
	else:
		anim = "jump" if velocity.y < 0.0 else "fall"
	if _sprite.animation != anim:
		_sprite.play(anim)
	_sprite.speed_scale = 2.0 if is_dashing() else 1.0
