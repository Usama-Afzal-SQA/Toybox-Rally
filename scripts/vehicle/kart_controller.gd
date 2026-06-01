extends CharacterBody3D
class_name KartController

const ProceduralAssets = preload("res://scripts/core/procedural_assets.gd")

signal item_requested(kart)
signal score_changed(points: int)
signal fell_off_track(kart)

@export var kart_stats: Resource
@export var racer: Resource
@export var tuning: Resource
@export var is_player: bool = true
@export var show_driver: bool = true
@export var force_front_head: bool = false

var track: Node3D
var item_resource: Resource
var can_drive: bool = false
var current_lap: int = 1
var next_checkpoint_index: int = 1
var race_distance: float = 0.0
var finish_time: float = 0.0
var finished: bool = false
var display_rank: int = 1
var coin_points: int = 0
var bump_push_scale: float = 1.0
var bump_speed_keep: float = 0.88
var hit_recovery_multiplier: float = 1.0

var speed: float = 0.0
var top_speed: float = 0.0
var boost_time: float = 0.0
var boost_bonus: float = 0.0
var hit_stun_time: float = 0.0
var shield_time: float = 0.0
var drift_charge: float = 0.0
var is_drifting: bool = false
var is_falling: bool = false
var last_lap_time: float = 0.0
var best_lap_time: float = 0.0
var _bump_cooldown: float = 0.0

var _control_steer: float = 0.0
var _control_brake: float = 0.0
var _control_drift: bool = false
var _control_item: bool = false
var _drift_was_pressed: bool = false
var _visual_root: Node3D
var _shield_visual: MeshInstance3D
var _drift_particles: GPUParticles3D
var _boost_particles: GPUParticles3D
var _driver_head_root: Node3D
var _driver_sprite_root: Node3D
var _driver_sprite: Sprite3D
var _driver_sprite_frame: int = 2
var _driver_bob_time: float = 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 2 | 4
	if kart_stats == null:
		kart_stats = preload("res://resources/karts/button_buggy.tres")
	if racer == null:
		racer = preload("res://resources/racers/Pranksy.tres")
	if tuning == null:
		tuning = preload("res://resources/tuning/arcade_kart.tres")
	_setup_collision()
	_build_visuals()

func _setup_collision() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.65, 0.8, 2.35)
	var collision := CollisionShape3D.new()
	collision.name = "BodyCollision"
	collision.shape = shape
	collision.position = Vector3(0, 0.62, 0)
	add_child(collision)

func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "ProceduralKartVisual"
	add_child(_visual_root)
	_build_kart_body()
	_add_driver_visual()
	_shield_visual = ProceduralAssets.sphere(_visual_root, "ShieldBubble", 1.35, Vector3.ZERO, Color(0.25, 0.85, 1.0, 0.23))
	var shield_mat := ProceduralAssets.material(Color(0.25, 0.85, 1.0, 0.23))
	shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_visual.set_surface_override_material(0, shield_mat)
	_shield_visual.visible = false
	_drift_particles = _make_particles("DriftSmoke", Color(0.86, 0.9, 0.95, 0.72), Vector3(0, 0.25, 1.0), 20)
	_boost_particles = _make_particles("BoostFlames", Color(1.0, 0.62, 0.14, 0.85), Vector3(0, 0.42, 1.35), 28)

func _build_kart_body() -> void:
	match str(kart_stats.visual_style_id):
		"crayon_comet":
			_build_crayon_comet_body()
		"blockster":
			_build_blockster_body()
		"ribbon_rocket":
			_build_ribbon_rocket_body()
		_:
			_build_button_buggy_body()

func _add_driver_visual() -> void:
	if not show_driver:
		return
	if racer and racer.head_sprite_sheet:
		_add_penguin_driver_sprite()
	else:
		ProceduralAssets.capsule(_visual_root, "DriverBody", 0.32, 0.92, Vector3(0, 1.34, 0.12), racer.palette_primary)
		ProceduralAssets.sphere(_visual_root, "DriverHead", 0.34, Vector3(0, 1.94, -0.05), racer.palette_secondary)
		_add_driver_face()

func _build_button_buggy_body() -> void:
	var body: Color = kart_stats.primary_color
	var trim: Color = kart_stats.trim_color
	var accent: Color = kart_stats.accent_color
	var dark: Color = trim.darkened(0.2)
	_add_toy_box("BuggyUndertray", Vector3(1.98, 0.20, 2.38), Vector3(0, 0.38, 0.02), dark, 0.7)
	_add_toy_box("BuggyChassis", Vector3(1.72, 0.44, 2.05), Vector3(0, 0.62, 0.02), body, 0.46)
	_add_toy_box("BuggyHood", Vector3(1.44, 0.26, 0.78), Vector3(0, 0.84, -0.72), body.lightened(0.08), 0.42)
	_add_toy_box("BuggyRearDeck", Vector3(1.22, 0.28, 0.62), Vector3(0, 0.82, 0.72), body.darkened(0.04), 0.48)
	for x: float in [-0.72, 0.72]:
		for z: float in [-0.92, 0.88]:
			var corner := _add_toy_sphere("BuggyRoundedCorner", 0.17, Vector3(x, 0.66, z), body.lightened(0.03), 0.45)
			corner.scale = Vector3(1.15, 0.58, 1.1)
	_add_toy_box("BuggyFrontBumper", Vector3(1.94, 0.24, 0.28), Vector3(0, 0.56, -1.24), trim, 0.55)
	_add_toy_box("BuggyRearBumper", Vector3(1.72, 0.18, 0.22), Vector3(0, 0.58, 1.17), trim.lightened(0.05), 0.58)
	_add_kart_seat("Buggy")
	var button := _add_toy_cylinder("HoodButton", 0.34, 0.075, Vector3(0, 1.005, -0.72), accent, 36, 0.34)
	button.scale = Vector3(1.0, 0.8, 1.0)
	for offset: Vector3 in [Vector3(-0.1, 0, -0.08), Vector3(0.1, 0, -0.08), Vector3(-0.1, 0, 0.08), Vector3(0.1, 0, 0.08)]:
		_add_toy_cylinder("ButtonHole", 0.035, 0.083, Vector3(offset.x, 1.045, -0.72 + offset.z), trim.darkened(0.35), 16, 0.74)
	_add_bolt_line("BuggyLeftStitch", Vector3(-0.83, 0.88, -0.64), Vector3(-0.83, 0.88, 0.62), 7, accent.lightened(0.12), 0.028)
	_add_bolt_line("BuggyRightStitch", Vector3(0.83, 0.88, -0.64), Vector3(0.83, 0.88, 0.62), 7, accent.lightened(0.12), 0.028)
	_add_texture_marks("BuggyMark", body.lightened(0.2), 0.78)
	_add_light_pair("BuggyHeadlight", Vector3(0.48, 0.72, -1.28), Color(1.0, 0.94, 0.56), 0.075)
	_add_tail_light_pair("BuggyTail", Vector3(0.52, 0.69, 1.29), Color(1.0, 0.12, 0.12), 0.055)
	_add_wheel_fenders("Buggy", body.darkened(0.05), 0.95, 0.74, 0.34)
	_add_kart_wheels(0.34, 0.28, 0.95, [-0.78, 0.78], trim.lightened(0.08))

