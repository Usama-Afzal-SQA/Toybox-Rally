extends Control
class_name TouchControls

const AppStyle = preload("res://scripts/ui/app_style.gd")

var pause_button: Button
var brake_pedal: Control
var _touching: bool = false
var _start_x: float = 0.0
var _current_axis: float = 0.0
var _hint_time: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_input(true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchors_preset = Control.PRESET_FULL_RECT
	_build_pause_button()
	_build_brake_pedal()

func _process(delta: float) -> void:
	_hint_time += delta
	if not _touching:
		_current_axis = move_toward(_current_axis, 0.0, delta * 4.0)
		ProjectInput.set_touch_steer(_current_axis)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	var event_pos := _event_position(event)
	if brake_pedal and event_pos != Vector2.INF and brake_pedal.get_global_rect().has_point(event_pos):
		return
	if event is InputEventScreenTouch:
		_touching = event.pressed
		_start_x = event.position.x
		if not event.pressed:
			ProjectInput.set_touch_steer(0.0)
	elif event is InputEventScreenDrag:
		_update_drag_axis(event.position.x)
	elif event is InputEventMouseButton:
		_touching = event.pressed
		_start_x = event.position.x
		if not event.pressed:
			ProjectInput.set_touch_steer(0.0)
	elif event is InputEventMouseMotion and _touching:
		_update_drag_axis(event.position.x)

func _build_pause_button() -> void:
	pause_button = Button.new()
	pause_button.text = "II"
	pause_button.anchor_left = 0.925
	pause_button.anchor_top = 0.035
	pause_button.anchor_right = 0.985
	pause_button.anchor_bottom = 0.13
	pause_button.offset_left = 0
	pause_button.offset_top = 0
	pause_button.offset_right = 0
	pause_button.offset_bottom = 0
	AppStyle.apply_button(pause_button, AppStyle.INK)
	pause_button.pressed.connect(func() -> void: ProjectInput.press_touch_pause())
	add_child(pause_button)

func _build_brake_pedal() -> void:
	brake_pedal = BrakePedalControl.new()
	brake_pedal.anchor_left = 0.82
	brake_pedal.anchor_top = 0.74
	brake_pedal.anchor_right = 0.965
	brake_pedal.anchor_bottom = 0.95
	brake_pedal.offset_left = 0
	brake_pedal.offset_top = 0
	brake_pedal.offset_right = 0
	brake_pedal.offset_bottom = 0
	add_child(brake_pedal)

func _update_drag_axis(x: float) -> void:
	var drag := x - _start_x
	_current_axis = clampf(drag / 170.0, -1.0, 1.0) * float(SaveManager.settings.touch_sensitivity)
	ProjectInput.set_touch_steer(_current_axis)

func _event_position(event: InputEvent) -> Vector2:
	if event is InputEventScreenTouch:
		return event.position
	if event is InputEventScreenDrag:
		return event.position
	if event is InputEventMouseButton:
		return event.position
	if event is InputEventMouseMotion:
		return event.position
	return Vector2.INF

func _draw() -> void:
	var size := get_viewport_rect().size
	var alpha := clampf(1.0 - _hint_time / 7.0, 0.0, 0.75)
	if alpha <= 0.0:
		return
	var center := Vector2(size.x * 0.5, size.y * 0.82)
	var sweep := sin(_hint_time * 2.8) * 58.0
	draw_circle(center + Vector2(sweep, 0), 24.0, AppStyle.alpha(AppStyle.TURBO_YELLOW, alpha))
	draw_string(ThemeDB.fallback_font, center + Vector2(-180, 52), "Swipe left or right to steer", HORIZONTAL_ALIGNMENT_CENTER, 360, 23, Color(1, 1, 1, alpha))

func _exit_tree() -> void:
	ProjectInput.reset_touch_state()

class BrakePedalControl:
	extends Control

	var pressed: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			_set_pressed(event.pressed)
			accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_set_pressed(event.pressed)
			accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_EXIT_TREE:
			ProjectInput.set_touch_brake(false)

	func _set_pressed(value: bool) -> void:
		pressed = value
		ProjectInput.set_touch_brake(value)
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var alpha := 0.62 if pressed else 0.42
		var pedal_color := Color(0.96, 0.98, 1.0, alpha)
		var accent := Color(1.0, 0.78, 0.08, 0.58 if pressed else 0.34)
		var outline := Color(0.03, 0.04, 0.06, 0.42)
		var center := rect.size * 0.5
		var pedal_size := Vector2(rect.size.x * 0.44, rect.size.y * 0.78)
		var pedal_rect := Rect2(center - pedal_size * 0.5, pedal_size)
		var tilt := Transform2D(deg_to_rad(-13.0), center)
		draw_set_transform_matrix(tilt)
		_draw_rounded(pedal_rect.grow(4.0), outline, 18)
		_draw_rounded(pedal_rect, pedal_color, 16)
		for i: int in range(4):
			var y := pedal_rect.position.y + pedal_rect.size.y * (0.22 + float(i) * 0.17)
			_draw_rounded(Rect2(Vector2(pedal_rect.position.x + pedal_rect.size.x * 0.18, y), Vector2(pedal_rect.size.x * 0.64, 5.5)), accent, 3)
		_draw_rounded(Rect2(Vector2(pedal_rect.position.x + pedal_rect.size.x * 0.38, pedal_rect.end.y - 5.0), Vector2(pedal_rect.size.x * 0.24, 34.0)), outline, 6)
		draw_set_transform_matrix(Transform2D.IDENTITY)

	func _draw_rounded(rect: Rect2, color: Color, radius: int) -> void:
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.corner_radius_top_left = radius
		style.corner_radius_top_right = radius
		style.corner_radius_bottom_left = radius
		style.corner_radius_bottom_right = radius
		draw_style_box(style, rect)
