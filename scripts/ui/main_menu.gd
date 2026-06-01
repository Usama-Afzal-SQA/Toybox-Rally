extends Control

const AppStyle = preload("res://scripts/ui/app_style.gd")

var track_value_label: Label
var difficulty_value_label: Label
var preview_panel: PanelContainer
var preview_control: Control
var _preview_time: float = 0.0

func _ready() -> void:
	MusicPlayer.play_menu()
	_build_menu()
	_refresh_selection()

func _process(delta: float) -> void:
	_preview_time += delta
	if preview_control:
		preview_control.queue_redraw()

func _build_menu() -> void:
	anchors_preset = Control.PRESET_FULL_RECT
	var bg := ColorRect.new()
	bg.color = Color(0.78, 0.91, 1.0)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)
	_add_background_shapes()
	_add_center_title()
	var root := HBoxContainer.new()
	root.anchor_left = 0.06
	root.anchor_top = 0.22
	root.anchor_right = 0.94
	root.anchor_bottom = 0.90
	root.add_theme_constant_override("separation", 30)
	add_child(root)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(520, 0)
	left.add_theme_constant_override("separation", 14)
	root.add_child(left)
	left.add_child(_make_button("Start Race", AppStyle.RALLY_RED, func() -> void: GameState.start_race()))
	left.add_child(_make_button("Garage", AppStyle.SKY_BLUE, func() -> void: GameState.go_to_garage()))
	left.add_child(_make_button("Quit", AppStyle.INK, func() -> void: get_tree().quit()))
	var selector := AppStyle.make_panel(left, AppStyle.CARD, 30)
	selector.custom_minimum_size = Vector2(420, 316)
	var selector_box := VBoxContainer.new()
	selector_box.alignment = BoxContainer.ALIGNMENT_CENTER
	selector_box.add_theme_constant_override("separation", 12)
	selector.add_child(selector_box)
	var heading := _make_small_label("Choose Your Challenge", 30)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selector_box.add_child(heading)
	track_value_label = _make_small_label("", 24)
	difficulty_value_label = _make_small_label("", 24)
	selector_box.add_child(_make_selector("Track Color", track_value_label, func() -> void: GameState.cycle_track(-1), func() -> void: GameState.cycle_track(1)))
	selector_box.add_child(_make_selector("Difficulty", difficulty_value_label, func() -> void: GameState.cycle_difficulty(-1), func() -> void: GameState.cycle_difficulty(1)))
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	root.add_child(right)
	preview_panel = AppStyle.make_panel(right, AppStyle.CARD_BLUE, 34)
	preview_panel.custom_minimum_size = Vector2(520, 420)
	preview_control = Control.new()
	preview_control.custom_minimum_size = Vector2(500, 390)
	preview_control.draw.connect(_draw_preview.bind(preview_control))
	preview_panel.add_child(preview_control)

func _add_background_shapes() -> void:
	for i: int in range(14):
		var chip := ColorRect.new()
		chip.color = AppStyle.alpha([AppStyle.RALLY_RED, AppStyle.TURBO_YELLOW, AppStyle.SKY_BLUE, AppStyle.LEAF_GREEN][i % 4], 0.82)
		chip.size = Vector2(86 + (i % 3) * 22, 54 + (i % 2) * 20)
		chip.position = Vector2(38 + i * 96, 536 + sin(float(i)) * 36)
		chip.rotation = -0.28 + float(i % 5) * 0.12
		add_child(chip)

func _add_center_title() -> void:
	var title := Label.new()
	title.text = "Toybox Rally"
	title.anchor_left = 0.23
	title.anchor_top = 0.045
	title.anchor_right = 0.77
	title.anchor_bottom = 0.18
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	AppStyle.apply_title(title, 64, AppStyle.RALLY_RED)
	add_child(title)

func _make_button(text: String, color: Color, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(390, 62)
	AppStyle.apply_button(button, color)
	button.pressed.connect(callback)
	return button

func _make_selector(title: String, value_label: Label, left_callback: Callable, right_callback: Callable) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.alignment = BoxContainer.ALIGNMENT_CENTER
	group.custom_minimum_size = Vector2(360, 98)
	group.add_theme_constant_override("separation", 6)
	var title_label := _make_small_label(title, 22)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	group.add_child(title_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var left := _make_button("<", AppStyle.SKY_BLUE, func() -> void:
		left_callback.call()
		_refresh_selection()
	)
	left.custom_minimum_size = Vector2(62, 48)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.custom_minimum_size = Vector2(190, 48)
	var right := _make_button(">", AppStyle.SKY_BLUE, func() -> void:
		right_callback.call()
		_refresh_selection()
	)
	right.custom_minimum_size = Vector2(62, 48)
	row.add_child(left)
	row.add_child(value_label)
	row.add_child(right)
	group.add_child(row)
	return group

func _make_small_label(text: String, size_px: int = 24) -> Label:
	var label := Label.new()
	label.text = text
	AppStyle.apply_label(label, size_px)
	return label

func _refresh_selection() -> void:
	if track_value_label == null:
		return
	var track := GameState.get_selected_track()
	var difficulty := GameState.get_difficulty_config()
	track_value_label.text = GameState.get_track_color_name()
	difficulty_value_label.text = difficulty.name
	if preview_panel:
		preview_panel.add_theme_stylebox_override("panel", AppStyle.panel_style(track.preview_color.lightened(0.5), 34))
	if preview_control:
		preview_control.queue_redraw()

func _draw_preview(preview: Control) -> void:
	var size := preview.size
	var track := GameState.get_selected_track()
	var color := AppStyle.track_color(track.track_id)
	preview.draw_rect(Rect2(Vector2.ZERO, size), color.lightened(0.54))
	for i: int in range(11):
		var x := fmod(_preview_time * 46.0 + float(i) * 76.0, size.x + 80.0) - 40.0
		var y := 265.0 + sin(_preview_time * 1.5 + float(i)) * 38.0
		preview.draw_circle(Vector2(x, y), 18.0 + float(i % 3) * 5.0, AppStyle.alpha([AppStyle.RALLY_RED, AppStyle.TURBO_YELLOW, AppStyle.SKY_BLUE, AppStyle.LEAF_GREEN][i % 4], 0.55))
	var road := PackedVector2Array([
		Vector2(28, 302), Vector2(92, 238), Vector2(172, 264), Vector2(250, 190),
		Vector2(342, 212), Vector2(464, 148)
	])
	preview.draw_polyline(road, Color(0.96, 0.78, 0.42), 52.0, true)
	preview.draw_polyline(road, Color.WHITE, 6.0, true)
	for i: int in range(6):
		var coin_pos := road[min(i, road.size() - 1)] + Vector2(18, -28 + sin(_preview_time * 3.0 + float(i)) * 8.0)
		preview.draw_circle(coin_pos, 11.0, AppStyle.TURBO_YELLOW)
	var kart_t := fmod(_preview_time * 0.22, 1.0)
	var kart_pos := road[0].lerp(road[road.size() - 1], kart_t)
	preview.draw_rect(Rect2(kart_pos - Vector2(34, 18), Vector2(68, 32)), AppStyle.RALLY_RED)
	preview.draw_circle(kart_pos + Vector2(-20, 20), 11, AppStyle.INK)
	preview.draw_circle(kart_pos + Vector2(22, 20), 11, AppStyle.INK)
	preview.draw_circle(kart_pos + Vector2(0, -22), 13, AppStyle.TURBO_YELLOW)