func _build_crayon_comet_body() -> void:
	var body: Color = kart_stats.primary_color
	var trim: Color = kart_stats.trim_color
	var accent: Color = kart_stats.accent_color
	_add_toy_box("CometUndertray", Vector3(1.66, 0.18, 2.78), Vector3(0, 0.38, -0.05), trim.darkened(0.22), 0.62)
	_add_toy_box("CometLongBody", Vector3(1.38, 0.36, 2.36), Vector3(0, 0.66, -0.05), body, 0.4)
	_add_toy_box("CometShoulder", Vector3(1.12, 0.24, 1.68), Vector3(0, 0.9, -0.12), body.lightened(0.08), 0.38)
	_add_toy_cone("CometPointedNose", 0.56, 0.7, Vector3(0, 0.68, -1.48), accent, Vector3(-PI * 0.5, 0, 0), 0.34)
	_add_toy_box("CometLabelBand", Vector3(1.02, 0.055, 0.42), Vector3(0, 1.03, -0.16), Color(1.0, 0.95, 0.64), 0.52)
	for x: float in [-0.34, 0.34]:
		_add_toy_box("CometCrayonStripe", Vector3(0.12, 0.06, 2.02), Vector3(x, 1.02, -0.1), accent, 0.34)
	_add_kart_seat("Comet")
	for x: float in [-0.38, 0.38]:
		var exhaust := _add_toy_cylinder("CometRocketTube", 0.13, 0.56, Vector3(x, 0.7, 1.22), trim, 22, 0.44)
		exhaust.rotation.x = PI * 0.5
		var flame := _add_toy_cone("CometFlame", 0.15, 0.3, Vector3(x, 0.7, 1.57), Color(1.0, 0.44, 0.08), Vector3(PI * 0.5, 0, 0), 0.3)
		flame.scale = Vector3(0.8, 1.0, 0.8)
	_add_light_pair("CometHeadlight", Vector3(0.34, 0.71, -1.57), Color(0.72, 0.94, 1.0), 0.065)
	_add_tail_light_pair("CometTail", Vector3(0.46, 0.68, 1.34), Color(1.0, 0.18, 0.14), 0.05)
	_add_texture_marks("CometWaxMark", body.lightened(0.18), 0.74)
	_add_wheel_fenders("Comet", trim.lightened(0.04), 0.88, 0.68, 0.3)
	_add_kart_wheels(0.31, 0.25, 0.88, [-0.86, 0.72], accent)

func _build_blockster_body() -> void:
	var body: Color = kart_stats.primary_color
	var trim: Color = kart_stats.trim_color
	var accent: Color = kart_stats.accent_color
	_add_toy_box("BlocksterHeavyBase", Vector3(2.08, 0.28, 2.34), Vector3(0, 0.44, 0), trim.darkened(0.18), 0.72)
	_add_toy_box("BlocksterMainBrick", Vector3(1.9, 0.5, 2.0), Vector3(0, 0.68, 0.0), body, 0.55)
	_add_toy_box("BlocksterFrontBlock", Vector3(1.68, 0.34, 0.62), Vector3(0, 0.9, -0.72), body.lightened(0.08), 0.52)
	_add_toy_box("BlocksterRearBlock", Vector3(1.3, 0.36, 0.66), Vector3(0, 0.9, 0.7), body.darkened(0.06), 0.58)
	_add_toy_box("BlocksterFrontBumper", Vector3(2.1, 0.3, 0.34), Vector3(0, 0.58, -1.22), trim, 0.62)
	_add_toy_box("BlocksterSideRailLeft", Vector3(0.22, 0.24, 1.78), Vector3(-1.0, 0.78, 0), accent.darkened(0.2), 0.64)
	_add_toy_box("BlocksterSideRailRight", Vector3(0.22, 0.24, 1.78), Vector3(1.0, 0.78, 0), accent.darkened(0.2), 0.64)
	_add_stud_grid("BlocksterStud", [-0.48, 0.0, 0.48], [-0.72, -0.18, 0.38], 1.02, body.lightened(0.16))
	_add_kart_seat("Blockster")
	_add_bolt_line("BlocksterBumperBolts", Vector3(-0.72, 0.77, -1.42), Vector3(0.72, 0.77, -1.42), 5, accent, 0.04)
	_add_light_pair("BlocksterHeadlight", Vector3(0.54, 0.76, -1.34), Color(1.0, 0.92, 0.42), 0.08)
	_add_tail_light_pair("BlocksterTail", Vector3(0.58, 0.72, 1.2), Color(1.0, 0.1, 0.08), 0.06)
	_add_texture_marks("BlocksterScuff", body.lightened(0.22), 0.82)
	_add_wheel_fenders("Blockster", trim, 1.05, 0.82, 0.39)
	_add_kart_wheels(0.39, 0.34, 1.05, [-0.82, 0.82], accent)

func _build_ribbon_rocket_body() -> void:
	var body: Color = kart_stats.primary_color
	var trim: Color = kart_stats.trim_color
	var accent: Color = kart_stats.accent_color
	_add_toy_box("RibbonUndertray", Vector3(1.72, 0.18, 2.56), Vector3(0, 0.38, -0.02), trim.darkened(0.18), 0.58)
	_add_toy_box("RibbonSleekBody", Vector3(1.42, 0.34, 2.28), Vector3(0, 0.66, -0.03), body, 0.32)
	_add_toy_box("RibbonCanopyDeck", Vector3(1.0, 0.24, 1.12), Vector3(0, 0.91, -0.06), body.lightened(0.08), 0.32)
	_add_toy_box("RibbonNoseBand", Vector3(1.2, 0.08, 0.52), Vector3(0, 0.94, -0.86), accent, 0.28)
	for x: float in [-0.9, 0.9]:
		var fin := _add_toy_box("RibbonSideFin", Vector3(0.18, 0.08, 1.46), Vector3(x, 0.68, 0.02), trim.lightened(0.08), 0.36)
		fin.rotation.z = -0.12 * signf(x)
		fin.rotation.y = 0.1 * signf(x)
	var wing := _add_toy_box("RibbonRearWing", Vector3(1.72, 0.12, 0.26), Vector3(0, 1.15, 1.02), trim, 0.32)
	wing.rotation.x = -0.16
	for x: float in [-0.58, 0.58]:
		_add_toy_box("RibbonWingPost", Vector3(0.1, 0.46, 0.12), Vector3(x, 0.9, 0.92), trim.darkened(0.05), 0.44)
	_add_kart_seat("Ribbon")
	_add_sparkle("RibbonSparkleA", Vector3(-0.34, 1.03, -0.34), accent)
	_add_sparkle("RibbonSparkleB", Vector3(0.4, 0.98, 0.34), accent.lightened(0.08))
	_add_light_pair("RibbonHeadlight", Vector3(0.42, 0.72, -1.28), Color(1.0, 0.84, 1.0), 0.07)
	_add_tail_light_pair("RibbonTail", Vector3(0.48, 0.68, 1.24), Color(1.0, 0.14, 0.2), 0.055)
	_add_texture_marks("RibbonGlimmer", body.lightened(0.18), 0.78)
	_add_wheel_fenders("Ribbon", body.darkened(0.08), 0.9, 0.7, 0.31)
	_add_kart_wheels(0.32, 0.25, 0.9, [-0.8, 0.76], accent)

