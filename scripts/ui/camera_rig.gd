extends Node3D
class_name CameraRig

var target: Node3D
var camera: Camera3D
var base_fov: float = 63.0
var boost_fov: float = 71.0
var shake_time: float = 0.0

func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "RaceCamera"
	camera.current = true
	camera.fov = base_fov
	add_child(camera)

func _process(delta: float) -> void:
	if target == null:
		return
	var forward := -target.global_transform.basis.z
	var desired := target.global_position - forward * 6.7 + Vector3.UP * 3.55
	global_position = global_position.lerp(desired, 1.0 - pow(0.002, delta))
	var look_target := target.global_position + forward * 3.65 + Vector3.UP * 1.15
	look_at(look_target, Vector3.UP)
	if target.hit_stun_time > 0.0:
		shake_time = maxf(shake_time, 0.16)
	if shake_time > 0.0:
		shake_time -= delta
		camera.position = Vector3(randf_range(-0.08, 0.08), randf_range(-0.05, 0.05), 0)
	else:
		camera.position = camera.position.lerp(Vector3.ZERO, 0.3)
	camera.fov = lerpf(camera.fov, boost_fov if target.boost_time > 0.0 else base_fov, 0.12)
