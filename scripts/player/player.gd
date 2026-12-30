class_name Player
extends CharacterBody2D
## Feebus the goldfinch. Movement is tuned to forgive touch controls:
## coyote time, jump buffering, variable jump height, one flutter, glide,
## and a ledge assist that lifts him over a ledge he only just missed.
## Reach: a held jump plus a flutter tapped near the top rises about 92 to
## 97 px (measured by the self-test), plus the assist's 12 px. A quick tap of the flutter gives its full height: only
## the ground jump is shortened by letting go early.

const RUN_SPEED := 140.0
const ACCEL := 1000.0
const AIR_ACCEL := 750.0
const FRICTION := 1200.0
const GRAVITY := 950.0
const MAX_FALL := 330.0
const GLIDE_FALL := 55.0
const JUMP_VELOCITY := -325.0
const FLUTTER_VELOCITY := -285.0
const LEDGE_ASSIST := 12.0  # px: how far below a ledge's top he can still be pulled up
const JUMP_CUT := 0.45
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.15

## Zodiac powers (one button; swap cycles through the unlocked ones).
## Aries, Ram Dash: burst forward, smash cracked walls.
const DASH_SPEED := 380.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.45
## Taurus, Ground Pound: in the air, slam straight down, breaking cracked
## floors on the way; the landing shockwave hurts and stuns what's near.
## On the ground the shockwave goes off where he stands.
const POUND_SPEED := 520.0
const POUND_COOLDOWN := 0.6
const POUND_WAVE := Vector2(96, 24)
const POUND_STUN := 1.0
## Aquarius, Frost Pour: throw icy water ahead in an arc. It freezes into
## an ice slab on water, and freezes enemies solid for a moment.
const FROST_VELOCITY := Vector2(170, -60)
const FROST_COOLDOWN := 0.6
## Cancer, Shell Guard: a shell that blocks the next hit and bounces
## fireballs back at whoever threw them.
const SHELL_TIME := 1.2
const SHELL_COOLDOWN := 2.5
const SHELL_REACH := 30.0

const KILL_Y := 600.0

const BASE_HEARTS := 3
const CONTROLLERS_PER_FEATHER := 3
const INVULN_TIME := 1.0
const HURT_LOCK := 0.25
const KNOCKBACK := Vector2(170, -190)
const STOMP_BOUNCE := -260.0

## Squash and stretch (sprite scale, pivoting at the feet) and dust.
const JUMP_STRETCH := Vector2(0.8, 1.22)
const LAND_SQUASH := Vector2(1.26, 0.76)
const SQUASH_RETURN := 14.0   # how fast the sprite springs back to normal
const LAND_MIN_SPEED := 140.0 # falls slower than this land without a squash
const RUN_DUST_EVERY := 0.24

## Drumstick: a quick close-range swing in front. Faster than the old
## head-butt it replaced; a hit also stuns the enemy briefly so swings chain, and pops
## a cartoon "POW!" over the impact. The box reaches from head height down
## to the ground, so low enemies (syringes, salamanders) are hit too.
const SWING_TIME := 0.1
const SWING_COOLDOWN := 0.2
const SWING_RANGE := Vector2(26, 24)
const SWING_STUN := 0.3

## Lasso: a rope thrown straight ahead at chest height. Reaches about three
## body lengths, stops at walls, lassoes the nearest enemy (1 damage) and
## reels in any collectible it touches. Slower than the drumstick.
const LASSO_RANGE := 76.0
const LASSO_WINDUP := 0.12   # seconds the loop spins overhead before the throw
const LASSO_OUT := 0.13      # seconds to full reach
const LASSO_BACK := 0.11     # seconds to reel back from full reach
const LASSO_COOLDOWN := 0.55
const LASSO_Y := -15.0       # rope height above the feet
const LASSO_BAND := 14.0     # height of the strip the rope sweeps
const LASSO_HAND := 10.0     # rope leaves the body this far in front

## Physics layers: 1 world, 2 player, 3 enemies, 4 enemy projectiles.
const MASK_WORLD := 1
const MASK_ENEMY := 4
const MASK_ENEMY_SHOT := 8

