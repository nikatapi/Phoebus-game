class_name PlaneZone
extends Node2D
## While Feebus is between x0 and x1, drops a FallingPlane every `interval`
## seconds (+-20%), aimed a little ahead of where he's going. The impact
## point is the first surface below the sky, so a truss overhead shields
## him. Nothing drops over a pit.

const LEAD := 0.8        # seconds of his current run to aim ahead
const SPREAD := 36.0
const FIRST_DELAY := 0.4

var x0 := 0.0
var x1 := 0.0
var interval := 1.5
var _timer := FIRST_DELAY

func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null or bool(p.get("cutscene")):
		return
	var px := p.global_position.x
	if px < x0 - 60.0 or px > x1:
		_timer = minf(_timer, FIRST_DELAY)
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = interval * randf_range(0.8, 1.2)
	var vx: float = (p.get("velocity") as Vector2).x
	var x := clampf(px + vx * LEAD + randf_range(-SPREAD, SPREAD), x0, x1)
	var from := Vector2(x, p.global_position.y - 400.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 700), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var plane := FallingPlane.new()
	plane.dir = 1 if randf() < 0.5 else -1
	get_parent().add_child(plane)
	plane.global_position = hit["position"]
