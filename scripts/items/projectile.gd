extends Area3D
class_name KartProjectile

const ProceduralAssets = preload("res://scripts/core/procedural_assets.gd")

var owner_kart: Node3D
var direction: Vector3 = Vector3.FORWARD
var speed: float = 34.0
var lifetime: float = 2.8
var _age: float = 0.0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	var shape := SphereShape3D.new()
	shape.radius = 0.36
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	ProceduralAssets.cylinder(self, "CrayonBody", 0.22, 0.9, Vector3.ZERO, Color(0.96, 0.2, 0.55), 16).rotation.x = PI * 0.5
	ProceduralAssets.sphere(self, "CrayonTip", 0.25, Vector3(0, 0, -0.48), Color(1.0, 0.85, 0.22))

func launch(from_kart: Node3D, forward: Vector3) -> void:
	owner_kart = from_kart
	direction = forward.normalized()
	look_at(global_position + direction, Vector3.UP)

func _physics_process(delta: float) -> void:
	_age += delta
	global_position += direction * speed * delta
	rotate_z(delta * 10.0)
	if _age >= lifetime:
		queue_free()

func _on_body_entered(body: Node3D) -> void:
	if body == owner_kart:
		return
	if body.has_method("receive_hit"):
		var force := direction * 2.0
		body.receive_hit(force)
		queue_free()
