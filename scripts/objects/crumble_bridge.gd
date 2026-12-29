class_name CrumbleBridge
extends StaticBody2D
## A lashed bone bridge (Root Catacombs) that gives way under Feebus:
## it shakes for SHAKE seconds after he lands on it, then drops away, and
## is rebuilt RESPAWN seconds later. Keep moving across.

const SHAKE := 0.45
const RESPAWN := 3.0
const FALL := 0.5

var size := Vector2(48, 12)
var art: Texture2D
var _sprite: Sprite2D
var _shape: CollisionShape2D
var _sensor: Area2D
var _t := -1.0     # >= 0 while shaking
var _gone := -1.0  # >= 0 while fallen

func _ready() -> void:
	add_to_group("crumble")
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = size / 2.0
	add_child(_shape)
	_sprite = Sprite2D.new()
	_sprite.texture = art
	_sprite.centered = false
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(Vector2.ZERO, size)
	_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(_sprite)
	# A thin strip on top senses Feebus standing on it.
	_sensor = Area2D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 2
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(size.x - 4.0, 4.0)
	s.shape = r
	s.position = Vector2(size.x / 2.0, -2.0)
	_sensor.add_child(s)
	add_child(_sensor)

func is_solid() -> bool:
	return _gone < 0.0

func _physics_process(delta: float) -> void:
	if _gone >= 0.0:
		_gone += delta
		_sprite.position.y = minf(_gone, FALL) * 160.0 * _gone
		_sprite.modulate.a = maxf(0.0, 1.0 - _gone / FALL)
		if _gone >= RESPAWN:
			_gone = -1.0
			_shape.set_deferred("disabled", false)
			_sprite.position = Vector2.ZERO
			_sprite.modulate.a = 1.0
		return
	if _t < 0.0:
		for b in _sensor.get_overlapping_bodies():
			if b is Player and (b as Player).is_on_floor():
				_t = 0.0
				Sfx.play("bone_crack")
				break
		return
	_t += delta
	_sprite.position.x = roundf(sin(_t * 60.0) * 1.0)
	if _t >= SHAKE:
		_t = -1.0
		_gone = 0.0
		_sprite.position.x = 0.0
		_shape.set_deferred("disabled", true)
