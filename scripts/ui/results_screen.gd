extends Control

const AppStyle = preload("res://scripts/ui/app_style.gd")

func _ready() -> void:
	MusicPlayer.play_menu()
	_build_results()

func _build_results() -> void:
	anchors_preset = Control.PRESET_FULL_RECT
	var bg := ColorRect.new()
	bg.color = Color(0.78, 0.91, 1.0)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)
	for i: int in range(10):
		var stripe := ColorRect.new()
		stripe.color = AppStyle.alpha([AppStyle.RALLY_RED, AppStyle.TURBO_YELLOW, AppStyle.SKY_BLUE, AppStyle.LEAF_GREEN][i % 4], 0.65)
		stripe.position = Vector2(-40 + i * 145, 580 + sin(float(i)) * 20)
		stripe.size = Vector2(112, 52)
		stripe.rotation = -0.18 + float(i % 3) * 0.14
		add_child(stripe)
	var panel := AppStyle.make_panel(self, Color(1, 0.96, 0.86, 0.96), 34)
	panel.anchor_left = 0.24
	panel.anchor_top = 0.10
	panel.anchor_right = 0.76
	panel.anchor_bottom = 0.90
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var results: Dictionary = GameState.last_results
	var title := Label.new()
	title.text = "Game Over" if bool(results.get("game_over", false)) else "Race Results"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	AppStyle.apply_label(title, 52)
	box.add_child(title)
	if bool(results.get("game_over", false)):
		var reason := Label.new()
		reason.text = "%s\nCoins %d" % [str(results.get("reason", "Race ended.")), int(results.get("score", 0))]
		reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		AppStyle.apply_label(reason, 26)
		box.add_child(reason)
	else:
		var rows: Array = results.get("rows", [])
		for row: Dictionary in rows:
			var line := Label.new()
			var marker := "  YOU" if bool(row.get("is_player", false)) else ""
			line.text = "%d. %s  %.2fs%s" % [int(row.get("rank", 0)), str(row.get("name", "Racer")), float(row.get("time", 0.0)), marker]
			AppStyle.apply_label(line, 24)
			box.add_child(line)
	var best := Label.new()
	best.text = "Best Lap: %s   Best Race: %s" % [_format_time(SaveManager.best_lap_time), _format_time(SaveManager.best_race_time)]
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	AppStyle.apply_label(best, 20)
	box.add_child(best)
	box.add_child(_make_button("Restart Race", AppStyle.RALLY_RED, func() -> void: GameState.start_race()))
	box.add_child(_make_button("Garage", AppStyle.SKY_BLUE, func() -> void: GameState.go_to_garage()))
	box.add_child(_make_button("Main Menu", AppStyle.INK, func() -> void: GameState.go_to_menu()))

func _make_button(text: String, color: Color, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(280, 54)
	AppStyle.apply_button(button, color)
	button.pressed.connect(callback)
	return button

func _format_time(value: float) -> String:
	if value <= 0.0:
		return "--"
	return "%.2fs" % value