signal health_changed(hearts: int, max_hearts: int)
## Emitted with the Interactable in reach, or null when there is none.
signal interactable_changed(obj: Interactable)
signal died

var spawn_point := Vector2.ZERO
## Sideways wind (px/s) from a WindZone gust; it only lasts while the zone
## keeps calling push_wind() every physics frame.
var wind := 0.0
var _wind_ttl := 0.0
var interactable: Interactable = null
var lasso_reach := 0.0       # current rope length, 0 = not out (drawn by _Rope)
var lasso_windup := 0.0      # > 0 while the loop spins overhead (drawn by _Rope)
var _lasso_out := false      # extending (true) or reeling back
var _lasso_max := 0.0
var _lasso_cooldown := 0.0
var facing := 1
var max_flutters := 1

var _cuttable := false # the current rise came from a ground jump
var squash := Vector2.ONE
var _was_floor := true
var _run_dust := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _flutters := 0
var _gliding := false
var _dash_time := 0.0
var _power_cooldown := 0.0
var _power_cooldown_max := 1.0
var _pounding := false
var shell := 0.0             # seconds of Shell Guard left (drawn by _ShellFx)

var hearts := BASE_HEARTS
var _invuln := 0.0
var _hurt_lock := 0.0
var _swing_time := 0.0
var _swing_cooldown := 0.0
## Set by scripted moments (the Concert Stage finale): input is ignored,
## Feebus can't be hurt, and anim_override (if set) picks the animation.
var cutscene := false
var anim_override := ""
## Level-clear celebration: the Lasso's loop twirls over his head.
var twirl := false
var _twirl_t := 0.0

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
	if twirl:
		_twirl_t += delta
		_rope.queue_redraw()
	elif _twirl_t > 0.0:
		_twirl_t = 0.0
		_rope.queue_redraw()
	if _invuln > 0.0:
		_invuln -= delta
		modulate.a = 0.35 if fmod(_invuln, 0.12) < 0.06 else 1.0
	else:
		modulate.a = 1.0

func _physics_process(delta: float) -> void:
	_power_cooldown = maxf(_power_cooldown - delta, 0.0)
	if shell > 0.0:
		shell -= delta
		_reflect_shots()
	_swing_cooldown = maxf(_swing_cooldown - delta, 0.0)
	_lasso_cooldown = maxf(_lasso_cooldown - delta, 0.0)
	_update_lasso(delta)
	_hurt_lock = maxf(_hurt_lock - delta, 0.0)
	if _swing_time > 0.0:
		_swing_time -= delta

	if cutscene:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		move_and_slide()
		return

	if _hurt_lock <= 0.0:
		if Input.is_action_just_pressed("swap_power"):
			GameState.swap_active()
		for i in 4:
			if Input.is_action_just_pressed("power_%d" % (i + 1)):
				GameState.select_power(i)
		if Input.is_action_just_pressed("power"):
			_use_power()
		if Input.is_action_just_pressed("lasso"):
			_throw_lasso()
		if Input.is_action_just_pressed("attack"):
			# The attack button doubles as "use" while standing at something.
			if is_instance_valid(interactable) and is_on_floor():
				velocity.x = 0.0
				interactable.interact(self)
			else:
				_swing()

	if _pounding:
		_pound_step()
		return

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
	var fall_speed := velocity.y
	var turning := is_on_floor() and absf(velocity.x) > 60.0 \
		and signf(velocity.x) != signf(Input.get_axis("move_left", "move_right")) \
		and absf(Input.get_axis("move_left", "move_right")) > 0.1
	move_and_slide()
	_ledge_assist()
	_motion_fx(delta, fall_speed, turning)

	if global_position.y > KILL_Y:
		_fell_in_pit()

## Pressing into a wall in the air with the top of it just below his feet:
## lift him onto the ledge instead of sliding down its face.
func _ledge_assist() -> void:
	if is_on_floor() or not is_on_wall() or velocity.y < -80.0:
		return
	var dir := Input.get_axis("move_left", "move_right")
	if absf(dir) < 0.1:
		return
	var side := 1.0 if dir > 0.0 else -1.0
	var step := Vector2(side * 3.0, 0.0)
	if not test_move(global_transform, step):
		return # not pressing into anything
	var h := 2.0
	while h <= LEDGE_ASSIST:
		var up := Vector2(0.0, -h)
		if not test_move(global_transform, up) and not test_move(global_transform.translated(up), step):
			global_position += up + step
			velocity.y = 0.0
			return
		h += 2.0

