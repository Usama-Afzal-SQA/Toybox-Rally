extends Node

const ACTIONS := {
	"steer_left": [KEY_A, KEY_LEFT],
	"steer_right": [KEY_D, KEY_RIGHT],
	"brake": [KEY_S, KEY_DOWN],
	"drift": [KEY_SPACE, KEY_SHIFT],
	"use_item": [KEY_E, KEY_ENTER],
	"pause": [KEY_ESCAPE, KEY_P],
	"debug_reset": [KEY_R],
	"debug_boost": [KEY_B]
}

var touch_steer: float = 0.0
var touch_brake: bool = false
var touch_drift: bool = false
var touch_item_pressed: bool = false
var touch_pause_pressed: bool = false

func _ready() -> void:
	_ensure_actions()

func _ensure_actions() -> void:
	for action: String in ACTIONS.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for keycode: int in ACTIONS[action]:
			if not _action_has_key(action, keycode):
				var event := InputEventKey.new()
				event.physical_keycode = keycode
				InputMap.action_add_event(action, event)

func _action_has_key(action: String, keycode: int) -> bool:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == keycode:
			return true
	return false

func set_touch_steer(value: float) -> void:
	touch_steer = clampf(value, -1.0, 1.0)

func set_touch_drift(pressed: bool) -> void:
	touch_drift = pressed

func set_touch_brake(pressed: bool) -> void:
	touch_brake = pressed

func press_touch_item() -> void:
	touch_item_pressed = true

func press_touch_pause() -> void:
	touch_pause_pressed = true

func get_steer_axis() -> float:
	var keyboard_axis := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	return clampf(keyboard_axis + touch_steer, -1.0, 1.0)

func is_drift_pressed() -> bool:
	return Input.is_action_pressed("drift") or touch_drift

func get_brake_strength() -> float:
	return maxf(Input.get_action_strength("brake"), 1.0 if touch_brake else 0.0)

func consume_item_pressed() -> bool:
	var pressed := Input.is_action_just_pressed("use_item") or touch_item_pressed
	touch_item_pressed = false
	return pressed

func consume_pause_pressed() -> bool:
	var pressed := Input.is_action_just_pressed("pause") or touch_pause_pressed
	touch_pause_pressed = false
	return pressed

func reset_touch_state() -> void:
	touch_steer = 0.0
	touch_brake = false
	touch_drift = false
	touch_item_pressed = false
	touch_pause_pressed = false
