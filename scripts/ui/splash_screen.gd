extends Control

const AppStyle = preload("res://scripts/ui/app_style.gd")

var _time: float = 0.0
var _finished: bool = false

func _ready() -> void:
	MusicPlayer.stop()
	set_process_input(true)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event is InputEventScreenTouch or event is InputEventMouseButton:
		_go_next()

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.17, 0.31))
	var colors: Array[Color] = [AppStyle.RALLY_RED, AppStyle.TURBO_YELLOW, AppStyle.SKY_BLUE, AppStyle.LEAF_GREEN]
	for i: int in range(8):
		var t := fmod(_time * 0.35 + float(i) * 0.13, 1.0)
		var color: Color = colors[i % colors.size()]
		draw_circle(Vector2(size.x * t, size.y * (0.18 + float(i % 5) * 0.15)), 38.0 + float(i % 3) * 14.0, AppStyle.alpha(color.darkened(0.1), 0.42))
	var road_y := size.y * 0.68
	draw_rect(Rect2(Vector2(0, road_y), Vector2(size.x, size.y - road_y)), Color(0.18, 0.18, 0.21))
	for i: int in range(18):
		var x := fmod(float(i) * 130.0 - _time * 260.0, size.x + 160.0) - 80.0
		draw_rect(Rect2(Vector2(x, road_y + 54.0), Vector2(58.0, 10.0)), AppStyle.TURBO_YELLOW)
	var kart_x := size.x * 0.16 + sin(_time * 2.3) * 18.0
	var kart_y := road_y - 78.0 + sin(_time * 9.0) * 4.0
	_draw_kart(Vector2(kart_x, kart_y), 1.35)
	var title_pos := Vector2(size.x * 0.5, size.y * 0.25)
	draw_string(ThemeDB.fallback_font, title_pos - Vector2(250, 0), "Toybox Rally", HORIZONTAL_ALIGNMENT_CENTER, 500, 72, Color.WHITE)
	draw_string(ThemeDB.fallback_font, title_pos + Vector2(-160, 62), "Swipe. Boost. Collect.", HORIZONTAL_ALIGNMENT_CENTER, 320, 24, AppStyle.TURBO_YELLOW)
	var prompt_alpha := 0.62 + sin(_time * 4.0) * 0.26
	draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 220.0, size.y * 0.52), "Tap to Start Racing", HORIZONTAL_ALIGNMENT_CENTER, 440, 34, Color(1, 1, 1, prompt_alpha))
	draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 250.0, size.y * 0.58), "Jump into the toybox and chase the coins.", HORIZONTAL_ALIGNMENT_CENTER, 500, 22, AppStyle.alpha(AppStyle.TURBO_YELLOW, prompt_alpha))

func _draw_kart(origin: Vector2, scale: float) -> void:
	var body := Rect2(origin + Vector2(0, 28) * scale, Vector2(170, 66) * scale)
	draw_rect(body, AppStyle.RALLY_RED)
	draw_rect(Rect2(origin + Vector2(34, 0) * scale, Vector2(78, 52) * scale), AppStyle.SKY_BLUE)
	draw_circle(origin + Vector2(40, 96) * scale, 25 * scale, AppStyle.INK)
	draw_circle(origin + Vector2(134, 96) * scale, 25 * scale, AppStyle.INK)
	draw_circle(origin + Vector2(73, 4) * scale, 23 * scale, AppStyle.TURBO_YELLOW)
	draw_rect(Rect2(origin + Vector2(132, 42) * scale, Vector2(52, 18) * scale), AppStyle.TURBO_YELLOW)

func _go_next() -> void:
	if _finished:
		return
	_finished = true
	GameState.go_to_menu()
