extends RefCounted
class_name AppStyle

const INK := Color(0.07, 0.08, 0.12)
const CARD := Color(1.0, 0.96, 0.86)
const CARD_BLUE := Color(0.80, 0.93, 1.0)
const RALLY_RED := Color(0.94, 0.12, 0.18)
const TURBO_YELLOW := Color(1.0, 0.78, 0.08)
const SKY_BLUE := Color(0.12, 0.58, 1.0)
const LEAF_GREEN := Color(0.08, 0.72, 0.33)
const CANDY_PINK := Color(0.98, 0.22, 0.54)
const VIOLET := Color(0.48, 0.24, 0.96)

static func panel_style(color: Color = CARD, radius: int = 28, border_color: Color = INK, border_width: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.border_color = border_color
	style.border_width_left = border_width
	style.border_width_right = border_width
	style.border_width_top = border_width
	style.border_width_bottom = border_width
	style.shadow_color = Color(0, 0, 0, 0.18)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 5)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style

static func button_style(color: Color, pressed_color: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style := panel_style(color, 22, Color(1, 1, 1, 0.75), 2)
	if pressed_color != Color.TRANSPARENT:
		style.bg_color = pressed_color
	return style

static func apply_button(button: Button, color: Color = RALLY_RED) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_constant_override("outline_size", 3)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.09, 0.72))
	button.add_theme_stylebox_override("normal", button_style(color))
	button.add_theme_stylebox_override("hover", button_style(color.lightened(0.12)))
	button.add_theme_stylebox_override("pressed", button_style(TURBO_YELLOW))
	button.add_theme_stylebox_override("disabled", button_style(Color(0.48, 0.5, 0.55)))

static func apply_label(label: Label, size: int, color: Color = INK) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.62) if color == INK else Color(0.05, 0.06, 0.09, 0.82))
	label.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.55))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)

static func apply_title(label: Label, size: int, color: Color = RALLY_RED) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.09, 0.34))
	label.add_theme_constant_override("shadow_offset_x", 4)
	label.add_theme_constant_override("shadow_offset_y", 5)

static func make_panel(parent: Node, color: Color = CARD, radius: int = 28) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", panel_style(color, radius))
	parent.add_child(panel)
	return panel

static func track_color(track_id: String) -> Color:
	match track_id:
		"candy_canyon":
			return CANDY_PINK
		"neon_desk":
			return VIOLET
		_:
			return SKY_BLUE

static func alpha(color: Color, value: float) -> Color:
	return Color(color.r, color.g, color.b, value)
