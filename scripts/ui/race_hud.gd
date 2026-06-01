extends CanvasLayer
class_name RaceHUD

const AppStyle = preload("res://scripts/ui/app_style.gd")
const TouchControlsScript = preload("res://scripts/ui/touch_controls.gd")

var lap_label: Label
var rank_label: Label
var timer_label: Label
var speed_label: Label
var score_label: Label
var countdown_label: Label
var hint_label: Label
var game_over_label: Label
var pause_panel: PanelContainer
var _hint_time: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud()
	add_child(TouchControlsScript.new())

func _process(delta: float) -> void:
	if _hint_time > 0.0:
		_hint_time -= delta
		if _hint_time <= 0.0:
			hint_label.text = ""
	if countdown_label.text != "":
		var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.012) * 0.06
		countdown_label.scale = Vector2(pulse, pulse)
	if game_over_label.visible and game_over_label.text != "":
		var over_pulse := 1.0 + sin(Time.get_ticks_msec() * 0.01) * 0.055
		game_over_label.scale = Vector2(over_pulse, over_pulse)

func _build_hud() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.anchors_preset = Control.PRESET_FULL_RECT
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var top_left := AppStyle.make_panel(root, Color(1, 0.96, 0.86, 0.78), 24)
	top_left.position = Vector2(18, 18)
	top_left.size = Vector2(252, 152)
	_add_chip(root, Vector2(18, 18), AppStyle.RALLY_RED)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	top_left.add_child(info)
	lap_label = _make_label(info, "Lap 1/3", 25)
	rank_label = _make_label(info, "1st", 34)
	timer_label = _make_label(info, "00:00.00", 22)
	speed_label = _make_label(info, "Speed 0", 22)
	var top_right := AppStyle.make_panel(root, Color(1, 0.96, 0.86, 0.78), 24)
	top_right.position = Vector2(924, 24)
	top_right.size = Vector2(242, 58)
	_add_chip(root, Vector2(924, 24), AppStyle.TURBO_YELLOW)
	var score_box := VBoxContainer.new()
	score_box.add_theme_constant_override("separation", 0)
	top_right.add_child(score_box)
	score_label = _make_label(score_box, "Coins 0", 25)
	hint_label = _make_overlay_label(root, "", Vector2(440, 92), 28)
	hint_label.size = Vector2(420, 44)
	countdown_label = _make_overlay_label(root, "3", Vector2.ZERO, 104)
	countdown_label.anchors_preset = Control.PRESET_FULL_RECT
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown_label.pivot_offset = Vector2(640, 360)
	game_over_label = _make_overlay_label(root, "", Vector2.ZERO, 72)
	game_over_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	game_over_label.offset_left = 0
	game_over_label.offset_top = 0
	game_over_label.offset_right = 0
	game_over_label.offset_bottom = 0
	game_over_label.pivot_offset = Vector2(640, 360)
	game_over_label.visible = false
	_build_pause_panel(root)

func _add_chip(parent: Control, pos: Vector2, color: Color) -> void:
	var chip := ColorRect.new()
	chip.color = color
	chip.position = pos + Vector2(12, -7)
	chip.size = Vector2(42, 10)
	chip.rotation = -0.08
	parent.add_child(chip)

func _make_label(parent: Control, text: String, size_px: int) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(202 if text.begins_with("Coins") else 210, 28)
	if text.begins_with("Coins"):
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	AppStyle.apply_label(label, size_px)
	parent.add_child(label)
	return label

func _make_overlay_label(parent: Control, text: String, pos: Vector2, size_px: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = Vector2(420, 52)
	AppStyle.apply_label(label, size_px, Color.WHITE)
	label.add_theme_color_override("font_shadow_color", AppStyle.INK)
	label.add_theme_constant_override("shadow_offset_x", 4)
	label.add_theme_constant_override("shadow_offset_y", 4)
	parent.add_child(label)
	return label

func _build_pause_panel(parent: Control) -> void:
	pause_panel = AppStyle.make_panel(parent, Color(1, 0.96, 0.86, 0.96), 34)
	pause_panel.visible = false
	pause_panel.anchor_left = 0.34
	pause_panel.anchor_top = 0.22
	pause_panel.anchor_right = 0.66
	pause_panel.anchor_bottom = 0.72
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	pause_panel.add_child(box)
	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	AppStyle.apply_label(title, 42)
	box.add_child(title)
	box.add_child(_pause_button("Resume", AppStyle.SKY_BLUE, toggle_pause))
	box.add_child(_pause_button("Restart", AppStyle.RALLY_RED, func() -> void:
		get_tree().paused = false
		GameState.start_race()
	))
	box.add_child(_pause_button("Main Menu", AppStyle.INK, func() -> void:
		get_tree().paused = false
		GameState.go_to_menu()
	))

func _pause_button(text: String, color: Color, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(260, 54)
	AppStyle.apply_button(button, color)
	button.pressed.connect(callback)
	return button

func set_countdown(value: String) -> void:
	countdown_label.text = value
	countdown_label.visible = value != ""
	countdown_label.scale = Vector2.ONE

func set_lap(current: int, total: int) -> void:
	lap_label.text = "Lap %d/%d" % [current, total]

func set_timer(seconds: float) -> void:
	var minutes := int(seconds) / 60
	var secs := fmod(seconds, 60.0)
	timer_label.text = "%02d:%05.2f" % [minutes, secs]

func set_speed(speed: float) -> void:
	speed_label.text = "Speed %03d" % int(maxf(speed, 0.0) * 4.0)

func set_score(points: int) -> void:
	score_label.text = "Coins %d" % points

func update_standings(standings: Array) -> void:
	for i: int in standings.size():
		var kart: Node = standings[i]
		if kart and kart.is_player:
			rank_label.text = _ordinal(i + 1)
			break

func show_item_pickup(item: Resource) -> void:
	show_hint("%s ready" % item.display_name)

func clear_item() -> void:
	pass

func show_hint(text: String) -> void:
	hint_label.text = text
	_hint_time = 1.3

func show_game_over() -> void:
	game_over_label.text = "Track Out"
	game_over_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_over_label.offset_left = 0
	game_over_label.offset_top = 0
	game_over_label.offset_right = 0
	game_over_label.offset_bottom = 0
	game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	game_over_label.scale = Vector2.ONE
	game_over_label.visible = true

func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	pause_panel.visible = get_tree().paused

func _ordinal(value: int) -> String:
	if value == 1:
		return "1st"
	if value == 2:
		return "2nd"
	if value == 3:
		return "3rd"
	return "%dth" % value
