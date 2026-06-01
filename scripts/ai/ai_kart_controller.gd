extends "res://scripts/vehicle/kart_controller.gd"
class_name AIKartController

var path_points: Array[Vector3] = []
var target_index: int = 0
var lane_offset: float = 0.0
var item_use_timer: float = 1.5
var base_item_delay: float = 2.8
var mistake_rate: float = 0.18
var mistake_strength: float = 0.34
var steering_gain: float = 2.0
var stuck_timer: float = 0.0
var mistake_timer: float = 0.0
var mistake_steer: float = 0.0
var last_position: Vector3 = Vector3.ZERO

func setup_ai(points: Array[Vector3], offset: float, index: int, difficulty: Dictionary = {}) -> void:
	is_player = false
	path_points = points
	var line_width := float(difficulty.get("line_width", 1.0))
	lane_offset = offset * line_width
	target_index = index % max(points.size(), 1)
	base_item_delay = float(difficulty.get("item_delay", 2.8))
	mistake_rate = float(difficulty.get("mistake_rate", 0.18))
	mistake_strength = float(difficulty.get("mistake_strength", 0.34))
	steering_gain = lerpf(2.35, 1.42, clampf(mistake_rate, 0.0, 0.5) * 2.0)
	hit_recovery_multiplier = float(difficulty.get("recovery", 1.0))
	bump_push_scale = 1.18 * hit_recovery_multiplier
	bump_speed_keep = clampf(0.78 - (hit_recovery_multiplier - 1.0) * 0.12, 0.56, 0.84)
	item_use_timer = randf_range(base_item_delay * 0.7, base_item_delay * 1.25)
	last_position = position

func update_control_state(delta: float) -> void:
	if path_points.is_empty():
		_control_steer = 0.0
		_control_drift = false
		_control_item = false
		return
	var target := _get_lane_target()
	var flat_to_target := target - global_position
	flat_to_target.y = 0.0
	if flat_to_target.length() < 6.0:
		target_index = (target_index + 1) % path_points.size()
		target = _get_lane_target()
		flat_to_target = target - global_position
		flat_to_target.y = 0.0
	var local_dir := global_transform.basis.inverse() * flat_to_target.normalized()
	_update_mistake(delta)
	_control_steer = clampf(local_dir.x * steering_gain + mistake_steer, -1.0, 1.0)
	if mistake_timer > 0.0 and randf() < mistake_rate * delta * 0.32:
		speed *= 0.82
	_control_drift = absf(_control_steer) > 0.62 and speed > 10.0
	item_use_timer -= delta
	_control_item = item_resource != null and item_use_timer <= 0.0
	if _control_item:
		item_use_timer = randf_range(base_item_delay * 0.75, base_item_delay * 1.45)
	_update_stuck_recovery(delta)

func _update_mistake(delta: float) -> void:
	mistake_timer = maxf(mistake_timer - delta, 0.0)
	if mistake_timer <= 0.0:
		mistake_steer = 0.0
		if randf() < mistake_rate * delta:
			mistake_timer = randf_range(0.28, 0.85)
			mistake_steer = randf_range(-mistake_strength, mistake_strength)

func _get_lane_target() -> Vector3:
	var current := path_points[target_index]
	var next := path_points[(target_index + 1) % path_points.size()]
	var tangent := (next - current).normalized()
	var right := tangent.cross(Vector3.UP).normalized()
	return current + right * lane_offset

func _update_stuck_recovery(delta: float) -> void:
	if global_position.distance_to(last_position) < 0.12 and can_drive:
		stuck_timer += delta
	else:
		stuck_timer = 0.0
	last_position = global_position
	if stuck_timer > 2.0:
		respawn()
		stuck_timer = 0.0