## Landing squash and dust, running dust, skid dust on a turn.
func _motion_fx(delta: float, fall_speed: float, turning: bool) -> void:
	var on_floor := is_on_floor()
	if on_floor and not _was_floor and fall_speed > LAND_MIN_SPEED:
		var k := clampf((fall_speed - LAND_MIN_SPEED) / (MAX_FALL - LAND_MIN_SPEED), 0.35, 1.0)
		squash = Vector2.ONE.lerp(LAND_SQUASH, k)
		Fx.puff(global_position, 4 if k > 0.6 else 2)
	_was_floor = on_floor
	if on_floor and absf(velocity.x) > RUN_SPEED * 0.6:
		_run_dust -= delta
		if _run_dust <= 0.0:
			_run_dust = RUN_DUST_EVERY
			Fx.puff(global_position + Vector2(-facing * 6.0, 0.0), 1, 4.0)
	if turning:
		Fx.puff(global_position + Vector2(facing * 4.0, 0.0), 2, 6.0)

func push_wind(speed: float) -> void:
	wind = speed
	_wind_ttl = 0.05

func _horizontal(delta: float) -> void:
	_wind_ttl -= delta
	if _wind_ttl <= 0.0:
		wind = 0.0
	var dir := Input.get_axis("move_left", "move_right")
	var accel := ACCEL if is_on_floor() else AIR_ACCEL
	if absf(dir) > 0.1:
		velocity.x = move_toward(velocity.x, dir * RUN_SPEED + wind, accel * delta)
		var new_facing := 1 if dir > 0.0 else -1
		if new_facing != facing:
			facing = new_facing
	else:
		velocity.x = move_toward(velocity.x, wind, (FRICTION if wind == 0.0 else AIR_ACCEL) * delta)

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
			_cuttable = true
			squash = JUMP_STRETCH
			Fx.puff(global_position, 2, 6.0)
			Sfx.play("jump")
		elif _flutters > 0:
			velocity.y = FLUTTER_VELOCITY
			_flutters -= 1
			_buffer = 0.0
			_cuttable = false # a tapped flutter keeps its full height
			squash = Vector2(0.88, 1.14)
			Sfx.play("flutter")

	if Input.is_action_just_released("jump") and velocity.y < 0.0 and _cuttable:
		velocity.y *= JUMP_CUT
		_cuttable = false

	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)

	_gliding = not is_on_floor() and velocity.y > 0.0 and Input.is_action_pressed("jump")
	if _gliding:
		velocity.y = minf(velocity.y, GLIDE_FALL)

func _use_power() -> void:
	var id := GameState.active_sign()
	if id == "" or _power_cooldown > 0.0:
		return
	var boost := 1.3 if GameState.is_in_season(id) else 1.0
	match id:
		"aries":
			_dash_time = DASH_TIME * boost
			_cooldown(DASH_COOLDOWN)
			_break_walls_ahead()
		"taurus":
			_cooldown(POUND_COOLDOWN)
			if is_on_floor():
				_pound_floor()
				_pound_wave(boost)
			else:
				_pounding = true
				_dash_time = 0.0
				velocity = Vector2(0.0, POUND_SPEED)
				squash = Vector2(0.78, 1.25)
				Sfx.play("pound_dive")
		"aquarius":
			_cooldown(FROST_COOLDOWN)
			var shot := FrostShot.new()
			shot.velocity = Vector2(facing * FROST_VELOCITY.x, FROST_VELOCITY.y)
			shot.slab_life = IceSlab.LIFE * boost
			shot.position = global_position + Vector2(facing * 12.0, -16.0)
			get_parent().add_child(shot)
			Sfx.play("frost_pour")
		"cancer":
			_cooldown(SHELL_COOLDOWN)
			shell = SHELL_TIME * boost
			_reflect_shots()
			Sfx.play("shell_up")

func _cooldown(seconds: float) -> void:
	_power_cooldown = seconds
	_power_cooldown_max = seconds

