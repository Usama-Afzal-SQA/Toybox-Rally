extends Node3D
class_name ToyboxTrack

const ProceduralAssets = preload("res://scripts/core/procedural_assets.gd")

@export var road_width: float = 16.0
@export var wall_height: float = 0.55
@export var lap_count: int = 3
@export var track_resource: Resource

var path_points: Array[Vector3] = []
var sample_points: Array[Vector3] = []
var checkpoint_count: int = 8
var total_length: float = 1.0
var coin_spawn_points: Array[Vector3] = []
var boost_pads: Array[Area3D] = []
var checkpoint_areas: Array[Area3D] = []
var road_color := Color(0.92, 0.79, 0.48)
var curb_color := Color(0.94, 0.12, 0.18)
var terrain_color := Color(0.31, 0.7, 0.38)
var sky_color := Color(0.54, 0.79, 0.96)

func _ready() -> void:
	if track_resource == null:
		track_resource = preload("res://resources/tracks/toybox_rally.tres")
	_apply_track_theme()
	_sample_smooth_path()
	_calculate_length()
	_build_environment()
	_build_road()
	_build_checkpoints()
	_build_coin_spawns()
	_build_boost_pads()
	_build_obstacles()
	_build_props()

func _apply_track_theme() -> void:
	lap_count = track_resource.lap_count
	match track_resource.track_id:
		"candy_canyon":
			road_color = Color(1.0, 0.73, 0.86)
			curb_color = Color(0.98, 0.22, 0.54)
			terrain_color = Color(0.72, 0.92, 0.76)
			sky_color = Color(0.95, 0.82, 1.0)
			path_points = [
				Vector3(0, 0, 50), Vector3(40, 0, 44), Vector3(62, 0, 14),
				Vector3(44, 0, -28), Vector3(10, 0, -54), Vector3(-34, 0, -48),
				Vector3(-62, 0, -12), Vector3(-42, 0, 36)
			]
		"neon_desk":
			road_color = Color(0.18, 0.19, 0.24)
			curb_color = Color(0.12, 0.58, 1.0)
			terrain_color = Color(0.13, 0.16, 0.25)
			sky_color = Color(0.08, 0.09, 0.16)
			path_points = [
				Vector3(0, 0, 54), Vector3(36, 0, 48), Vector3(64, 0, 10),
				Vector3(42, 0, -20), Vector3(60, 0, -52), Vector3(4, 0, -60),
				Vector3(-54, 0, -34), Vector3(-62, 0, 12), Vector3(-30, 0, 45)
			]
		_:
			road_color = Color(0.92, 0.79, 0.48)
			curb_color = Color(0.94, 0.12, 0.18)
			terrain_color = Color(0.31, 0.7, 0.38)
			sky_color = Color(0.54, 0.79, 0.96)
			path_points = [
				Vector3(0, 0, 50), Vector3(44, 0, 42), Vector3(64, 0, 0),
				Vector3(44, 0, -42), Vector3(0, 0, -50), Vector3(-44, 0, -42),
				Vector3(-64, 0, 0), Vector3(-44, 0, 42)
			]
	checkpoint_count = path_points.size()

func _sample_smooth_path() -> void:
	sample_points.clear()
	var subdivisions := 6
	for i: int in path_points.size():
		var p0 := path_points[(i - 1 + path_points.size()) % path_points.size()]
		var p1 := path_points[i]
		var p2 := path_points[(i + 1) % path_points.size()]
		var p3 := path_points[(i + 2) % path_points.size()]
		for step: int in subdivisions:
			sample_points.append(_catmull_rom(p0, p1, p2, p3, float(step) / float(subdivisions)))

func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return (p1 * 2.0 + (p2 - p0) * t + (p0 * 2.0 - p1 * 5.0 + p2 * 4.0 - p3) * t2 + (-p0 + p1 * 3.0 - p2 * 3.0 + p3) * t3) * 0.5

func _calculate_length() -> void:
	total_length = 0.0
	for i: int in sample_points.size():
		total_length += sample_points[i].distance_to(sample_points[(i + 1) % sample_points.size()])

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky_color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = sky_color.lightened(0.35)
	env.ambient_light_energy = 0.72
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "RallySun"
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	add_child(sun)
	ProceduralAssets.box(self, "TabletopBase", Vector3(160, 0.45, 136), Vector3(0, -0.36, 0), Color(0.77, 0.56, 0.34))
	ProceduralAssets.box(self, "TerrainPad", Vector3(148, 0.08, 124), Vector3(0, -0.07, 0), terrain_color)

func _build_road() -> void:
	_build_closed_strip("RoadSurface", -road_width * 0.5, road_width * 0.5, 0.045, road_color)
	_build_edge_markers()