func _add_kart_seat(prefix: String) -> void:
	_add_toy_box("%sSeatBase" % prefix, Vector3(0.98, 0.22, 0.64), Vector3(0, 0.98, 0.28), Color(0.055, 0.06, 0.072), 0.58)
	var back := _add_toy_box("%sSeatBack" % prefix, Vector3(1.0, 0.62, 0.16), Vector3(0, 1.2, 0.58), Color(0.07, 0.08, 0.095), 0.6)
	back.rotation.x = -0.16
	_add_toy_box("%sSeatTrim" % prefix, Vector3(0.84, 0.045, 0.08), Vector3(0, 1.18, 0.44), kart_stats.accent_color.darkened(0.06), 0.42)

func _add_kart_wheels(radius: float, width: float, x_offset: float, z_positions: Array, hub_color: Color) -> void:
	for x: float in [-x_offset, x_offset]:
		for z_value in z_positions:
			var z := float(z_value)
			var wheel := ProceduralAssets.cylinder(_visual_root, "Wheel", radius, width, Vector3(x, 0.35, z), kart_stats.wheel_color, 24)
			wheel.rotation.z = PI * 0.5
			wheel.set_surface_override_material(0, _toy_material(kart_stats.wheel_color, 0.62))
			var hub := ProceduralAssets.cylinder(_visual_root, "WheelHub", radius * 0.42, width + 0.035, Vector3(x, 0.35, z), hub_color, 20)
			hub.rotation.z = PI * 0.5
			hub.set_surface_override_material(0, _toy_material(hub_color, 0.38))

func _add_wheel_fenders(prefix: String, color: Color, x_offset: float, z_offset: float, radius: float) -> void:
	for x: float in [-x_offset, x_offset]:
		for z: float in [-z_offset, z_offset]:
			var fender := _add_toy_box("%sFender" % prefix, Vector3(0.26, 0.18, radius * 1.45), Vector3(x, 0.68, z), color, 0.52)
			fender.rotation.z = -0.06 * signf(x)

func _toy_material(color: Color, roughness: float = 0.48, metallic: float = 0.0, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_energy
	return mat

func _add_toy_box(node_name: String, size: Vector3, pos: Vector3, color: Color, roughness: float = 0.48) -> MeshInstance3D:
	var node := ProceduralAssets.box(_visual_root, node_name, size, pos, color)
	node.set_surface_override_material(0, _toy_material(color, roughness))
	return node

func _add_toy_sphere(node_name: String, radius: float, pos: Vector3, color: Color, roughness: float = 0.48) -> MeshInstance3D:
	var node := ProceduralAssets.sphere(_visual_root, node_name, radius, pos, color)
	node.set_surface_override_material(0, _toy_material(color, roughness))
	return node

func _add_toy_cylinder(node_name: String, radius: float, depth: float, pos: Vector3, color: Color, radial_segments: int = 28, roughness: float = 0.48) -> MeshInstance3D:
	var node := ProceduralAssets.cylinder(_visual_root, node_name, radius, depth, pos, color, radial_segments)
	node.set_surface_override_material(0, _toy_material(color, roughness))
	return node

func _add_toy_cone(node_name: String, radius: float, depth: float, pos: Vector3, color: Color, rotation_value: Vector3, roughness: float = 0.48) -> MeshInstance3D:
	var node := _add_cone(_visual_root, node_name, radius, depth, pos, color, rotation_value)
	node.set_surface_override_material(0, _toy_material(color, roughness))
	return node

func _add_light_pair(prefix: String, base_pos: Vector3, color: Color, radius: float) -> void:
	for x: float in [-base_pos.x, base_pos.x]:
		_add_toy_sphere(prefix, radius, Vector3(x, base_pos.y, base_pos.z), color, 0.22).set_surface_override_material(0, _toy_material(color, 0.24, 0.0, 0.28))

func _add_tail_light_pair(prefix: String, base_pos: Vector3, color: Color, radius: float) -> void:
	for x: float in [-base_pos.x, base_pos.x]:
		_add_toy_sphere(prefix, radius, Vector3(x, base_pos.y, base_pos.z), color, 0.3).set_surface_override_material(0, _toy_material(color, 0.3, 0.0, 0.18))

func _add_bolt_line(prefix: String, start: Vector3, end: Vector3, count: int, color: Color, radius: float) -> void:
	for i: int in range(count):
		var t := 0.0 if count <= 1 else float(i) / float(count - 1)
		_add_toy_sphere("%s_%02d" % [prefix, i], radius, start.lerp(end, t), color, 0.62)

func _add_stud_grid(prefix: String, xs: Array, zs: Array, y: float, color: Color) -> void:
	var index := 0
	for x_value in xs:
		for z_value in zs:
			var stud := _add_toy_cylinder("%s_%02d" % [prefix, index], 0.115, 0.08, Vector3(float(x_value), y, float(z_value)), color, 24, 0.5)
			stud.scale.y = 0.82
			index += 1

func _add_texture_marks(prefix: String, color: Color, y_base: float) -> void:
	var seed: int = maxi(kart_stats.texture_seed, 1)
	for i: int in range(6):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -0.82 + float((seed + i * 37) % 150) / 100.0
		var y := y_base + float((seed + i * 19) % 18) / 120.0
		var mark := _add_toy_box("%s_%02d" % [prefix, i], Vector3(0.026, 0.12, 0.18), Vector3(side * 0.91, y, z), color, 0.66)
		mark.rotation.z = 0.28 * side

func _add_sparkle(prefix: String, pos: Vector3, color: Color) -> void:
	var horizontal := _add_toy_box("%sWide" % prefix, Vector3(0.22, 0.045, 0.035), pos, color, 0.28)
	horizontal.rotation.y = 0.18
	var vertical := _add_toy_box("%sTall" % prefix, Vector3(0.045, 0.18, 0.035), pos + Vector3(0, 0.01, 0), color.lightened(0.1), 0.28)
	vertical.rotation.y = -0.12

func _make_particles(node_name: String, color: Color, pos: Vector3, amount: int) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = node_name
	particles.position = pos
	particles.amount = amount
	particles.lifetime = 0.45
	particles.one_shot = false
	particles.emitting = false
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 0.45, 1.0)
	mat.spread = 42.0
	mat.initial_velocity_min = 1.4
	mat.initial_velocity_max = 4.0
	mat.gravity = Vector3(0, 1.1, 0)
	mat.scale_min = 0.12
	mat.scale_max = 0.36
	mat.color = color
	particles.process_material = mat
	_visual_root.add_child(particles)
	return particles

func _physics_process(delta: float) -> void:
	_update_timers(delta)
	update_control_state(delta)
	_update_penguin_driver_sprite(delta)
	if is_falling:
		_update_fall(delta)
		return
	if not can_drive or finished:
		_apply_idle(delta)
		return
	if Input.is_action_just_pressed("debug_reset") and is_player:
		respawn()
	if Input.is_action_just_pressed("debug_boost") and is_player:
		apply_boost(1.25, 1.3)
	_update_drift(delta)
	_update_item_request()
	_update_movement(delta)
	_update_effects()

func update_control_state(_delta: float) -> void:
	if is_player:
		var target_steer := ProjectInput.get_steer_axis()
		var steer_response := 4.8 if absf(target_steer) > absf(_control_steer) else 7.2
		_control_steer = move_toward(_control_steer, target_steer, steer_response * _delta)
		_control_brake = ProjectInput.get_brake_strength()
		_control_drift = ProjectInput.is_drift_pressed() or absf(_control_steer) > 0.66
		_control_item = ProjectInput.consume_item_pressed()

