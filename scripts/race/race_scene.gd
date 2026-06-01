extends Node3D

const TRACK_SCENE := preload("res://scenes/tracks/toybox_track.tscn")
const KART_SCENE := preload("res://scenes/vehicles/kart.tscn")
const AI_KART_SCENE := preload("res://scenes/vehicles/ai_kart.tscn")
const HUD_SCENE := preload("res://scenes/ui/race_hud.tscn")
const COIN_SCENE := preload("res://scenes/items/coin.tscn")
const RaceManagerScript = preload("res://scripts/race/race_manager.gd")
const CameraRigScript = preload("res://scripts/ui/camera_rig.gd")

var track: Node
var player: Node
var hud: Node
var race_manager: Node
var karts: Array = []

func _ready() -> void:
	randomize()
	MusicPlayer.play_race(GameState.get_selected_track().track_id)
	_build_track()
	_spawn_coins()
	_spawn_karts()
	_build_hud()
	_build_camera()
	_build_race_manager()

func _build_track() -> void:
	track = TRACK_SCENE.instantiate()
	track.track_resource = GameState.get_selected_track()
	add_child(track)

func _spawn_coins() -> void:
	for i: int in track.coin_spawn_points.size():
		var coin := COIN_SCENE.instantiate()
		coin.name = "Coin_%02d" % i
		coin.position = track.coin_spawn_points[i]
		add_child(coin)

func _spawn_karts() -> void:
	var racers: Array[Resource] = []
	racers.append(load(GameState.selected_racer_path))
	for path: String in GameState.RACERS:
		if path != GameState.selected_racer_path:
			racers.append(load(path))
	var difficulty := GameState.get_difficulty_config()
	for i: int in racers.size():
		var base_stats: Resource = load(GameState.selected_kart_path if i == 0 else GameState.KARTS[(i - 1) % GameState.KARTS.size()])
		var kart: Node
		if i == 0:
			kart = KART_SCENE.instantiate()
			kart.is_player = true
			kart.bump_push_scale = 0.52
			kart.bump_speed_keep = 0.96
			kart.hit_recovery_multiplier = 0.82
			player = kart
		else:
			var ai := AI_KART_SCENE.instantiate()
			ai.setup_ai(track.get_ai_path(), [-4.8, 4.8, -2.2, 2.2][i - 1], i, difficulty)
			kart = ai
		kart.name = racers[i].display_name
		kart.racer = racers[i]
		kart.kart_stats = base_stats.duplicate(true)
		if i > 0:
			kart.kart_stats.max_speed *= float(difficulty.ai_speed)
			kart.kart_stats.handling *= float(difficulty.ai_handling)
		kart.track = track
		kart.global_transform = track.get_start_grid_transform(i)
		add_child(kart)
		kart.fell_off_track.connect(_on_kart_fell)
		karts.append(kart)

func _build_hud() -> void:
	hud = HUD_SCENE.instantiate()
	add_child(hud)
	if player:
		player.score_changed.connect(hud.set_score)

func _build_camera() -> void:
	var rig := CameraRigScript.new()
	rig.name = "CameraRig"
	rig.target = player
	add_child(rig)

func _build_race_manager() -> void:
	race_manager = RaceManagerScript.new()
	race_manager.name = "RaceManager"
	add_child(race_manager)
	race_manager.setup(track, karts, hud, track.lap_count)
	for i: int in track.get_checkpoint_areas().size():
		var checkpoint_index := i
		var area: Area3D = track.get_checkpoint_areas()[i]
		area.body_entered.connect(func(body: Node3D) -> void:
			if body.has_method("set_item"):
				race_manager.register_checkpoint(body, checkpoint_index)
		)
	for pad: Area3D in track.get_boost_pads():
		pad.body_entered.connect(func(body: Node3D) -> void:
			if body.has_method("apply_boost"):
				body.apply_boost(0.85, 1.35)
		)

func _on_kart_fell(kart: Node) -> void:
	if race_manager and race_manager.has_method("game_over"):
		race_manager.game_over(kart)
