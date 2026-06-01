extends Resource
class_name RacerResource

@export var display_name: String = "Pranksy"
@export var palette_primary: Color = Color(0.65, 0.34, 0.19)
@export var palette_secondary: Color = Color(0.88, 0.68, 0.55)
@export var portrait_icon: Texture2D
@export var head_sprite_sheet: Texture2D
@export var head_frame_size: Vector2i = Vector2i(512, 512)
@export var head_scale: float = 1.0
@export var head_offset: Vector3 = Vector3.ZERO
@export var animation_mood: String = "cheerful"
@export var default_kart: String = "res://resources/karts/button_buggy.tres"