func _update_timers(delta: float) -> void:
	boost_time = maxf(boost_time - delta, 0.0)
	hit_stun_time = maxf(hit_stun_time - delta, 0.0)
	shield_time = maxf(shield_time - delta, 0.0)
	_bump_cooldown = maxf(_bump_cooldown - delta, 0.0)
	if _shield_visual:
		_shield_visual.visible = shield_time > 0.0

func _apply_idle(delta: float) -> void:
	speed = move_toward(speed, 0.0, kart_stats.acceleration * delta * 1.4)
	velocity = -global_transform.basis.z * speed
	velocity.y = 0.0
	move_and_slide()

func _update_drift(delta: float) -> void:
	is_drifting = _control_drift and absf(_control_steer) > 0.18 and speed > 8.0
	if is_drifting:
		drift_charge += delta
	if _drift_was_pressed and not _control_drift:
		if drift_charge >= 1.2:
			apply_boost(1.0 if drift_charge < 2.4 else 1.55, 1.0)
		drift_charge = 0.0
	_drift_was_pressed = _control_drift

func _update_item_request() -> void:
	if _control_item and item_resource != null:
		item_requested.emit(self)

func _update_movement(delta: float) -> void:
	var surface_multiplier := 1.0
	if track and track.has_method("get_surface_multiplier"):
		surface_multiplier = track.get_surface_multiplier(global_position)
	var speed_cap: float = kart_stats.max_speed * surface_multiplier
	var acceleration_rate: float = kart_stats.acceleration
	if _control_brake > 0.0:
		speed_cap = minf(speed_cap, kart_stats.max_speed * lerpf(1.0, 0.28, _control_brake))
		acceleration_rate *= 3.2
	if boost_time > 0.0:
		speed_cap += boost_bonus
	if hit_stun_time > 0.0:
		speed_cap *= 0.28
	speed = move_toward(speed, speed_cap, acceleration_rate * delta)
	top_speed = maxf(top_speed, speed)
	var steer_strength: float = tuning.steering_rate * kart_stats.handling
	if is_drifting:
		steer_strength += tuning.drift_steering_bonus
		speed *= lerpf(1.0, kart_stats.drift_grip, 0.08)
	var speed_ratio := clampf(speed / maxf(kart_stats.max_speed, 1.0), 0.2, 1.35)
	rotate_y(-_control_steer * steer_strength * speed_ratio * delta)
	var forward := -global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	velocity.y = 0.0
	move_and_slide()
	_handle_slide_bumps()
	if track and track.has_method("is_out_of_bounds") and track.is_out_of_bounds(global_position):
		if is_player:
			_start_fall()
		else:
			respawn()
		return
	if global_position.y < -4.0:
		if is_player:
			_start_fall()
		else:
			respawn()
	else:
		global_position.y = lerpf(global_position.y, 0.05, 0.35)

func _update_effects() -> void:
	if _visual_root:
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, -_control_steer * (0.18 if is_drifting else 0.08), 0.18)
	_update_penguin_head()
	_drift_particles.emitting = is_drifting
	_boost_particles.emitting = boost_time > 0.0

func apply_boost(duration: float, multiplier: float = 1.0) -> void:
	boost_time = maxf(boost_time, duration)
	boost_bonus = kart_stats.boost_power * multiplier
	SfxPlayer.play_boost()

func activate_shield(duration: float) -> void:
	shield_time = maxf(shield_time, duration)
	SfxPlayer.play_shield()

func receive_hit(force: Vector3 = Vector3.ZERO) -> void:
	if shield_time > 0.0:
		shield_time = 0.0
		SfxPlayer.play_shield()
		return
	hit_stun_time = tuning.hit_stun_time * hit_recovery_multiplier
	speed *= 0.35
	SfxPlayer.play_hit()
	if force.length() > 0.01:
		global_position += force.normalized() * 1.15

func receive_bump(from_position: Vector3, strength: float = 1.0) -> void:
	if _bump_cooldown > 0.0:
		return
	_bump_cooldown = 0.35
	var direction := global_position - from_position
	direction.y = 0.0
	if direction.length() < 0.01:
		direction = global_transform.basis.x
	global_position += direction.normalized() * 0.42 * strength * bump_push_scale
	speed *= bump_speed_keep
	SfxPlayer.play_hit()

func collect_coin(points: int) -> void:
	coin_points += points
	score_changed.emit(coin_points)

func _handle_slide_bumps() -> void:
	for i: int in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()
		if collider is Node and collider.has_method("receive_bump"):
			if is_player and not collider.is_player:
				receive_bump(collider.global_position, 0.32)
				collider.receive_bump(global_position, 1.45)
			elif not is_player and collider.is_player:
				receive_bump(collider.global_position, 1.25)
				collider.receive_bump(global_position, 0.34)
			else:
				receive_bump(collider.global_position, 0.75)
				collider.receive_bump(global_position, 0.75)

func _start_fall() -> void:
	if is_falling:
		return
	is_falling = true
	can_drive = false
	velocity = -Vector3.UP * 8.0
	fell_off_track.emit(self)

func _update_fall(delta: float) -> void:
	velocity.y -= tuning.gravity * delta
	global_position += velocity * delta
	rotate_x(delta * 2.8)
	rotate_z(delta * 1.7)

func respawn() -> void:
	if track and track.has_method("get_respawn_transform"):
		global_transform = track.get_respawn_transform(global_position)
	else:
		global_position = Vector3.ZERO
	global_position.y += tuning.respawn_height
	speed = 0.0
	velocity = Vector3.ZERO

func set_item(resource: Resource) -> void:
	item_resource = resource

func consume_item() -> Resource:
	var resource: Resource = item_resource
	item_resource = null
	return resource

func get_display_name() -> String:
	return racer.display_name if racer else name

func _add_penguin_driver_sprite() -> void:
	_driver_sprite_root = Node3D.new()
	_driver_sprite_root.name = "PenguinDriverSpriteRoot"
	_driver_sprite_root.position = Vector3(0, 1.48, -0.03) + racer.head_offset
	_visual_root.add_child(_driver_sprite_root)

	_driver_sprite = Sprite3D.new()
	_driver_sprite.name = "GoallyPenguinDriverSprite"
	_driver_sprite.texture = racer.head_sprite_sheet
	_driver_sprite.centered = true
	_driver_sprite.double_sided = true
	_driver_sprite.shaded = false
	_driver_sprite.no_depth_test = false
	_driver_sprite.modulate = Color.WHITE
	_driver_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_driver_sprite.alpha_scissor_threshold = 0.32
	_driver_sprite.pixel_size = 0.00215 * racer.head_scale
	_driver_sprite.hframes = _get_driver_sheet_hframes()
	_driver_sprite.vframes = 1
	_driver_sprite_frame = 2
	_driver_sprite.frame = _driver_sprite_frame
	_driver_sprite.position = Vector3(0, 0.04, 0.02)
	_driver_sprite_root.add_child(_driver_sprite)

func _get_driver_sheet_hframes() -> int:
	if _driver_sprite == null or _driver_sprite.texture == null or racer == null:
		return 4
	var frame_width: int = max(racer.head_frame_size.x, 1)
	return maxi(1, int(round(float(_driver_sprite.texture.get_width()) / float(frame_width))))

