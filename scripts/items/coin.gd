extends Area3D

const ProceduralAssets = preload("res://scripts/core/procedural_assets.gd")

@export var points: int = 10

var _collected: bool = false
var _visual: MeshInstance3D

func _ready() -> void:
	collision_layer = 128
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	var shape := CylinderShape3D.new()
	shape.radius = 0.55
	shape.height = 0.35
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	_visual = ProceduralAssets.cylinder(self, "CoinVisual", 0.45, 0.16, Vector3.ZERO, Color(1.0, 0.78, 0.08), 28)
	_visual.rotation.x = PI * 0.5
	ProceduralAssets.cylinder(self, "CoinCore", 0.22, 0.18, Vector3.ZERO, Color(1.0, 0.96, 0.38), 24).rotation.x = PI * 0.5

func _process(delta: float) -> void:
	rotate_y(delta * 4.5)
	position.y = 0.85 + sin(Time.get_ticks_msec() * 0.004 + position.x) * 0.08

func _on_body_entered(body: Node3D) -> void:
	if _collected or not body.has_method("collect_coin"):
		return
	_collected = true
	body.collect_coin(points)
	SfxPlayer.play_pickup()
	queue_free()

