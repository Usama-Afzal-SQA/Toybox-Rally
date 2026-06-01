extends Node
class_name RaceManager

signal countdown_changed(value: String)
signal race_started
signal race_finished(results: Dictionary)
signal standings_changed(standings: Array)

var track: Node
var hud: Node
var karts: Array = []
var lap_count: int = 3
var race_time: float = 0.0
var countdown: float = 3.2
var started: bool = false
var finished: bool = false
var game_over_started: bool = false
var finish_order: Array = []
var player_kart: Node
var _last_rank_update: float = 0.0
var _last_countdown_text: String = ""

func setup(p_track: Node, p_karts: Array, p_hud: Node, p_lap_count: int) -> void:
	track = p_track
	karts = p_karts
	hud = p_hud
	lap_count = p_lap_count
	for kart: Node in karts:
		kart.can_drive = false
		kart.current_lap = 1
		kart.next_checkpoint_index = 1
		kart.finished = false
		if kart.is_player:
			player_kart = kart
	if hud:
		countdown_changed.connect(hud.set_countdown)
		standings_changed.connect(hud.update_standings)
		countdown_changed.emit("3")

func _process(delta: float) -> void:
	if finished:
		return
	if not started:
		_update_countdown(delta)
		return
	race_time += delta
	_last_rank_update += delta
	if _last_rank_update > 0.18:
		_last_rank_update = 0.0
		_update_race_distance()
		_emit_standings()
	if ProjectInput.consume_pause_pressed() and hud and hud.has_method("toggle_pause"):
		hud.toggle_pause()

func _update_countdown(delta: float) -> void:
	countdown -= delta
	if countdown > 2.1:
		_emit_countdown("3")
	elif countdown > 1.1:
		_emit_countdown("2")
	elif countdown > 0.1:
		_emit_countdown("1")
	elif countdown > -0.55:
		if not started:
			started = true
			for kart: Node in karts:
				kart.can_drive = true
			race_started.emit()
		_emit_countdown("")
	else:
		_emit_countdown("")

func _emit_countdown(text: String) -> void:
	if text == _last_countdown_text:
		return
	_last_countdown_text = text
	countdown_changed.emit(text)
	if text != "":
		SfxPlayer.play_countdown()

func register_checkpoint(kart: Node, index: int) -> void:
	if finished or kart.finished:
		return
	if index != kart.next_checkpoint_index:
		if hud and kart.is_player and hud.has_method("show_hint"):
			hud.show_hint("Wrong way")
		return
	if index == 0:
		kart.last_lap_time = race_time - kart.last_lap_time
		if kart.best_lap_time <= 0.0 or kart.last_lap_time < kart.best_lap_time:
			kart.best_lap_time = kart.last_lap_time
		if kart.current_lap >= lap_count:
			_finish_kart(kart)
			return
		kart.current_lap += 1
		kart.next_checkpoint_index = 1
		kart.last_lap_time = race_time
	else:
		kart.next_checkpoint_index = (index + 1) % track.checkpoint_count
	if hud and kart.is_player:
		hud.set_lap(kart.current_lap, lap_count)

func _finish_kart(kart: Node) -> void:
	kart.finished = true
	kart.can_drive = false
	kart.finish_time = race_time
	finish_order.append(kart)
	if kart.is_player:
		_finish_race()

func _finish_race() -> void:
	finished = true
	for kart: Node in karts:
		kart.can_drive = false
	var standings := _get_sorted_karts()
	var rows: Array[Dictionary] = []
	for i: int in standings.size():
		var kart: Node = standings[i]
		rows.append({
			"rank": i + 1,
			"name": kart.get_display_name(),
			"time": kart.finish_time if kart.finish_time > 0.0 else race_time,
			"is_player": kart.is_player
		})
	if player_kart:
		var lap_time: float = player_kart.best_lap_time if player_kart.best_lap_time > 0.0 else race_time
		SaveManager.record_times(lap_time, race_time)
	race_finished.emit({"rows": rows, "race_time": race_time})
	GameState.show_results({"rows": rows, "race_time": race_time})

func _update_race_distance() -> void:
	for kart: Node in karts:
		var projected := 0.0
		if track and track.has_method("get_progress_distance"):
			projected = track.get_progress_distance(kart.global_position)
		kart.race_distance = float(kart.current_lap - 1) * track.total_length + projected

func _emit_standings() -> void:
	var standings := _get_sorted_karts()
	for i: int in standings.size():
		standings[i].display_rank = i + 1
	standings_changed.emit(standings)
	if hud and player_kart:
		hud.set_lap(player_kart.current_lap, lap_count)
		hud.set_timer(race_time)
		if hud.has_method("set_speed"):
			hud.set_speed(player_kart.speed)
		if hud.has_method("set_score"):
			hud.set_score(player_kart.coin_points)

func game_over(kart: Node) -> void:
	if game_over_started or finished:
		return
	game_over_started = true
	finished = true
	for other: Node in karts:
		other.can_drive = false
	if hud and hud.has_method("show_game_over"):
		hud.show_game_over()
	await get_tree().create_timer(1.2).timeout
	GameState.show_results({
		"game_over": true,
		"reason": "You left the track.",
		"race_time": race_time,
		"score": kart.coin_points,
		"rows": []
	})

func _get_sorted_karts() -> Array:
	var sorted: Array = karts.duplicate()
	sorted.sort_custom(func(a: Node, b: Node) -> bool:
		if a.finished and not b.finished:
			return true
		if b.finished and not a.finished:
			return false
		return a.race_distance > b.race_distance
	)
	return sorted