func _update_penguin_driver_sprite(delta: float) -> void:
	if _driver_sprite_root == null or _driver_sprite == null:
		return
	_driver_bob_time += delta * (4.0 + clampf(speed * 0.04, 0.0, 1.4))
	var target_frame := _get_driver_sprite_frame()
	if _driver_sprite_frame != target_frame:
		_driver_sprite_frame = target_frame
		_driver_sprite.frame = target_frame
	var bob := sin(_driver_bob_time) * 0.018
	_driver_sprite_root.position = Vector3(0, 1.48 + bob, -0.03) + racer.head_offset
	_driver_sprite_root.rotation.y = lerpf(_driver_sprite_root.rotation.y, _control_steer * 0.08, 0.14)
	_driver_sprite_root.rotation.z = lerpf(_driver_sprite_root.rotation.z, -_control_steer * 0.06, 0.14)

func _get_driver_sprite_frame() -> int:
	if force_front_head or speed < -1.0:
		return 0
	if _control_steer < -0.24:
		return 3
	if _control_steer > 0.24:
		return 1
	return 2

func _add_penguin_driver_3d() -> void:
	var style := _penguin_style()
	_add_penguin_body_3d(style)
	_add_penguin_head_3d()

func _add_penguin_body_3d(style: Dictionary) -> void:
	var body_color: Color = style.get("body", racer.palette_primary)
	var body_dark: Color = style.get("body_dark", body_color.darkened(0.3))
	var body_light: Color = style.get("body_light", racer.palette_secondary)
	var head_dark: Color = style.get("head_dark", Color(0.04, 0.045, 0.05))
	var face_color: Color = style.get("face", Color(0.96, 0.97, 1.0))
	var name_id: String = racer.display_name.to_lower()
	var torso := _add_scaled_sphere(_visual_root, "PenguinTorso", 0.36, Vector3(0, 1.30, 0.12), Vector3(1.02, 1.24, 0.72), body_color, 0.58)
	torso.rotation.x = 0.04
	_add_scaled_sphere(_visual_root, "PenguinChestDepth", 0.25, Vector3(0, 1.28, -0.17), Vector3(0.96, 0.92, 0.22), body_light, 0.56)
	_add_scaled_sphere(_visual_root, "PenguinBackCloth", 0.28, Vector3(0, 1.31, 0.36), Vector3(0.94, 1.0, 0.22), body_dark, 0.64)
	_add_scaled_sphere(_visual_root, "LeftFlipper", 0.16, Vector3(-0.34, 1.31, 0.08), Vector3(0.45, 1.15, 0.52), style.get("flipper", Color(0.03, 0.035, 0.04)), 0.68).rotation.z = -0.34
	_add_scaled_sphere(_visual_root, "RightFlipper", 0.16, Vector3(0.34, 1.31, 0.08), Vector3(0.45, 1.15, 0.52), style.get("flipper", Color(0.03, 0.035, 0.04)), 0.68).rotation.z = 0.34
	_add_scaled_sphere(_visual_root, "Neck", 0.14, Vector3(0, 1.66, -0.01), Vector3(0.85, 0.80, 0.70), head_dark.lightened(0.12), 0.62)
	_add_scaled_sphere(_visual_root, "FrontThroatPatch", 0.105, Vector3(0, 1.66, -0.105), Vector3(0.92, 0.82, 0.18), face_color, 0.44)
	match name_id:
		"pranksy":
			_add_detail_bar(_visual_root, "CoatCollarLeft", Vector3(0.11, 0.34, 0.034), Vector3(-0.13, 1.42, -0.25), body_light, Vector3(0.0, 0.0, -0.56))
			_add_detail_bar(_visual_root, "CoatCollarRight", Vector3(0.11, 0.34, 0.034), Vector3(0.13, 1.42, -0.25), body_light, Vector3(0.0, 0.0, 0.56))
			_add_detail_bar(_visual_root, "CoatSeam", Vector3(0.03, 0.42, 0.028), Vector3(0.0, 1.18, -0.28), body_dark, Vector3.ZERO)
		"poppy":
			_add_detail_bar(_visual_root, "SuspendersLeft", Vector3(0.055, 0.50, 0.032), Vector3(-0.17, 1.31, -0.27), body_dark, Vector3(0.0, 0.0, -0.16))
			_add_detail_bar(_visual_root, "SuspendersRight", Vector3(0.055, 0.50, 0.032), Vector3(0.17, 1.31, -0.27), body_dark, Vector3(0.0, 0.0, 0.16))
			_add_detail_bar(_visual_root, "PoloCollarLeft", Vector3(0.17, 0.08, 0.034), Vector3(-0.09, 1.53, -0.28), body_dark.lightened(0.08), Vector3(0, 0, -0.48))
			_add_detail_bar(_visual_root, "PoloCollarRight", Vector3(0.17, 0.08, 0.034), Vector3(0.09, 1.53, -0.28), body_dark.lightened(0.08), Vector3(0, 0, 0.48))
		"penny":
			_add_scaled_sphere(_visual_root, "LabCoatFront", 0.30, Vector3(0, 1.25, -0.27), Vector3(1.0, 1.22, 0.18), Color(1, 1, 1), 0.62)
			_add_detail_bar(_visual_root, "ScarfLeft", Vector3(0.11, 0.36, 0.032), Vector3(-0.08, 1.38, -0.34), body_light, Vector3(0, 0, -0.28))
			_add_detail_bar(_visual_root, "ScarfRight", Vector3(0.11, 0.36, 0.032), Vector3(0.08, 1.38, -0.34), body_light, Vector3(0, 0, 0.28))
			for y: float in [1.18, 1.30, 1.42]:
				_add_scaled_sphere(_visual_root, "LabButton", 0.025, Vector3(0.0, y, -0.44), Vector3(1, 1, 0.3), Color(0.84, 0.88, 0.9), 0.52)
		"pax":
			_add_detail_bar(_visual_root, "BlueVestLeft", Vector3(0.15, 0.42, 0.032), Vector3(-0.12, 1.31, -0.30), body_dark, Vector3(0, 0, -0.46))
			_add_detail_bar(_visual_root, "BlueVestRight", Vector3(0.15, 0.42, 0.032), Vector3(0.12, 1.31, -0.30), body_dark, Vector3(0, 0, 0.46))
		"puffy":
			_add_detail_bar(_visual_root, "SafetyStripe", Vector3(0.54, 0.055, 0.034), Vector3(0, 1.24, -0.34), body_light, Vector3.ZERO)
			_add_detail_bar(_visual_root, "HarnessLeft", Vector3(0.08, 0.42, 0.034), Vector3(-0.15, 1.36, -0.34), body_light, Vector3.ZERO)
			_add_detail_bar(_visual_root, "HarnessRight", Vector3(0.08, 0.42, 0.034), Vector3(0.15, 1.36, -0.34), body_light, Vector3.ZERO)