## Ground Pound fall: straight down, breaking cracked floors under him.
func _pound_step() -> void:
	_pound_floor()
	velocity = Vector2(0.0, POUND_SPEED)
	move_and_slide()
	if is_on_floor():
		_pounding = false
		squash = LAND_SQUASH
		_pound_wave(1.3 if GameState.is_in_season("taurus") else 1.0)
	if global_position.y > KILL_Y:
		_pounding = false
		_fell_in_pit()

func _pound_floor() -> void:
	for body in _query(Vector2(0, 5), Vector2(22, 10), MASK_WORLD, false):
		if body.has_method("pound"):
			body.call("pound")

func _pound_wave(boost: float) -> void:
	var size := POUND_WAVE * Vector2(boost, 1.0)
	for target in _query(Vector2(0, -size.y / 2.0), size, MASK_ENEMY, false):
		if target.has_method("hurt"):
			target.call("hurt", 1, global_position)
		if target.has_method("stun"):
			target.call("stun", POUND_STUN)
	Fx.puff(global_position + Vector2(-10, 0), 4, 8.0)
	Fx.puff(global_position + Vector2(10, 0), 4, 8.0)
	Fx.shake(4.0, 0.18)
	Sfx.play("pound_land")
	var ring := PickupPop.new()
	ring.text = ""
	ring.color = Color("e8dcc0")
	ring.position = global_position
	get_parent().add_child(ring)

## While the shell is up, fireballs that come close fly back.
func _reflect_shots() -> void:
	for shot in _query(Vector2(0, -14), Vector2(SHELL_REACH * 2.0, SHELL_REACH * 2.0), MASK_ENEMY_SHOT, true):
		if shot.has_method("reflect"):
			shot.call("reflect")

func _break_walls_ahead() -> void:
	for body in _query(Vector2(facing * 24, -8), Vector2(40, 16), MASK_WORLD, false):
		if body.has_method("smash"): # cracked walls only; floors need the Ground Pound
			body.call("smash")

# --- Combat -----------------------------------------------------------------

func _swing() -> void:
	if _swing_cooldown > 0.0:
		return
	_swing_cooldown = SWING_COOLDOWN
	_swing_time = SWING_TIME
	var hits := 0
	var reach := Vector2(facing * (6 + SWING_RANGE.x / 2.0), -SWING_RANGE.y / 2.0)
	for target in _query(reach, SWING_RANGE, MASK_ENEMY | MASK_ENEMY_SHOT, true):
		if not target.has_method("hurt"):
			continue
		target.call("hurt", 1, global_position)
		if target.has_method("stun"):
			target.call("stun", SWING_STUN)
		hits += 1
		# POW over the impact: between the stick tip and the target's middle.
		var t := target as Node2D
		var tip := global_position + Vector2(facing * 22.0, -12.0)
		var spot := t.global_position + Vector2(0, -8) if t else tip
		Pow.spawn(tip.lerp(spot, 0.8) + Vector2(facing * 6.0, -10.0)) # clear of Feebus's face
	if hits > 0:
		Fx.shake(1.5, 0.08)
	Sfx.play("stick_hit" if hits > 0 else "stick")

func _throw_lasso() -> void:
	if _lasso_cooldown > 0.0 or is_dashing():
		return
	_lasso_cooldown = LASSO_COOLDOWN
	_lasso_out = true
	lasso_reach = 0.0
	lasso_windup = LASSO_WINDUP
	# Walls stop the rope.
	var from := global_position + Vector2(facing * LASSO_HAND, LASSO_Y)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(facing * LASSO_RANGE, 0), MASK_WORLD)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	_lasso_max = LASSO_RANGE if hit.is_empty() else absf(hit["position"].x - from.x)
	Sfx.play("lasso")

