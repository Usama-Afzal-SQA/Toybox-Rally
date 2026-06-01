extends Resource
class_name ItemResource

@export var item_id: String = "zip_burst"
@export var display_name: String = "Zip Burst"
@export var icon_color: Color = Color(1.0, 0.78, 0.15)
@export_range(0.0, 1.0, 0.01) var pickup_weight: float = 0.33
@export var cooldown: float = 0.5
@export var effect_scene: String = ""
@export var ai_use_min_position: int = 1
@export var ai_use_max_position: int = 5