func _add_penguin_head_3d() -> void:
	var style := _penguin_style()
	var head_color: Color = style.get("head", racer.palette_secondary)
	var head_dark: Color = style.get("head_dark", head_color.darkened(0.36))
	var face_color: Color = style.get("face", Color(0.96, 0.97, 1.0))
	var accent_color: Color = style.get("accent", racer.palette_primary)
	var iris_color: Color = style.get("iris", accent_color)
	var beak_color: Color = style.get("beak", Color(1.0, 0.58, 0.16))
	var eye_color: Color = style.get("eye", Color(0.02, 0.025, 0.03))
	var name_id: String = racer.display_name.to_lower()

	_driver_head_root = Node3D.new()
	_driver_head_root.name = "PenguinHead3D"
	_driver_head_root.position = Vector3(0, 1.94, -0.05) + racer.head_offset
	_driver_head_root.scale = Vector3.ONE * racer.head_scale
	_visual_root.add_child(_driver_head_root)

	_add_scaled_sphere(_driver_head_root, "HeadCore", 0.48, Vector3(0, 0.00, 0.02), Vector3(1.04, 1.0, 1.02), head_dark, 0.50)
	_add_scaled_sphere(_driver_head_root, "HeadFrontVolume", 0.41, Vector3(0, -0.01, -0.13), Vector3(1.04, 0.95, 0.88), head_color, 0.48)
	_add_scaled_sphere(_driver_head_root, "FaceMask", 0.34, Vector3(0, -0.03, -0.48), Vector3(1.06, 0.86, 0.14), face_color, 0.42)
	_add_scaled_sphere(_driver_head_root, "LeftFaceCheek", 0.21, Vector3(-0.23, -0.03, -0.43), Vector3(0.82, 1.08, 0.16), face_color, 0.45)
	_add_scaled_sphere(_driver_head_root, "RightFaceCheek", 0.21, Vector3(0.23, -0.03, -0.43), Vector3(0.82, 1.08, 0.16), face_color, 0.45)
	_add_scaled_sphere(_driver_head_root, "RearCrown", 0.28, Vector3(0, 0.04, 0.39), Vector3(1.10, 0.76, 0.24), head_color.lightened(0.04), 0.54)
	_add_scaled_sphere(_driver_head_root, "RearLowerFeathers", 0.20, Vector3(0, -0.17, 0.45), Vector3(1.18, 0.56, 0.16), head_dark.lightened(0.08), 0.64)
	_add_scaled_sphere(_driver_head_root, "RearLeftDepth", 0.18, Vector3(-0.25, -0.04, 0.33), Vector3(0.74, 1.0, 0.26), head_color.lightened(0.08), 0.58)
	_add_scaled_sphere(_driver_head_root, "RearRightShade", 0.18, Vector3(0.26, -0.02, 0.34), Vector3(0.78, 1.0, 0.26), head_dark.lightened(0.06), 0.68)
	_add_detail_bar(_driver_head_root, "RearFeatherLineLeft", Vector3(0.18, 0.018, 0.018), Vector3(-0.13, -0.17, 0.49), head_color.darkened(0.2), Vector3(0, 0.38, -0.34))
	_add_detail_bar(_driver_head_root, "RearFeatherLineRight", Vector3(0.18, 0.018, 0.018), Vector3(0.13, -0.17, 0.49), head_dark.darkened(0.12), Vector3(0, -0.38, 0.34))
	_add_detail_bar(_driver_head_root, "RearSoftHighlight", Vector3(0.20, 0.02, 0.014), Vector3(-0.16, 0.24, 0.43), head_color.lightened(0.22), Vector3(0, 0.18, -0.22))

	_add_eye(_driver_head_root, "Left", Vector3(-0.15, 0.06, -0.54), iris_color, eye_color)
	_add_eye(_driver_head_root, "Right", Vector3(0.15, 0.06, -0.54), iris_color, eye_color)
	_add_cone(_driver_head_root, "Beak", 0.086, 0.24, Vector3(0, -0.075, -0.61), beak_color, Vector3(-PI * 0.5, 0, 0))
	_add_scaled_sphere(_driver_head_root, "LowerBeak", 0.058, Vector3(0, -0.125, -0.535), Vector3(1.14, 0.42, 0.42), beak_color.darkened(0.18), 0.70)

	_add_penguin_accessories(_driver_head_root, name_id, style)
	_add_rear_penguin_identity(_driver_head_root, name_id, style)

func _update_penguin_head() -> void:
	if _driver_head_root == null:
		return
	var target_yaw := _control_steer * 0.28
	var target_roll := -_control_steer * 0.09
	_driver_head_root.rotation.y = lerpf(_driver_head_root.rotation.y, target_yaw, 0.15)
	_driver_head_root.rotation.z = lerpf(_driver_head_root.rotation.z, target_roll, 0.15)

func _penguin_style() -> Dictionary:
	var name_key: String = racer.display_name.to_lower() if racer else ""
	match name_key:
		"poppy":
			return {
				"head": Color(0.08, 0.10, 0.11),
				"head_dark": Color(0.035, 0.045, 0.05),
				"face": Color(0.98, 0.99, 1.0),
					"accent": Color(0.16, 0.63, 0.57),
					"accent_dark": Color(0.02, 0.41, 0.35),
					"body": Color(0.32, 0.82, 0.75),
					"body_dark": Color(0.03, 0.48, 0.41),
					"body_light": Color(0.74, 0.95, 0.91),
					"flipper": Color(0.035, 0.045, 0.05),
					"beak": Color(0.96, 0.58, 0.18),
					"eye": Color(0.08, 0.09, 0.1)
				}
		"penny":
			return {
				"head": Color(0.09, 0.095, 0.105),
				"head_dark": Color(0.035, 0.04, 0.045),
				"face": Color(0.99, 0.99, 1.0),
					"accent": Color(0.12, 0.62, 0.56),
					"accent_dark": Color(0.06, 0.42, 0.38),
					"body": Color(0.98, 0.98, 0.96),
					"body_dark": Color(0.86, 0.88, 0.90),
					"body_light": Color(0.72, 0.58, 0.72),
					"flipper": Color(0.04, 0.045, 0.05),
					"beak": Color(0.96, 0.58, 0.17),
					"eye": Color(0.18, 0.21, 0.21)
				}
		"pax":
			return {
				"head": Color(0.29, 0.72, 0.70),
				"head_dark": Color(0.08, 0.39, 0.38),
				"face": Color(0.99, 1.0, 1.0),
					"accent": Color(0.94, 0.44, 0.66),
					"accent_dark": Color(0.72, 0.18, 0.47),
					"body": Color(0.96, 0.52, 0.70),
					"body_dark": Color(0.16, 0.48, 0.75),
					"body_light": Color(1.0, 0.70, 0.83),
					"flipper": Color(0.05, 0.06, 0.065),
					"beak": Color(0.96, 0.58, 0.17),
					"eye": Color(0.07, 0.075, 0.085)
				}
		"puffy":
			return {
				"head": Color(0.36, 0.38, 0.41),
				"head_dark": Color(0.20, 0.22, 0.24),
				"face": Color(0.96, 0.97, 0.99),
					"accent": Color(0.92, 0.75, 0.12),
					"accent_dark": Color(0.64, 0.49, 0.08),
					"body": Color(0.91, 0.48, 0.21),
					"body_dark": Color(0.63, 0.29, 0.10),
					"body_light": Color(1.0, 0.98, 0.92),
					"flipper": Color(0.20, 0.22, 0.24),
					"iris": Color(0.25, 0.74, 0.72),
					"beak": Color(0.90, 0.51, 0.18),
					"eye": Color(0.02, 0.06, 0.06)
				}
		_:
			return {
				"head": Color(0.12, 0.13, 0.15),
				"head_dark": Color(0.05, 0.055, 0.065),
				"face": Color(0.96, 0.97, 1.0),
					"accent": Color(0.14, 0.86, 0.78),
					"accent_dark": Color(0.08, 0.54, 0.50),
					"body": Color(0.65, 0.34, 0.19),
					"body_dark": Color(0.43, 0.22, 0.12),
					"body_light": Color(0.88, 0.68, 0.55),
					"flipper": Color(0.03, 0.035, 0.04),
					"beak": Color(0.88, 0.51, 0.16),
					"eye": Color(0.02, 0.025, 0.03)
				}

