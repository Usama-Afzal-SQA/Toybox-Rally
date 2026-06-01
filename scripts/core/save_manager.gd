extends Node

const SAVE_PATH := "user://toybox_rally_save.cfg"

var settings := {
	"touch_sensitivity": 1.0,
	"auto_accelerate": true,
	"haptics": true
}
var best_lap_time: float = 0.0
var best_race_time: float = 0.0
var unlocked_racers: Array[String] = ["Pranksy"]
var unlocked_karts: Array[String] = ["button_buggy"]

func _ready() -> void:
	load_game()

func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	settings.touch_sensitivity = float(cfg.get_value("settings", "touch_sensitivity", settings.touch_sensitivity))
	settings.auto_accelerate = bool(cfg.get_value("settings", "auto_accelerate", settings.auto_accelerate))
	settings.haptics = bool(cfg.get_value("settings", "haptics", settings.haptics))
	best_lap_time = float(cfg.get_value("records", "best_lap_time", best_lap_time))
	best_race_time = float(cfg.get_value("records", "best_race_time", best_race_time))
	unlocked_racers = Array(cfg.get_value("unlocks", "racers", unlocked_racers), TYPE_STRING, "", null)
	unlocked_karts = Array(cfg.get_value("unlocks", "karts", unlocked_karts), TYPE_STRING, "", null)

func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "touch_sensitivity", settings.touch_sensitivity)
	cfg.set_value("settings", "auto_accelerate", settings.auto_accelerate)
	cfg.set_value("settings", "haptics", settings.haptics)
	cfg.set_value("records", "best_lap_time", best_lap_time)
	cfg.set_value("records", "best_race_time", best_race_time)
	cfg.set_value("unlocks", "racers", unlocked_racers)
	cfg.set_value("unlocks", "karts", unlocked_karts)
	cfg.save(SAVE_PATH)

func record_times(lap_time: float, race_time: float) -> void:
	if best_lap_time <= 0.0 or lap_time < best_lap_time:
		best_lap_time = lap_time
	if best_race_time <= 0.0 or race_time < best_race_time:
		best_race_time = race_time
	save_game()
