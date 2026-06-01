extends Control

const AppStyle = preload("res://scripts/ui/app_style.gd")
const ProceduralAssets = preload("res://scripts/core/procedural_assets.gd")
const KART_SCENE := preload("res://scenes/vehicles/kart.tscn")

var racers: Array[Resource] = []
var karts: Array[Resource] = []
var selected_racer: int = 0
var selected_kart: int = 0
var stats_label: Label
var driver_name_label: Label
var driver_mood_label: Label
var driver_portrait: TextureRect
var driver_card: PanelContainer
var showroom_root: Node3D
var preview_kart: Node3D

func _ready() -> void:
	MusicPlayer.play_menu()
	_load_data()
	_build_garage()
	_refresh()

func _process(delta: float) -> void:
	if showroom_root:
		showroom_root.rotate_y(delta * 0.9)

func _load_data() -> void:
	racers.clear()
	karts.clear()
	for path: String in GameState.RACERS:
		racers.append(load(path))
	for path: String in GameState.KARTS:
		karts.append(load(path))
	selected_racer = max(GameState.RACERS.find(GameState.selected_racer_path), 0)
	selected_kart = max(GameState.KARTS.find(GameState.selected_kart_path), 0)

func _build_garage() -> void:
	anchors_preset = Control.PRESET_FULL_RECT
	var bg := ColorRect.new()
	bg.color = Color(0.78, 0.91, 1.0)
	bg.anchors_preset = Control.PRESET_FULL_RECT
	add_child(bg)
	_add_floor()
	var root := HBoxContainer.new()
	root.anchor_left = 0.05
	root.anchor_top = 0.06
	root.anchor_right = 0.95
	root.anchor_bottom = 0.94
	root.add_theme_constant_override("separation", 18)
	add_child(root)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(405, 0)
	left.add_theme_constant_override("separation", 10)
	root.add_child(left)
	var title := Label.new()
	title.text = "Garage"
	AppStyle.apply_label(title, 58)
	left.add_child(title)
	_build_driver_card(left)
	stats_label = _label("")
	left.add_child(stats_label)
	left.add_child(_make_button("Start Race", AppStyle.RALLY_RED, func() -> void:
		_commit_selection()
		GameState.start_race()
	))
	left.add_child(_make_button("Main Menu", AppStyle.INK, func() -> void:
		_commit_selection()
		GameState.go_to_menu()
	))
	var preview_panel := AppStyle.make_panel(root, AppStyle.CARD, 32)
	preview_panel.custom_minimum_size = Vector2(475, 430)
	var viewport_container := SubViewportContainer.new()
	viewport_container.stretch = true
	viewport_container.custom_minimum_size = Vector2(445, 400)
	preview_panel.add_child(viewport_container)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(720, 560)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(viewport)
	_build_showroom(viewport)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(405, 0)
	right.add_theme_constant_override("separation", 20)
	root.add_child(right)
	right.add_child(_section_label("Characters"))
	var racer_grid := GridContainer.new()
	racer_grid.columns = 2
	racer_grid.add_theme_constant_override("h_separation", 10)
	racer_grid.add_theme_constant_override("v_separation", 10)
	right.add_child(racer_grid)
	for i: int in racers.size():
		var idx := i
		racer_grid.add_child(_make_racer_button(racers[i], func() -> void:
			selected_racer = idx
			_refresh()
		))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(1, 18)
	right.add_child(spacer)
	right.add_child(_section_label("Karts"))
	var kart_grid := GridContainer.new()
	kart_grid.columns = 2
	kart_grid.add_theme_constant_override("h_separation", 10)
	kart_grid.add_theme_constant_override("v_separation", 10)
	right.add_child(kart_grid)
	for i: int in karts.size():
		var idx := i
		kart_grid.add_child(_make_button(karts[i].display_name, karts[i].primary_color, func() -> void:
			selected_kart = idx
			_refresh()
		))

func _build_showroom(viewport: SubViewport) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(1.0, 0.95, 0.74)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.96, 0.86)
	env.ambient_light_energy = 0.85
	world.environment = env
	viewport.add_child(world)
	showroom_root = Node3D.new()
	showroom_root.name = "RotatingKartShowroom"
	viewport.add_child(showroom_root)
	var floor := MeshInstance3D.new()
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = 2.55
	floor_mesh.bottom_radius = 2.55
	floor_mesh.height = 0.16
	floor_mesh.radial_segments = 48
	floor.mesh = floor_mesh
	floor.position.y = -0.12
	floor.set_surface_override_material(0, ProceduralAssets.material(AppStyle.SKY_BLUE.lightened(0.38)))
	viewport.add_child(floor)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-42, -28, 0)
	light.light_energy = 2.2
	viewport.add_child(light)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.46, 6.15)
	camera.fov = 42.0
	camera.current = true
	viewport.add_child(camera)
	camera.look_at(Vector3(0, 0.50, 0), Vector3.UP)

