extends Node

const DEFAULT_RACER := "res://resources/racers/Pranksy.tres"
const DEFAULT_KART := "res://resources/karts/button_buggy.tres"
const RACE_SCENE := "res://scenes/race/race_scene.tscn"
const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const GARAGE_SCENE := "res://scenes/garage/garage.tscn"
const RESULTS_SCENE := "res://scenes/ui/results_screen.tscn"

const RACERS: Array[String] = [
	"res://resources/racers/Pranksy.tres",
	"res://resources/racers/poppy.tres",
	"res://resources/racers/penny.tres",
	"res://resources/racers/Pax.tres",
	"res://resources/racers/Puffy.tres"
]
const KARTS: Array[String] = [
	"res://resources/karts/button_buggy.tres",
	"res://resources/karts/crayon_comet.tres",
	"res://resources/karts/blockster.tres",
	"res://resources/karts/ribbon_rocket.tres"
]
const TRACKS: Array[String] = [
	"res://resources/tracks/toybox_rally.tres",
	"res://resources/tracks/candy_canyon.tres",
	"res://resources/tracks/neon_desk.tres"
]
const DIFFICULTY_ORDER: Array[String] = ["rookie", "pro", "expert"]
const DIFFICULTIES := {
	"rookie": {"name": "Rookie", "ai_speed": 0.76, "ai_handling": 0.78, "item_delay": 5.2, "mistake_rate": 0.46, "mistake_strength": 0.72, "line_width": 1.45, "recovery": 1.75},
	"pro": {"name": "Pro", "ai_speed": 1.0, "ai_handling": 1.0, "item_delay": 2.8, "mistake_rate": 0.18, "mistake_strength": 0.34, "line_width": 1.0, "recovery": 1.0},
	"expert": {"name": "Expert", "ai_speed": 1.14, "ai_handling": 1.16, "item_delay": 1.7, "mistake_rate": 0.05, "mistake_strength": 0.16, "line_width": 0.72, "recovery": 0.65}
}

var selected_racer_path: String = DEFAULT_RACER
var selected_kart_path: String = DEFAULT_KART
var selected_track_path: String = TRACKS[0]
var selected_difficulty: String = "rookie"
var last_results: Dictionary = {}

func start_race() -> void:
	get_tree().change_scene_to_file(RACE_SCENE)

func go_to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)

func go_to_garage() -> void:
	get_tree().change_scene_to_file(GARAGE_SCENE)

func show_results(results: Dictionary) -> void:
	last_results = results
	get_tree().change_scene_to_file(RESULTS_SCENE)

func get_selected_track() -> Resource:
	return load(selected_track_path)

func get_difficulty_config() -> Dictionary:
	return DIFFICULTIES.get(selected_difficulty, DIFFICULTIES.pro)

func get_track_color_name() -> String:
	var track := get_selected_track()
	match track.track_id:
		"candy_canyon":
			return "Candy Pink"
		"neon_desk":
			return "Neon Violet"
		_:
			return "Sky Blue"

func cycle_track(direction: int) -> void:
	selected_track_path = _cycle_path(TRACKS, selected_track_path, direction)

func cycle_difficulty(direction: int) -> void:
	var index := DIFFICULTY_ORDER.find(selected_difficulty)
	selected_difficulty = DIFFICULTY_ORDER[(index + direction + DIFFICULTY_ORDER.size()) % DIFFICULTY_ORDER.size()]

func _cycle_path(paths: Array[String], current: String, direction: int) -> String:
	var index := paths.find(current)
	if index < 0:
		index = 0
	return paths[(index + direction + paths.size()) % paths.size()]
