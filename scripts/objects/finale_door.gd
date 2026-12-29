class_name FinaleDoor
extends Door
## The Concert Stage's exit. A drum kit stands on a riser beside it; opening
## the door starts the finale: spotlights find Feebus, he dances, hops onto
## the drum stool and plays a short solo (Sfx "drum_solo", 150 bpm sixteenths,
## the same grid as tools/music/sfx.py SOLO), ends on a crash to a cheering
## crowd, then the door takes him back to the Nest.

const KIT := preload("res://assets/stage/drumkit.png")
const DRUMMER := preload("res://assets/sprites/feebus_drums.png")
const KIT_X := -84.0            # kit centre, relative to the door
const DRUMMER_AT := Vector2(16, -14) # drummer cell top-left, relative to the kit's
const DANCE := 1.6
const HOP := 0.45
const COUNT_IN := 0.3
const STEP := 0.1               # one sixteenth at 150 bpm
const SOLO_STEPS := 48          # three bars, then the crash
const CRASH_HOLD := 2.0

var _played := false
var _kit: Sprite2D
var _drummer: Sprite2D
var _show: _Show
var _solo_t := -1.0             # seconds into the solo, -1 when not drumming

func _ready() -> void:
	super()
	var kit_tl := Vector2(KIT_X - KIT.get_width() / 2.0, -KIT.get_height()).round()
	_drummer = Sprite2D.new()
	_drummer.texture = DRUMMER
	_drummer.centered = false
	_drummer.region_enabled = true
	_drummer.region_rect = Rect2(0, 0, 40, 40)
	_drummer.position = kit_tl + DRUMMER_AT
	_drummer.visible = false
	_drummer.z_index = 1
	add_child(_drummer)
	_kit = Sprite2D.new()
	_kit.texture = KIT
	_kit.centered = false
	_kit.position = kit_tl
	_kit.z_index = 2
	add_child(_kit)
	_show = _Show.new()
	_show.kit_tl = kit_tl
	_show.z_index = 6
	add_child(_show)

func interact(player: Player) -> void:
	if _played:
		return
	_played = true
	_perform(player)

func _perform(player: Player) -> void:
	var tree := get_tree()
	var stood_at := player.global_position
	player.cutscene = true
	player.velocity = Vector2.ZERO
	player.facing = -1
	Music.stop()
	_show.on = true
	_show.target = player.global_position - global_position
	player.anim_override = "dance"
	await tree.create_timer(DANCE).timeout
	# hop onto the stool
	player.anim_override = "jump"
	var seat := global_position + _drummer.position + Vector2(20, 30)
	var tw := create_tween()
	tw.tween_property(player, "global_position:x", seat.x, HOP)
	tw.parallel().tween_property(player, "global_position:y", seat.y - 30.0, HOP / 2.0).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(player, "global_position:y", seat.y, HOP / 2.0).set_ease(Tween.EASE_IN)
	await tw.finished
	player.visible = false
	_drummer.visible = true
	_show.target = _drummer.position + Vector2(20, 20)
	_set_frame(2) # sticks up: count-in
	await tree.create_timer(COUNT_IN).timeout
	Sfx.play("drum_solo")
	_solo_t = 0.0
	await tree.create_timer(SOLO_STEPS * STEP).timeout
	_solo_t = -1.0
	_set_frame(3)
	_show.crash()
	Sfx.play("cheer")
	var hud := tree.current_scene.get_node_or_null("HUD")
	if hud and hud.has_method("toast"):
		hud.call("toast", "ENCORE!", "The crowd goes wild")
	await tree.create_timer(CRASH_HOLD).timeout
	player.visible = true
	player.anim_override = ""
	player.global_position = stood_at # back by the door, off the stool
	player.facing = 1
	await LevelClear.celebrate(player, "Concert Stage")
	GameState.go_to(target_scene, target_entry)

func _set_frame(f: int) -> void:
	_drummer.region_rect = Rect2(f * 40, 0, 40, 40)

func _process(delta: float) -> void:
	if _solo_t < 0.0:
		return
	_solo_t += delta
	var step := int(_solo_t / STEP)
	_set_frame(step % 2)
	# the kit jumps a pixel on each downbeat
	_kit.position.y = -KIT.get_height() - (1.0 if step % 4 == 0 else 0.0)

## Spotlights, cymbal flash and confetti, drawn over the stage.
class _Show extends Node2D:
	# The stage's constructivist palette: cream, rust and teal light, paper confetti.
	const BEAMS := [Color(0.85, 0.78, 0.63, 0.18), Color(0.69, 0.28, 0.18, 0.18), Color(0.35, 0.54, 0.54, 0.18)]
	const CONFETTI := [Color("d8c8a0"), Color("b0482e"), Color("c89a4a"), Color("5a8a8a")]
	var on := false
	var target := Vector2.ZERO
	var kit_tl := Vector2.ZERO
	var _t := 0.0
	var _flash := 0.0
	var _bits: Array = [] # [pos, vel, colour index]

	func crash() -> void:
		_flash = 1.0
		for i in 60:
			var v := Vector2(randf_range(-90, 90), randf_range(-220, -80))
			_bits.append([kit_tl + Vector2(36, -10), v, i % 4])

	func _process(delta: float) -> void:
		_t += delta
		_flash = maxf(_flash - delta * 2.0, 0.0)
		for b in _bits:
			b[1] += Vector2(0, 260) * delta
			b[0] += (b[1] as Vector2) * delta
		_bits = _bits.filter(func(b: Array) -> bool: return (b[0] as Vector2).y < 40.0)
		queue_redraw()

	func _draw() -> void:
		if on:
			for i in BEAMS.size():
				var top := target + Vector2(-120.0 + i * 120.0 + sin(_t * 1.3 + i) * 30.0, -260.0)
				var base := target + Vector2(sin(_t * 2.0 + i * 2.0) * 6.0, 0)
				draw_colored_polygon(PackedVector2Array([top + Vector2(-4, 0), top + Vector2(4, 0),
					base + Vector2(16, 0), base + Vector2(-16, 0)]), BEAMS[i] as Color)
		if _flash > 0.0:
			draw_circle(kit_tl + Vector2(62, 5), 6.0 + 18.0 * (1.0 - _flash), Color(1, 0.95, 0.7, _flash))
		for b in _bits:
			draw_rect(Rect2((b[0] as Vector2).round(), Vector2(2, 2)), CONFETTI[int(b[2])] as Color)