func _build_checkpoints() -> void:
	for i: int in path_points.size():
		var current := path_points[i]
		var next := path_points[(i + 1) % path_points.size()]
		var tangent := (next - current).normalized()
		var area := Area3D.new()
		area.name = "Checkpoint_%02d" % i
		area.collision_layer = 32
		area.collision_mask = 2
		area.position = current + Vector3.UP * 1.4
		var shape := BoxShape3D.new()
		shape.size = Vector3(road_width + 2.5, 3.2, 4.2)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		area.add_child(collision)
		add_child(area)
		area.look_at(current + tangent, Vector3.UP)
		checkpoint_areas.append(area)
	checkpoint_count = checkpoint_areas.size()
	ProceduralAssets.box(self, "StartLine", Vector3(road_width, 0.08, 1.05), path_points[0] + Vector3(0, 0.16, -1.0), Color(0.98, 0.98, 0.98))

func _build_coin_spawns() -> void:
	coin_spawn_points.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(track_resource.track_id))
	for cluster: int in range(8):
		var base := rng.randf_range(0.04, 0.94)
		var lane := rng.randf_range(-road_width * 0.28, road_width * 0.28)
		var wave := rng.randf_range(0.7, 1.4)
		for j: int in range(5):
			var offset := sin(float(j) * wave) * 2.5
			coin_spawn_points.append(_point_on_track(fmod(base + float(j) * 0.009, 1.0), lane + offset) + Vector3.UP * 0.85)

func _build_boost_pads() -> void:
	for data: Array in [[0.28, 0.0], [0.64, -2.5], [0.82, 3.2]]:
		var pos := _point_on_track(float(data[0]), float(data[1]))
		var tangent := _tangent_at(float(data[0]))
		var area := Area3D.new()
		area.name = "BoostPad"
		area.collision_layer = 64
		area.collision_mask = 2
		area.position = pos + Vector3.UP * 0.25
		var shape := BoxShape3D.new()
		shape.size = Vector3(road_width * 0.42, 0.8, 3.2)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		area.add_child(collision)
		add_child(area)
		area.look_at(area.global_position + tangent, Vector3.UP)
		boost_pads.append(area)
		var visual := ProceduralAssets.box(self, "BoostPadVisual", Vector3(road_width * 0.42, 0.08, 3.2), pos + Vector3.UP * 0.18, Color(1.0, 0.72, 0.08))
		visual.look_at(visual.global_position + tangent, Vector3.UP)

func _build_obstacles() -> void:
	var obstacle_data := [[0.20, -5.6, Color(0.94, 0.12, 0.18)], [0.39, 5.2, Color(0.12, 0.58, 1.0)], [0.54, -4.4, Color(1.0, 0.78, 0.08)], [0.74, 4.8, Color(0.08, 0.72, 0.33)]]
	for data: Array in obstacle_data:
		_make_obstacle(_point_on_track(float(data[0]), float(data[1])), _tangent_at(float(data[0])), data[2])