func _add_penguin_accessories(parent: Node3D, name_id: String, style: Dictionary) -> void:
	var head_color: Color = style.get("head", Color(0.12, 0.13, 0.15))
	var head_dark: Color = style.get("head_dark", Color(0.04, 0.04, 0.05))
	var accent_color: Color = style.get("accent", racer.palette_primary)
	var accent_dark: Color = style.get("accent_dark", accent_color.darkened(0.35))
	match name_id.to_lower():
		"poppy":
			_add_glasses(parent, accent_color)
			_add_head_tuft(parent, Vector3(-0.07, 0.37, -0.04), Vector3(0.18, 0.38, 0.12), head_dark, Vector3(0.18, 0.0, -0.52))
			_add_head_tuft(parent, Vector3(0.12, 0.36, -0.02), Vector3(0.16, 0.34, 0.12), head_dark, Vector3(0.1, 0.0, 0.46))
		"penny":
			_add_glasses(parent, accent_color)
			_add_detail_bar(parent, "Headband", Vector3(0.58, 0.025, 0.035), Vector3(0.0, 0.26, -0.10), Color(0.74, 0.57, 0.72), Vector3(0.04, 0, -0.04))
			_add_flower(parent, Vector3(-0.25, 0.33, -0.19))
		"pax":
			_add_headphones(parent, accent_color, accent_dark)
			_add_glasses(parent, Color(0.34, 0.17, 0.42))
			_add_head_tuft(parent, Vector3(-0.18, 0.35, -0.05), Vector3(0.18, 0.38, 0.13), head_color.lightened(0.05), Vector3(0.22, 0.0, -0.68))
			_add_head_tuft(parent, Vector3(0.02, 0.38, -0.04), Vector3(0.17, 0.38, 0.13), head_color, Vector3(0.10, 0.0, -0.12))
			_add_head_tuft(parent, Vector3(0.20, 0.34, -0.02), Vector3(0.16, 0.32, 0.12), head_color.darkened(0.05), Vector3(0.16, 0.0, 0.58))
		"puffy":
			_add_hardhat(parent, accent_color, accent_dark)
			_add_detail_bar(parent, "PuffyBrowLeft", Vector3(0.09, 0.014, 0.018), Vector3(-0.15, 0.17, -0.565), head_dark.lightened(0.25), Vector3(0, 0, 0.08))
			_add_detail_bar(parent, "PuffyBrowRight", Vector3(0.09, 0.014, 0.018), Vector3(0.15, 0.17, -0.565), head_dark.lightened(0.25), Vector3(0, 0, -0.08))
		_:
			_add_head_tuft(parent, Vector3(-0.02, 0.37, -0.02), Vector3(0.16, 0.38, 0.12), head_dark, Vector3(0.18, 0.0, -0.24))
			_add_head_tuft(parent, Vector3(0.15, 0.35, -0.02), Vector3(0.15, 0.34, 0.11), head_dark, Vector3(0.18, 0.0, 0.55))
			_add_detail_bar(parent, "PranksyBrowLeft", Vector3(0.11, 0.014, 0.018), Vector3(-0.15, 0.18, -0.565), head_dark, Vector3(0, 0, 0.18))
			_add_detail_bar(parent, "PranksyBrowRight", Vector3(0.11, 0.014, 0.018), Vector3(0.15, 0.18, -0.565), head_dark, Vector3(0, 0, -0.18))

func _add_rear_penguin_identity(parent: Node3D, name_id: String, style: Dictionary) -> void:
	var head_color: Color = style.get("head", Color(0.12, 0.13, 0.15))
	var head_dark: Color = style.get("head_dark", Color(0.04, 0.04, 0.05))
	var accent_color: Color = style.get("accent", racer.palette_primary)
	var accent_dark: Color = style.get("accent_dark", accent_color.darkened(0.35))
	match name_id.to_lower():
		"pranksy":
			_add_head_tuft(parent, Vector3(-0.12, 0.38, 0.16), Vector3(0.18, 0.34, 0.12), head_dark, Vector3(-0.12, 0.36, -0.48))
			_add_head_tuft(parent, Vector3(0.08, 0.38, 0.18), Vector3(0.17, 0.32, 0.11), head_dark, Vector3(-0.10, -0.32, 0.44))
			_add_detail_bar(parent, "RearCoatCollar", Vector3(0.32, 0.035, 0.026), Vector3(0, -0.42, 0.39), style.get("body_light", Color(0.88, 0.68, 0.55)), Vector3(0.0, 0.0, 0.0))
		"poppy":
			_add_head_tuft(parent, Vector3(-0.08, 0.40, 0.17), Vector3(0.19, 0.36, 0.13), head_dark, Vector3(-0.12, 0.28, -0.54))
			_add_head_tuft(parent, Vector3(0.13, 0.39, 0.18), Vector3(0.18, 0.34, 0.12), head_dark, Vector3(-0.10, -0.30, 0.54))
			_add_detail_bar(parent, "RearPoloCollar", Vector3(0.34, 0.032, 0.026), Vector3(0, -0.38, 0.41), accent_dark, Vector3.ZERO)
		"penny":
			_add_detail_bar(parent, "RearHeadband", Vector3(0.48, 0.03, 0.03), Vector3(0.0, 0.25, 0.39), Color(0.74, 0.57, 0.72), Vector3(0.05, 0, 0))
			_add_flower(parent, Vector3(-0.24, 0.31, 0.24))
			_add_detail_bar(parent, "RearLabCollar", Vector3(0.34, 0.032, 0.026), Vector3(0, -0.39, 0.41), Color(0.92, 0.92, 0.9), Vector3.ZERO)
		"pax":
			_add_detail_bar(parent, "RearHeadphoneBand", Vector3(0.52, 0.032, 0.035), Vector3(0, 0.36, 0.16), accent_color, Vector3(0.20, 0, 0))
			_add_head_tuft(parent, Vector3(-0.16, 0.37, 0.18), Vector3(0.18, 0.34, 0.12), head_color.lightened(0.04), Vector3(-0.14, 0.28, -0.58))
			_add_head_tuft(parent, Vector3(0.06, 0.40, 0.18), Vector3(0.17, 0.36, 0.12), head_color, Vector3(-0.12, -0.05, 0.04))
			_add_head_tuft(parent, Vector3(0.22, 0.36, 0.16), Vector3(0.16, 0.30, 0.11), head_color.darkened(0.05), Vector3(-0.13, -0.28, 0.55))
		"puffy":
			_add_detail_bar(parent, "HardhatRearBand", Vector3(0.58, 0.035, 0.034), Vector3(0, 0.28, 0.30), accent_dark, Vector3.ZERO)
			_add_scaled_sphere(parent, "RearHelmetRivet", 0.032, Vector3(0.22, 0.31, 0.36), Vector3(1.0, 1.0, 0.28), accent_color.lightened(0.16), 0.35)
		_:
			pass

