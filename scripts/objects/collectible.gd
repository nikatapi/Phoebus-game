class_name Collectible
extends Area2D
## A pickup: "cartridge", "cd", "controller", or "zodiac" (sign shrine).
## Already-collected items do not respawn.

const SHEETS := {
	"cartridge": [preload("res://assets/sprites/cartridge.png"), Vector2i(20, 16), 4, 5.0],
	"cd": [preload("res://assets/sprites/cd.png"), Vector2i(16, 16), 4, 8.0],
	"controller": [preload("res://assets/sprites/controller.png"), Vector2i(20, 16), 4, 5.0],
}

@export_enum("cartridge", "cd", "controller", "zodiac") var kind := "cartridge"
@export var item_id := ""

var _t := 0.0
var _base_y := 0.0
var _reeling := false

func _ready() -> void:
	add_to_group("collectible")
	if GameState.has_item(kind, item_id):
		queue_free()
		return
	_base_y = position.y
	# Only the player (physics layer 2) can pick things up.
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 10.0
	shape.shape = circle
	add_child(shape)
	if SHEETS.has(kind):
		var d: Array = SHEETS[kind]
		add_child(Sheets.sprite(d[0], d[1], [["spin", d[2], d[3], true]], false))
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_t += delta
	if not _reeling:
		position.y = _base_y + sin(_t * 3.0) * 2.0 # gentle bob
	queue_redraw() # glow and twinkle

## The Lasso snagged it: fly to Feebus and get collected on arrival.
func reel_in(player: Node2D) -> void:
	if _reeling:
		return
	_reeling = true
	var tw := create_tween()
	tw.tween_property(self, "global_position", player.global_position + Vector2(0, -14), 0.18) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_reeled.bind(player))

func _reeled(player: Node2D) -> void:
	if is_instance_valid(player) and monitoring:
		_on_body_entered(player)

const POP_TEXT := {"cartridge": "CARTRIDGE!", "cd": "+1 CD", "controller": "CONTROLLER!", "zodiac": "NEW POWER!"}

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	set_deferred("monitoring", false)
	var pop := PickupPop.new()
	pop.text = POP_TEXT.get(kind, "+1")
	pop.position = position
	get_parent().add_child(pop)
	Fx.confetti(global_position, 10 if kind == "cd" else 20,
		[Color("ffdc5a"), Color("fff2b0"), Color("ffffff"), Color("ff9a5a")])
	Sfx.play("pickup_" + kind)
	GameState.collect(kind, item_id)
	queue_free()

const GLOW := Color(1.0, 0.92, 0.55)
const TWINKLE_EVERY := 1.7

func _draw() -> void:
	if kind != "zodiac":
		# Soft pulsing glow behind the sprite, and a twinkle now and then.
		var g := 0.5 + 0.5 * sin(_t * 3.0)
		draw_circle(Vector2.ZERO, 13.0, Color(GLOW, 0.08 + 0.06 * g))
		draw_circle(Vector2.ZERO, 9.0, Color(GLOW, 0.10 + 0.08 * g))
		var ph := fmod(_t + get_instance_id() % 7 * 0.23, TWINKLE_EVERY)
		if ph < 0.35:
			var s := sin(ph / 0.35 * PI) * 4.0
			var at := Vector2(7, -7)
			draw_line(at - Vector2(s, 0), at + Vector2(s, 0), Color.WHITE, 1.0)
			draw_line(at - Vector2(0, s), at + Vector2(0, s), Color.WHITE, 1.0)
		return
	var glow := 0.6 + 0.4 * sin(_t * 4.0)
	draw_circle(Vector2.ZERO, 11.0, Color(1.0, 0.55, 0.1, 0.35 * glow))
	draw_circle(Vector2.ZERO, 7.0, Color("ff9f1c"))
	draw_string(ThemeDB.fallback_font, Vector2(-4, 4), item_id.substr(0, 1).to_upper(),
		HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color.WHITE)