func _update_lasso(delta: float) -> void:
	if lasso_reach <= 0.0 and not _lasso_out:
		return
	if lasso_windup > 0.0:
		lasso_windup = maxf(lasso_windup - delta, 0.0)
		_rope.queue_redraw()
		return
	if _lasso_out:
		lasso_reach = minf(lasso_reach + LASSO_RANGE / LASSO_OUT * delta, _lasso_max)
		var band := Vector2(lasso_reach, LASSO_BAND)
		var center := Vector2(facing * (LASSO_HAND + lasso_reach / 2.0), LASSO_Y)
		# The nearest enemy (or ember) along the rope is lassoed; the rope snaps back.
		var nearest: Object = null
		var best := INF
		for target in _query(center, band, MASK_ENEMY | MASK_ENEMY_SHOT, true):
			if target.has_method("hurt") and target is Node2D:
				var d := absf((target as Node2D).global_position.x - global_position.x)
				if d < best:
					best = d
					nearest = target
		if nearest:
			nearest.call("hurt", 1, global_position)
			Sfx.play("thunk")
			_lasso_out = false
		for c in get_tree().get_nodes_in_group("collectible"):
			var n := c as Node2D
			var rel := n.global_position - global_position
			if signf(rel.x) == float(facing) and absf(rel.x) <= LASSO_HAND + lasso_reach + 6.0 \
					and absf(rel.y - LASSO_Y) <= LASSO_BAND:
				n.call("reel_in", self)
		if lasso_reach >= _lasso_max:
			_lasso_out = false
	else:
		lasso_reach = maxf(lasso_reach - LASSO_RANGE / LASSO_BACK * delta, 0.0)
	_rope.queue_redraw()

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
	return 1.0 - clampf(_power_cooldown / _power_cooldown_max, 0.0, 1.0)

func is_dashing() -> bool:
	return _dash_time > 0.0

## Called by enemies on contact. Returns true if the hit landed.
func take_damage(amount: int, from: Vector2) -> bool:
	if _invuln > 0.0 or is_dashing() or hearts <= 0 or cutscene:
		return false
	if shell > 0.0: # Shell Guard takes the hit and is spent
		shell = 0.0
		_invuln = 0.4
		Fx.puff(global_position + Vector2(0, -14), 6, 12.0)
		Sfx.play("shell_block")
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
	_pounding = false
	velocity.y = STOMP_BOUNCE
	squash = JUMP_STRETCH
	Fx.shake(2.5, 0.14)
	Sfx.play("thunk")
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
	_pounding = false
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
	["lasso", 2, 10.0, true],
	["dance", 4, 8.0, true],
]

var _sprite: AnimatedSprite2D
var _rope: _Rope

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
	_rope = _Rope.new()
	_rope.z_index = -1 # behind Feebus: the rope leaves from behind his raised wing
	_rope.player = self
	add_child(_rope)
	var sh := _ShellFx.new()
	sh.player = self
	add_child(sh)

func _update_animation() -> void:
	_sprite.flip_h = facing < 0
	var anim := "idle"
	if anim_override != "":
		anim = anim_override
	elif _hurt_lock > 0.0:
		anim = "hurt"
	elif _swing_time > 0.0:
		anim = "attack"
	elif lasso_windup > 0.0 or lasso_reach > 0.0:
		anim = "lasso"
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
	if _pounding:
		squash = Vector2(0.78, 1.25)
	squash = squash.lerp(Vector2.ONE, clampf(SQUASH_RETURN * get_process_delta_time(), 0.0, 1.0))
	_sprite.scale = squash
	_sprite.speed_scale = 2.0 if is_dashing() else 1.0