func _add_eye(parent: Node3D, side_name: String, pos: Vector3, iris_color: Color, pupil_color: Color) -> void:
	_add_scaled_sphere(parent, "%sEyeRim" % side_name, 0.088, pos + Vector3(0, 0, 0.006), Vector3(1.0, 1.15, 0.16), iris_color, 0.34)
	_add_scaled_sphere(parent, "%sEyeWhite" % side_name, 0.071, pos + Vector3(0, 0, -0.010), Vector3(1.0, 1.16, 0.16), Color(0.98, 1.0, 1.0), 0.34)
	_add_scaled_sphere(parent, "%sEyeIris" % side_name, 0.046, pos + Vector3(0, 0, -0.038), Vector3(0.82, 1.0, 0.13), iris_color, 0.30)
	_add_scaled_sphere(parent, "%sEyePupil" % side_name, 0.027, pos + Vector3(0, 0, -0.062), Vector3(0.78, 1.0, 0.11), pupil_color, 0.26)
	_add_scaled_sphere(parent, "%sEyeHighlight" % side_name, 0.012, pos + Vector3(-0.018, 0.025, -0.078), Vector3(0.8, 0.8, 0.10), Color(1.0, 1.0, 1.0), 0.20)

func _add_glasses(parent: Node3D, ring_color: Color) -> void:
	for x: float in [-0.15, 0.15]:
		_add_scaled_sphere(parent, "GlassesRing", 0.107, Vector3(x, 0.06, -0.555), Vector3(1.02, 1.10, 0.14), ring_color, 0.38)
		_add_scaled_sphere(parent, "GlassesLens", 0.080, Vector3(x, 0.06, -0.58), Vector3(1.0, 1.08, 0.08), Color(0.94, 1.0, 0.98, 0.56), 0.16)
	_add_detail_bar(parent, "GlassesBridge", Vector3(0.13, 0.018, 0.02), Vector3(0, 0.06, -0.61), ring_color, Vector3.ZERO)

func _add_headphones(parent: Node3D, accent_color: Color, accent_dark: Color) -> void:
	for x: float in [-0.42, 0.42]:
		_add_scaled_cylinder(parent, "HeadphoneCup", 0.12, 0.08, Vector3(x, 0.04, -0.02), accent_color, Vector3(0, 0, PI * 0.5), Vector3(1.0, 1.0, 1.0), 0.48)
		_add_scaled_sphere(parent, "HeadphonePad", 0.082, Vector3(x * 0.99, 0.04, -0.02), Vector3(0.52, 1.0, 1.0), accent_dark, 0.62)
	_add_detail_bar(parent, "HeadphoneBandLeft", Vector3(0.31, 0.028, 0.036), Vector3(-0.18, 0.38, -0.02), accent_color, Vector3(0.0, 0.0, -0.48))
	_add_detail_bar(parent, "HeadphoneBandRight", Vector3(0.31, 0.028, 0.036), Vector3(0.18, 0.38, -0.02), accent_color, Vector3(0.0, 0.0, 0.48))

func _add_hardhat(parent: Node3D, helmet_color: Color, helmet_dark: Color) -> void:
	_add_scaled_sphere(parent, "HardhatDome", 0.37, Vector3(0, 0.32, -0.02), Vector3(1.1, 0.38, 0.90), helmet_color, 0.5)
	_add_scaled_cylinder(parent, "HardhatBrim", 0.40, 0.055, Vector3(0, 0.23, -0.01), helmet_color, Vector3.ZERO, Vector3(1.18, 1.0, 0.88), 0.52)
	_add_detail_bar(parent, "HardhatRidge", Vector3(0.04, 0.18, 0.035), Vector3(0, 0.36, -0.05), helmet_dark.lightened(0.08), Vector3.ZERO)
	_add_scaled_sphere(parent, "HardhatLamp", 0.07, Vector3(0, 0.34, -0.34), Vector3(1.0, 1.0, 0.28), Color(1.0, 0.96, 0.46), 0.25)

func _add_flower(parent: Node3D, center: Vector3) -> void:
	var petal_color := Color(0.80, 0.80, 1.0)
	for offset: Vector3 in [Vector3(0, 0.038, 0), Vector3(0.038, 0, 0), Vector3(0, -0.038, 0), Vector3(-0.038, 0, 0), Vector3(0.028, 0.028, 0)]:
		_add_scaled_sphere(parent, "FlowerPetal", 0.034, center + offset, Vector3(1.0, 1.0, 0.32), petal_color, 0.35)
	_add_scaled_sphere(parent, "FlowerCenter", 0.019, center + Vector3(0, 0, -0.016), Vector3(1.0, 1.0, 0.28), Color(0.57, 0.71, 1.0), 0.28)

func _add_head_tuft(parent: Node3D, pos: Vector3, node_scale: Vector3, color: Color, rotation_value: Vector3) -> void:
	var tuft := ProceduralAssets.capsule(parent, "HeadTuft", 0.055, 0.34, pos, color)
	tuft.scale = node_scale
	tuft.rotation = rotation_value

func _add_scaled_sphere(parent: Node3D, node_name: String, radius: float, pos: Vector3, node_scale: Vector3, color: Color, roughness: float = 0.72) -> MeshInstance3D:
	var node := ProceduralAssets.sphere(parent, node_name, radius, pos, color)
	node.scale = node_scale
	node.set_surface_override_material(0, ProceduralAssets.material(color, roughness))
	return node

func _add_scaled_cylinder(parent: Node3D, node_name: String, radius: float, depth: float, pos: Vector3, color: Color, rotation_value: Vector3 = Vector3.ZERO, node_scale: Vector3 = Vector3.ONE, roughness: float = 0.72) -> MeshInstance3D:
	var node := ProceduralAssets.cylinder(parent, node_name, radius, depth, pos, color, 28)
	node.rotation = rotation_value
	node.scale = node_scale
	node.set_surface_override_material(0, ProceduralAssets.material(color, roughness))
	return node

func _add_cone(parent: Node3D, node_name: String, radius: float, depth: float, pos: Vector3, color: Color, rotation_value: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = depth
	mesh.radial_segments = 24
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.position = pos
	node.rotation = rotation_value
	node.set_surface_override_material(0, ProceduralAssets.material(color, 0.58))
	parent.add_child(node)
	return node

func _add_detail_bar(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, color: Color, rotation_value: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := ProceduralAssets.box(parent, node_name, size, pos, color)
	node.rotation = rotation_value
	node.set_surface_override_material(0, ProceduralAssets.material(color, 0.66))
	return node

func _add_driver_face() -> void:
	var eye_color := Color(0.03, 0.035, 0.045)
	ProceduralAssets.sphere(_visual_root, "LeftEye", 0.045, Vector3(-0.12, 2.02, -0.35), eye_color)
	ProceduralAssets.sphere(_visual_root, "RightEye", 0.045, Vector3(0.12, 2.02, -0.35), eye_color)
	ProceduralAssets.box(_visual_root, "Smile", Vector3(0.18, 0.025, 0.025), Vector3(0, 1.88, -0.38), Color(0.2, 0.04, 0.05))
	ProceduralAssets.box(_visual_root, "BrowLeft", Vector3(0.12, 0.025, 0.025), Vector3(-0.12, 2.11, -0.35), racer.palette_primary.darkened(0.22)).rotation.z = 0.18
	ProceduralAssets.box(_visual_root, "BrowRight", Vector3(0.12, 0.025, 0.025), Vector3(0.12, 2.11, -0.35), racer.palette_primary.darkened(0.22)).rotation.z = -0.18
	var cap := ProceduralAssets.cylinder(_visual_root, "DriverCap", 0.28, 0.16, Vector3(0, 2.25, -0.03), racer.palette_primary, 18)
	cap.scale.z = 0.72
	ProceduralAssets.box(_visual_root, "CapBrim", Vector3(0.36, 0.06, 0.18), Vector3(0, 2.17, -0.31), racer.palette_primary.darkened(0.08))