func _add_floor() -> void:
	for i: int in range(14):
		var tile := ColorRect.new()
		tile.color = AppStyle.alpha([AppStyle.RALLY_RED, AppStyle.TURBO_YELLOW, AppStyle.SKY_BLUE, AppStyle.LEAF_GREEN][i % 4], 0.72)
		tile.position = Vector2(40 + i * 92, 610 + sin(float(i) * 0.8) * 22)
		tile.size = Vector2(78, 44)
		tile.rotation = -0.2 + float(i % 4) * 0.12
		add_child(tile)

func _refresh() -> void:
	var racer := racers[selected_racer]
	var kart := karts[selected_kart]
	GameState.selected_racer_path = GameState.RACERS[selected_racer]
	GameState.selected_kart_path = GameState.KARTS[selected_kart]
	driver_name_label.text = racer.display_name
	driver_mood_label.text = "%s driver" % racer.animation_mood.capitalize()
	driver_portrait.texture = racer.portrait_icon
	if driver_card:
		driver_card.add_theme_stylebox_override("panel", AppStyle.panel_style(racer.palette_primary.lightened(0.46), 30, racer.palette_secondary, 3))
	stats_label.text = "%s\n• Speed %.0f\n• Acceleration %.0f\n• Handling %.1f\n• Boost %.0f" % [kart.display_name, kart.max_speed, kart.acceleration, kart.handling, kart.boost_power]
	_refresh_showroom_kart(racer, kart)

func _refresh_showroom_kart(racer: Resource, kart: Resource) -> void:
	if showroom_root == null:
		return
	if preview_kart:
		preview_kart.queue_free()
	preview_kart = KART_SCENE.instantiate()
	preview_kart.racer = racer
	preview_kart.kart_stats = kart.duplicate(true)
	preview_kart.kart_stats.primary_color = kart.primary_color
	preview_kart.kart_stats.secondary_color = kart.secondary_color
	preview_kart.is_player = false
	preview_kart.show_driver = false
	showroom_root.rotation = Vector3.ZERO
	showroom_root.add_child(preview_kart)
	preview_kart.position = Vector3(0, 0, 0)
	preview_kart.rotation_degrees = Vector3(0, 180, 0)
	preview_kart.set_physics_process(false)

func _commit_selection() -> void:
	GameState.selected_racer_path = GameState.RACERS[selected_racer]
	GameState.selected_kart_path = GameState.KARTS[selected_kart]

func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(390, 128)
	AppStyle.apply_label(label, 22)
	return label

func _build_driver_card(parent: Node) -> void:
	driver_card = AppStyle.make_panel(parent, AppStyle.CARD_BLUE, 30)
	driver_card.custom_minimum_size = Vector2(390, 206)
	var card_root := HBoxContainer.new()
	card_root.add_theme_constant_override("separation", 16)
	driver_card.add_child(card_root)
	var portrait_panel := PanelContainer.new()
	portrait_panel.custom_minimum_size = Vector2(154, 174)
	portrait_panel.add_theme_stylebox_override("panel", AppStyle.panel_style(Color(1, 1, 1, 0.68), 26, Color(1, 1, 1, 0.92), 2))
	card_root.add_child(portrait_panel)
	driver_portrait = TextureRect.new()
	driver_portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	driver_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	driver_portrait.custom_minimum_size = Vector2(146, 166)
	portrait_panel.add_child(driver_portrait)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_root.add_child(info)
	driver_name_label = Label.new()
	AppStyle.apply_title(driver_name_label, 38)
	driver_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(driver_name_label)
	driver_mood_label = Label.new()
	AppStyle.apply_label(driver_mood_label, 22)
	info.add_child(driver_mood_label)
	var swatches := HBoxContainer.new()
	swatches.add_theme_constant_override("separation", 7)
	info.add_child(swatches)
	for i: int in range(4):
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(30, 10)
		dot.color = AppStyle.alpha([AppStyle.RALLY_RED, AppStyle.TURBO_YELLOW, AppStyle.SKY_BLUE, AppStyle.LEAF_GREEN][i], 0.88)
		swatches.add_child(dot)

func _section_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	AppStyle.apply_label(label, 28)
	return label

func _make_button(text: String, color: Color, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(188, 54)
	AppStyle.apply_button(button, color)
	button.pressed.connect(callback)
	return button

func _make_racer_button(racer: Resource, callback: Callable) -> Button:
	var button := _make_button(racer.display_name, racer.palette_primary, callback)
	button.custom_minimum_size = Vector2(202, 74)
	if racer.portrait_icon:
		button.icon = racer.portrait_icon
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_constant_override("h_separation", 8)
	return button