func _make_obstacle(pos: Vector3, tangent: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "BumpableToyObstacle"
	body.collision_layer = 4
	body.collision_mask = 2
	body.position = pos + Vector3.UP * 0.8
	add_child(body)
	body.look_at(body.global_position + tangent, Vector3.UP)
	ProceduralAssets.box(body, "ObstacleBlock", Vector3(2.0, 1.6, 2.0), Vector3.ZERO, color)
	ProceduralAssets.add_collision_box(body, Vector3(2.0, 1.6, 2.0), Vector3.ZERO)

func _build_props() -> void:
	for i: int in range(16):
		var x := -70.0 + i * 9.5
		var z := -64.0 if i % 2 == 0 else 62.0
		ProceduralAssets.box(self, "TerrainBlock_%02d" % i, Vector3(3.6, 3.6, 3.6), Vector3(x, 1.75, z), Color.from_hsv(float(i) / 16.0, 0.68, 0.94))
	for i: int in range(10):
		var z := -48.0 + i * 10.5
		ProceduralAssets.cylinder(self, "SideCrayon_%02d" % i, 0.42, 8.0, Vector3(72, 0.65, z), Color.from_hsv(0.08 + float(i) / 12.0, 0.8, 0.9), 14).rotation.z = PI * 0.5
	for i: int in range(8):
		ProceduralAssets.sphere(self, "RoundedHill_%02d" % i, 2.7, Vector3(-74, 1.0, -48 + i * 14), terrain_color.lightened(0.15))

func get_checkpoint_areas() -> Array[Area3D]:
	return checkpoint_areas

func get_boost_pads() -> Array[Area3D]:
	return boost_pads

func get_ai_path() -> Array[Vector3]:
	return sample_points.duplicate()

func get_surface_multiplier(pos: Vector3) -> float:
	var dist := _distance_to_path(pos)
	if dist <= road_width * 0.5:
		return 1.0
	if dist <= road_width * 0.62:
		return 0.74
	return 0.0

func is_out_of_bounds(pos: Vector3) -> bool:
	return _distance_to_path(pos) > road_width * 0.63

func get_progress_distance(pos: Vector3) -> float:
	var best_distance := 0.0
	var best_score := INF
	var walked := 0.0
	for i: int in sample_points.size():
		var a := sample_points[i]
		var b := sample_points[(i + 1) % sample_points.size()]
		var ab := b - a
		var t := clampf((pos - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var projected := a + ab * t
		var score := projected.distance_squared_to(pos)
		if score < best_score:
			best_score = score
			best_distance = walked + ab.length() * t
		walked += ab.length()
	return best_distance

func get_respawn_transform(pos: Vector3) -> Transform3D:
	var nearest_index := _nearest_sample_index(pos)
	var a := sample_points[nearest_index]
	var b := sample_points[(nearest_index + 1) % sample_points.size()]
	var transform := Transform3D.IDENTITY
	transform.origin = a + Vector3.UP * 0.25
	transform = transform.looking_at(b + Vector3.UP * 0.25, Vector3.UP)
	return transform

func get_start_grid_transform(index: int) -> Transform3D:
	var start := path_points[0]
	var tangent := (path_points[1] - path_points[0]).normalized()
	var right := tangent.cross(Vector3.UP).normalized()
	var base := start - tangent * (5.0 + float(index) * 2.8) + right * (-4.0 + float(index) * 2.0)
	var transform := Transform3D.IDENTITY
	transform.origin = base + Vector3.UP * 0.2
	transform = transform.looking_at(base + tangent + Vector3.UP * 0.2, Vector3.UP)
	return transform

func _point_on_track(progress: float, lane_offset: float) -> Vector3:
	var index := int(progress * float(sample_points.size())) % sample_points.size()
	var a := sample_points[index]
	var b := sample_points[(index + 1) % sample_points.size()]
	var tangent := (b - a).normalized()
	var right := tangent.cross(Vector3.UP).normalized()
	return a + right * lane_offset

func _tangent_at(progress: float) -> Vector3:
	var index := int(progress * float(sample_points.size())) % sample_points.size()
	return (sample_points[(index + 1) % sample_points.size()] - sample_points[index]).normalized()

func _nearest_sample_index(pos: Vector3) -> int:
	var best_index := 0
	var best := INF
	for i: int in sample_points.size():
		var score := sample_points[i].distance_squared_to(pos)
		if score < best:
			best = score
			best_index = i
	return best_index

func _distance_to_path(pos: Vector3) -> float:
	var best := INF
	for i: int in sample_points.size():
		var a := sample_points[i]
		var b := sample_points[(i + 1) % sample_points.size()]
		var ab := b - a
		var t := clampf((pos - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var projected := a + ab * t
		best = minf(best, Vector2(projected.x, projected.z).distance_to(Vector2(pos.x, pos.z)))
	return best

func _build_closed_strip(mesh_name: String, inner_offset: float, outer_offset: float, y: float, color: Color) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var walked := 0.0
	for i: int in sample_points.size():
		var center := sample_points[i]
		var right := _right_at_index(i)
		vertices.append(center + right * inner_offset + Vector3.UP * y)
		vertices.append(center + right * outer_offset + Vector3.UP * y)
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
		uvs.append(Vector2(walked * 0.05, 0.0))
		uvs.append(Vector2(walked * 0.05, 1.0))
		walked += center.distance_to(sample_points[(i + 1) % sample_points.size()])
	for i: int in sample_points.size():
		var next := (i + 1) % sample_points.size()
		var a := i * 2
		var b := i * 2 + 1
		var c := next * 2
		var d := next * 2 + 1
		indices.append_array([a, c, b, b, c, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = mesh_name
	node.mesh = mesh
	node.set_surface_override_material(0, ProceduralAssets.material(color))
	add_child(node)

func _right_at_index(index: int) -> Vector3:
	var previous := sample_points[(index - 1 + sample_points.size()) % sample_points.size()]
	var next := sample_points[(index + 1) % sample_points.size()]
	var tangent := (next - previous).normalized()
	return tangent.cross(Vector3.UP).normalized()

func _build_edge_markers() -> void:
	var marker_count := 24
	for i: int in range(marker_count):
		var progress := float(i) / float(marker_count)
		for side: float in [-1.0, 1.0]:
			var center := _point_on_track(progress, side * road_width * 0.53)
			var tangent := _tangent_at(progress)
			var marker := ProceduralAssets.box(self, "EdgeMarker_%02d_%d" % [i, int(side)], Vector3(0.55, 0.14, 1.25), center + Vector3.UP * 0.13, curb_color if i % 2 == 0 else Color.WHITE)
			marker.look_at(marker.global_position + tangent, Vector3.UP)