## The Lasso's rope: a pixel-stepped line from the beak to a loop at the tip,
## sagging a little while it flies.
## The Lasso, drawn like a cowboy's (behind the sprite, so it never crosses his face): during the wind-up the loop spins
## flat over Feebus's head; on the throw the rope arcs out of his raised
## wing to an open hoop (with a knot where it joins), and the hoop pulls
## shut as it reels back. Thin pixel rope with a dark underside.
class _Rope extends Node2D:
	const ROPE := Color("d8b078")
	const ROPE_DARK := Color("4a3020")
	const KNOT := Color("f0d8a8")
	const HAND := Vector2(-2, -33)      # top of the raised wing, behind the head (facing right)
	const SPIN_AT := Vector2(1, -44)    # loop centre over the head
	var player: Player
	var _pts: Array[Vector2] = []
	var _cols: Array[Color] = []

	func _draw() -> void:
		_pts.clear()
		_cols.clear()
		_build()
		for q in _pts: # dark underside first, so it never covers rope
			draw_rect(Rect2(q + Vector2(0, 1), Vector2(1, 1)), ROPE_DARK)
		for i in _pts.size():
			draw_rect(Rect2(_pts[i], Vector2(1, 1)), _cols[i])

	func _build() -> void:
		var f := float(player.facing)
		var hand := Vector2(HAND.x * f, HAND.y)
		if player.twirl:
			# a wide loop spinning flat over his head, rope looping up to it
			var c := Vector2(SPIN_AT.x * f, SPIN_AT.y - 3.0)
			var a := player._twirl_t * TAU * 2.2
			var bob := roundf(sin(a * 2.0) * 0.6)
			_loop(c + Vector2(0, bob), Vector2(13, 4), sin(a) * 0.08)
			var knot := c + Vector2(cos(a) * 13.0, sin(a) * 4.0 + bob)
			_rope(hand, knot, (hand + knot) / 2.0 + Vector2(f * 2.0, -2.0))
			_px(knot, KNOT)
			_px(knot + Vector2(0, 1), KNOT)
			return
		if player.lasso_windup > 0.0:
			var t := 1.0 - player.lasso_windup / Player.LASSO_WINDUP
			var c := Vector2(SPIN_AT.x * f, SPIN_AT.y)
			_loop(c, Vector2(9, 3), 0.0)
			var a := t * TAU * 1.5
			var knot := c + Vector2(cos(a) * 9.0, sin(a) * 3.0)
			_rope(hand, knot, (hand + knot) / 2.0 + Vector2(f * 3.0, 0))
			_px(knot, KNOT)
			return
		var reach := player.lasso_reach
		if reach <= 0.0:
			return
		var out := player._lasso_out
		var k := clampf(reach / 34.0, 0.0, 1.0)
		var r := Vector2(4.0 + 4.0 * k, 6.0 + 4.0 * k) if out else Vector2(3, 4)
		var centre := Vector2(f * (Player.LASSO_HAND + reach), Player.LASSO_Y - 2.0)
		var knot := centre - Vector2(f * r.x, 0)
		var lift := -(8.0 + reach * 0.18) if out else -9.0  # thrown arc, flatter on the way back
		_rope(hand, knot, (hand + knot) / 2.0 + Vector2(0, lift))
		_loop(centre, r, f * 0.25)
		_px(knot, KNOT)
		_px(knot + Vector2(0, 1), KNOT)

	func _rope(a: Vector2, b: Vector2, ctrl: Vector2) -> void:
		var n := int(a.distance_to(b) * 1.5) + 2
		for i in n + 1:
			var t := float(i) / n
			var p := a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t) # quadratic curve
			_px(p, ROPE)

	func _loop(c: Vector2, r: Vector2, tilt: float) -> void:
		var n := int((r.x + r.y) * 6.0) + 8 # dense enough to stay unbroken at any size
		for i in n:
			var a := TAU * i / n
			var p := Vector2(cos(a) * r.x, sin(a) * r.y).rotated(tilt)
			_px(c + p, ROPE)

	func _px(p: Vector2, col: Color) -> void:
		_pts.append(p.round())
		_cols.append(col)

## Cancer's Shell Guard: a ring of pale coral shell plates around Feebus
## while it's up, pulsing, flickering in its last moments.
class _ShellFx extends Node2D:
	const PLATE := Color("f4b8a8")
	const RIM := Color("c0505a")
	var player: Player

	func _process(_delta: float) -> void:
		visible = player.shell > 0.0
		if visible:
			queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		if player.shell < 0.3 and fmod(t, 0.1) < 0.05:
			return
		var c := Vector2(0, -16)
		var r := 19.0 + sin(t * 12.0) * 0.8
		draw_circle(c, r, Color(PLATE, 0.12))
		for i in 10: # plates, each a short thick arc with a dark rim
			var a0 := TAU * i / 10.0 + t * 1.5
			draw_arc(c, r, a0, a0 + TAU / 14.0, 4, Color(PLATE, 0.85), 3.0)
			draw_arc(c, r + 2.0, a0, a0 + TAU / 14.0, 4, Color(RIM, 0.7), 1.0)
