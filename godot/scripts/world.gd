extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const SAND_SHADER = preload("res://shaders/sand.gdshader")
const WATER_SHADER = preload("res://shaders/water.gdshader")
const ASPHALT_SHADER = preload("res://shaders/asphalt.gdshader")
const PLASTER_SHADER = preload("res://shaders/plaster.gdshader")
var player: CharacterBody3D
var mission_label: Label
var time_label: Label
var sun_light: DirectionalLight3D
var sky_material: ProceduralSkyMaterial
var active_environment: Environment
var coins := 120
var traffic_cars: Array[Node3D] = []
var pedestrians: Array[Node3D] = []
var vendor_stalls: Array[Node3D] = []
var palm_fronds: Array[MeshInstance3D] = []
var material_cache: Dictionary = {}
var box_mesh_cache: Dictionary = {}
var plaster_material_cache: Dictionary = {}
var world_clock := 0.0
var active_vehicle: Node3D
var vehicle_drive_speed := 0.0

func _process(delta: float) -> void:
	world_clock += delta
	_update_day_cycle()
	if Input.is_action_just_pressed("interact"):
		_interact()
	if active_vehicle != null:
		_update_player_vehicle(delta)
	for car in traffic_cars:
		var speed := float(car.get_meta("speed"))
		car.position.z += speed * delta
		for wheel in car.find_children("Wheel_*", "Node3D", true, false):
			(wheel as Node3D).rotate_x(delta * speed / 0.345)
		if car.position.z > 104.0:
			car.position.z = -64.0
		elif car.position.z < -64.0:
			car.position.z = 104.0

	for pedestrian in pedestrians:
		var pedestrian_speed := float(pedestrian.get_meta("speed"))
		pedestrian.position.z += pedestrian_speed * delta
		if pedestrian.position.z > 100.0:
			pedestrian.position.z = -58.0
		elif pedestrian.position.z < -58.0:
			pedestrian.position.z = 100.0
		var phase := float(pedestrian.get_meta("phase")) + delta * 7.5
		pedestrian.set_meta("phase", phase)
		pedestrian.position.y = absf(sin(phase * 2.0)) * 0.025
		for limb in pedestrian.get_children():
			if limb is Node3D and limb.has_meta("swing_offset"):
				(limb as Node3D).rotation.x = sin(phase + float(limb.get_meta("swing_offset"))) * 0.30

	for frond in palm_fronds:
		var phase := float(frond.get_meta("wind_phase"))
		frond.rotation.z = float(frond.get_meta("base_roll")) + sin(world_clock * 1.15 + phase) * 0.035

func _update_day_cycle() -> void:
	# One complete in-game day lasts 12 real minutes.
	var day_phase := fposmod(0.30 + world_clock / 720.0, 1.0)
	var daylight := clampf(sin(day_phase * TAU), 0.06, 1.0)
	var sun_blend := smoothstep(0.06, 0.86, daylight)

	if sun_light != null:
		sun_light.rotation_degrees = Vector3(lerp(8.0, -58.0, sun_blend), day_phase * 360.0 - 28.0, 0.0)
		sun_light.light_energy = lerp(0.05, 1.35, sun_blend)
		sun_light.light_color = Color(0.40, 0.47, 0.68).lerp(Color(1.0, 0.78, 0.56), sun_blend)
	if sky_material != null:
		sky_material.sky_top_color = Color(0.012, 0.025, 0.060).lerp(Color(0.12, 0.27, 0.39), sun_blend)
		sky_material.sky_horizon_color = Color(0.075, 0.095, 0.17).lerp(Color(0.88, 0.64, 0.39), sun_blend)
	if active_environment != null:
		active_environment.ambient_light_color = Color(0.18, 0.22, 0.32).lerp(Color(0.78, 0.70, 0.58), sun_blend)
		active_environment.ambient_light_energy = lerp(0.22, 0.72, sun_blend)
		active_environment.fog_light_color = Color(0.10, 0.13, 0.22).lerp(Color(0.78, 0.64, 0.49), sun_blend)

	if time_label != null:
		var total_minutes := int(day_phase * 24.0 * 60.0) + 360
		total_minutes = total_minutes % (24 * 60)
		var hour := total_minutes / 60
		var minute := total_minutes % 60
		time_label.text = "الوقت داخل اللعبة: %02d:%02d" % [hour, minute]

func _ready() -> void:
	_build_environment()
	_build_environment_details()
	_build_district_landmarks()
	_build_player()
	_build_hud()

func _update_player_vehicle(delta: float) -> void:
	if active_vehicle == null:
		return
	var drive_input: Vector2 = player.get_drive_input()
	var throttle: float = -drive_input.y
	var steering: float = drive_input.x
	vehicle_drive_speed = move_toward(vehicle_drive_speed, throttle * 13.0, 7.0 * delta)
	if absf(vehicle_drive_speed) > 0.05:
		active_vehicle.rotation.y += steering * delta * 1.15 * signf(vehicle_drive_speed)
		var forward := -active_vehicle.global_transform.basis.z
		active_vehicle.global_position += forward * vehicle_drive_speed * delta
		for wheel in active_vehicle.find_children("Wheel_*", "Node3D", true, false):
			(wheel as Node3D).rotate_x(-vehicle_drive_speed * delta / 0.345)
	player.global_position = active_vehicle.global_position + Vector3(0, 0.22, 0)
	if active_vehicle.global_position.x < -5.3:
		active_vehicle.global_position.x = -5.3
	elif active_vehicle.global_position.x > 5.3:
		active_vehicle.global_position.x = 5.3
	if active_vehicle.global_position.z < -65.0:
		active_vehicle.global_position.z = -65.0
	elif active_vehicle.global_position.z > 105.0:
		active_vehicle.global_position.z = 105.0

func _toggle_vehicle() -> bool:
	if player.is_driving():
		var vehicle_position := active_vehicle.global_position
		player.exit_vehicle(vehicle_position + Vector3(2.0, 0.0, 0.0))
		if active_vehicle != null:
			active_vehicle.set_meta("speed", 4.2)
			traffic_cars.append(active_vehicle)
		active_vehicle = null
		vehicle_drive_speed = 0.0
		mission_label.text = "خرجت من السيارة"
		return true

	var nearest_car: Node3D
	var nearest_distance := INF
	for car in traffic_cars:
		var distance := player.global_position.distance_to(car.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_car = car
	if nearest_car != null and nearest_distance <= 4.5:
		traffic_cars.erase(nearest_car)
		active_vehicle = nearest_car
		vehicle_drive_speed = 0.0
		player.enter_vehicle(active_vehicle)
		player.global_position = active_vehicle.global_position + Vector3(0, 0.22, 0)
		mission_label.text = "قد السيارة: الأسهم أو WASD • تفاعل للخروج"
		return true
	return false

func _build_district_landmarks() -> void:
	# A small neighborhood mosque with a courtyard, dome and minaret.
	var mosque := Node3D.new()
	mosque.position = Vector3(-75.0, 0.0, 85.0)
	add_child(mosque)
	_box(mosque, Vector3(12.0, 3.8, 10.0), Vector3(0, 1.9, 0), Color(0.82, 0.76, 0.63))
	_box(mosque, Vector3(13.0, 0.35, 11.0), Vector3(0, 3.95, 0), Color(0.48, 0.40, 0.30))
	for x in [-3.8, -1.3, 1.3, 3.8]:
		_box(mosque, Vector3(1.15, 2.0, 0.16), Vector3(x, 1.75, -5.08), Color(0.12, 0.25, 0.27), 0.35)
	var dome_mesh := SphereMesh.new()
	dome_mesh.radius = 2.35
	dome_mesh.height = 2.2
	var dome := MeshInstance3D.new()
	dome.mesh = dome_mesh
	dome.position = Vector3(0, 5.0, 0)
	dome.material_override = _material(Color(0.67, 0.58, 0.40), 0.62, 0.12)
	mosque.add_child(dome)
	var minaret := MeshInstance3D.new()
	var minaret_mesh := CylinderMesh.new()
	minaret_mesh.top_radius = 0.34
	minaret_mesh.bottom_radius = 0.58
	minaret_mesh.height = 9.0
	minaret.mesh = minaret_mesh
	minaret.position = Vector3(7.0, 4.5, 2.0)
	minaret.material_override = _material(Color(0.78, 0.70, 0.56))
	mosque.add_child(minaret)
	_box(mosque, Vector3(1.2, 0.22, 1.2), Vector3(7.0, 8.9, 2.0), Color(0.64, 0.53, 0.36))
	# Simple bus stop shelter marking a second city activity zone.
	var bus_stop := Node3D.new()
	bus_stop.position = Vector3(12.0, 0.0, -18.0)
	add_child(bus_stop)
	_box(bus_stop, Vector3(7.0, 0.18, 2.8), Vector3(0, 0.12, 0), Color(0.46, 0.42, 0.34))
	_box(bus_stop, Vector3(7.0, 0.16, 2.8), Vector3(0, 2.8, 0), Color(0.66, 0.22, 0.12))
	for x in [-3.1, 3.1]:
		_box(bus_stop, Vector3(0.14, 2.7, 0.14), Vector3(x, 1.4, 0), Color(0.30, 0.29, 0.26), 0.62)
	_box(bus_stop, Vector3(5.8, 0.9, 0.10), Vector3(0, 1.15, -1.28), Color(0.15, 0.24, 0.25), 0.42)
	_box(bus_stop, Vector3(1.0, 0.08, 0.08), Vector3(0, 2.25, -1.36), Color(0.86, 0.76, 0.57))

func _material(color: Color, roughness := 0.9, metallic := 0.0) -> StandardMaterial3D:
	var key := "%s|%.3f|%.3f" % [color.to_html(true), roughness, metallic]
	if material_cache.has(key):
		return material_cache[key] as StandardMaterial3D
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	material_cache[key] = material
	return material

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, roughness := 0.9) -> MeshInstance3D:
	var key := "%s|%s|%s" % [str(size.x), str(size.y), str(size.z)]
	var mesh: BoxMesh
	if box_mesh_cache.has(key):
		mesh = box_mesh_cache[key] as BoxMesh
	else:
		mesh = BoxMesh.new()
		mesh.size = size
		box_mesh_cache[key] = mesh
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = _material(color, roughness)
	parent.add_child(node)
	return node

func _solid_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var visual := _box(body, size, Vector3.ZERO, color)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body

func _make_shader_material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _plaster_material(color: Color) -> ShaderMaterial:
	var key := color.to_html(true)
	if plaster_material_cache.has(key):
		return plaster_material_cache[key] as ShaderMaterial
	var material := _make_shader_material(PLASTER_SHADER)
	material.set_shader_parameter("base_color", color)
	plaster_material_cache[key] = material
	return material

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.27, 0.39)
	sky_mat.sky_horizon_color = Color(0.88, 0.64, 0.39)
	sky_mat.ground_bottom_color = Color(0.24, 0.19, 0.14)
	sky_mat.ground_horizon_color = Color(0.68, 0.52, 0.37)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.70, 0.58)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 5.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.64, 0.49)
	env.fog_density = 0.0018
	world_env.environment = env
	active_environment = env
	sky_material = sky_mat
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -28, 0)
	sun.light_color = Color(1.0, 0.78, 0.56)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	sun_light = sun
	add_child(sun)

	var sand_body := _solid_box(self, Vector3(220, 1, 220), Vector3(0, -0.55, 0), Color(0.63, 0.46, 0.29))
	var sand_visual := sand_body.get_child(0) as MeshInstance3D
	sand_visual.material_override = _make_shader_material(SAND_SHADER)

	# Animated river surface: a subdivided PlaneMesh lets the shader form gentle waves.
	var river_mesh := PlaneMesh.new()
	river_mesh.size = Vector2(220.0, 25.0)
	river_mesh.subdivide_width = 64
	river_mesh.subdivide_depth = 10
	var water := MeshInstance3D.new()
	water.mesh = river_mesh
	water.position = Vector3(0, 0.075, -37.0)
	water.material_override = _make_shader_material(WATER_SHADER)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	_box(self, Vector3(220, 0.24, 3.4), Vector3(0, 0.0, -22.8), Color(0.82, 0.67, 0.46))
	_box(self, Vector3(220, 0.24, 3.4), Vector3(0, 0.0, -51.2), Color(0.82, 0.67, 0.46))
	# Asphalt road, shoulders, pavements and lane markings.
	var asphalt := _box(self, Vector3(13, 0.16, 170), Vector3(0, 0.02, 18), Color(0.15, 0.16, 0.16))
	asphalt.material_override = _make_shader_material(ASPHALT_SHADER)
	_box(self, Vector3(1.2, 0.18, 170), Vector3(-7.1, 0.03, 18), Color(0.70, 0.61, 0.46))
	_box(self, Vector3(1.2, 0.18, 170), Vector3(7.1, 0.03, 18), Color(0.70, 0.61, 0.46))
	for z in range(-60, 100, 10):
		_box(self, Vector3(0.18, 0.035, 4.2), Vector3(0, 0.115, float(z)), Color(0.92, 0.84, 0.66))
	for side in [-1.0, 1.0]:
		_box(self, Vector3(3.0, 0.2, 170), Vector3(side * 9.0, 0.0, 18), Color(0.75, 0.64, 0.49))
	# Neighborhoods: varied heights, roof parapets, doors, shaded windows and balconies.
	for i in range(8):
		for j in range(6):
			var x := -58.0 + float(i) * 16.5
			var z := -7.0 + float(j) * 17.0
			if abs(x) < 15.0:
				continue
			var h := 4.0 + float((i * 3 + j * 7) % 4) * 1.05
			_add_house(Vector3(x, 0, z), h, i, j)
	# Palm-lined riverfront.
	for i in range(22):
		var x := -86.0 + float(i) * 8.0
		_add_palm(Vector3(x, 0, -20.2))
		if i % 2 == 0:
			_add_palm(Vector3(x + 2.0, 0, -53.0))
	# Street lamps along the main road.
	for z in range(-48, 92, 24):
		_add_lamp(Vector3(-8.5, 0, float(z)))
		_add_lamp(Vector3(8.5, 0, float(z)))
	_add_vehicle(Vector3(-3.2, 0.12, -36), Color(0.72, 0.18, 0.12), 5.2)
	_add_vehicle(Vector3(3.2, 0.12, 18), Color(0.78, 0.72, 0.54), -4.4)
	_add_vehicle(Vector3(-3.2, 0.12, 70), Color(0.16, 0.27, 0.34), 4.8)
	_add_street_vendors()
	_add_pedestrians()

func _add_house(pos: Vector3, height: float, seed_x: int, seed_z: int) -> void:
	var width := 8.0 + float((seed_x + seed_z) % 3) * 1.0
	var depth := 7.2 + float(seed_z % 2) * 1.0
	var wall_colors := [Color(0.76, 0.63, 0.47), Color(0.69, 0.55, 0.40), Color(0.83, 0.72, 0.57)]
	var wall_color: Color = wall_colors[(seed_x + seed_z) % wall_colors.size()]
	var building_body := _solid_box(self, Vector3(width, height, depth), pos + Vector3(0, height * 0.5, 0), wall_color)
	var building_visual := building_body.get_child(0) as MeshInstance3D
	building_visual.material_override = _plaster_material(wall_color)
	_box(self, Vector3(width + 0.35, 0.28, depth + 0.35), pos + Vector3(0, height + 0.12, 0), Color(0.42, 0.32, 0.24))
	# Raised roof edge gives the flat-roofed Khartoum buildings a recognizable silhouette.
	_box(self, Vector3(width + 0.15, 0.48, 0.22), pos + Vector3(0, height + 0.48, -depth * 0.5), Color(0.60, 0.48, 0.36))
	_box(self, Vector3(width + 0.15, 0.48, 0.22), pos + Vector3(0, height + 0.48, depth * 0.5), Color(0.60, 0.48, 0.36))
	# Recessed-looking door and repeated dark window openings on the street-facing side.
	_box(self, Vector3(1.15, 2.15, 0.12), pos + Vector3(0, 1.08, -depth * 0.5 - 0.07), Color(0.25, 0.20, 0.16))
	for floor in range(max(1, int(height / 2.2))):
		for column in range(2):
			var wx := -width * 0.27 + float(column) * width * 0.54
			var wy := 2.05 + float(floor) * 2.0
			if wy < height - 0.3:
				_box(self, Vector3(1.15, 1.05, 0.10), pos + Vector3(wx, wy, -depth * 0.5 - 0.09), Color(0.12, 0.23, 0.27), 0.35)
				_box(self, Vector3(1.28, 0.10, 0.24), pos + Vector3(wx, wy + 0.58, -depth * 0.5 - 0.12), Color(0.46, 0.37, 0.28))
				if (seed_x + seed_z + floor + column) % 3 == 0:
					_box(self, Vector3(0.48, 0.28, 0.34), pos + Vector3(wx + 0.82, wy - 0.48, -depth * 0.5 - 0.16), Color(0.78, 0.77, 0.70), 0.72)
					_box(self, Vector3(0.32, 0.16, 0.035), pos + Vector3(wx + 0.82, wy - 0.48, -depth * 0.5 - 0.23), Color(0.24, 0.27, 0.27), 0.5)
				if column == 1 and floor == 0 and (seed_x + seed_z) % 2 == 0:
					_box(self, Vector3(1.9, 0.12, 0.72), pos + Vector3(wx, wy - 0.67, -depth * 0.5 - 0.38), Color(0.57, 0.49, 0.39))
					_box(self, Vector3(1.9, 0.09, 0.09), pos + Vector3(wx, wy - 0.18, -depth * 0.5 - 0.70), Color(0.30, 0.28, 0.25), 0.6)
					for rail_side in [-1.0, 1.0]:
						_box(self, Vector3(0.09, 0.48, 0.58), pos + Vector3(wx + rail_side * 0.91, wy - 0.40, -depth * 0.5 - 0.43), Color(0.30, 0.28, 0.25), 0.6)
	# Small exterior stair/stoop.
	_box(self, Vector3(1.8, 0.18, 0.75), pos + Vector3(0, 0.09, -depth * 0.5 - 0.38), Color(0.57, 0.48, 0.38))
	_add_rooftop_equipment(pos, width, depth, height, seed_x, seed_z)

func _add_rooftop_equipment(pos: Vector3, width: float, depth: float, height: float, seed_x: int, seed_z: int) -> void:
	if (seed_x + seed_z) % 3 != 0:
		return
	var roof := Node3D.new()
	roof.position = pos + Vector3(width * 0.24, height + 0.42, -depth * 0.10)
	add_child(roof)

	var tank_mesh := CylinderMesh.new()
	tank_mesh.top_radius = 0.40
	tank_mesh.bottom_radius = 0.46
	tank_mesh.height = 1.18
	tank_mesh.radial_segments = 20
	var tank := MeshInstance3D.new()
	tank.mesh = tank_mesh
	tank.position.y = 0.62
	tank.material_override = _material(Color(0.36, 0.44, 0.46), 0.72, 0.12)
	roof.add_child(tank)

	var lid_mesh := CylinderMesh.new()
	lid_mesh.top_radius = 0.41
	lid_mesh.bottom_radius = 0.41
	lid_mesh.height = 0.08
	var lid := MeshInstance3D.new()
	lid.mesh = lid_mesh
	lid.position.y = 1.24
	lid.material_override = _material(Color(0.25, 0.32, 0.34), 0.68, 0.18)
	roof.add_child(lid)
	_box(roof, Vector3(0.10, 0.85, 0.10), Vector3(0.30, 0.42, 0.18), Color(0.34, 0.42, 0.43), 0.68)

	var mast_mesh := CylinderMesh.new()
	mast_mesh.top_radius = 0.025
	mast_mesh.bottom_radius = 0.035
	mast_mesh.height = 0.72
	var mast := MeshInstance3D.new()
	mast.mesh = mast_mesh
	mast.position = Vector3(-width * 0.56, 0.38, depth * 0.62)
	mast.material_override = _material(Color(0.28, 0.29, 0.28), 0.58, 0.4)
	roof.add_child(mast)

	var dish_mesh := SphereMesh.new()
	dish_mesh.radius = 0.42
	dish_mesh.height = 0.14
	var dish := MeshInstance3D.new()
	dish.mesh = dish_mesh
	dish.position = Vector3(-width * 0.56, 0.78, depth * 0.62)
	dish.rotation.x = deg_to_rad(-34.0)
	dish.material_override = _material(Color(0.48, 0.50, 0.48), 0.48, 0.36)
	roof.add_child(dish)

func _add_palm(pos: Vector3) -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.19
	trunk_mesh.bottom_radius = 0.32
	trunk_mesh.height = 5.2
	var trunk := MeshInstance3D.new()
	trunk.mesh = trunk_mesh
	trunk.position = pos + Vector3(0, 2.6, 0)
	trunk.material_override = _material(Color(0.37, 0.25, 0.15))
	add_child(trunk)
	for i in range(9):
		var angle := TAU * float(i) / 9.0
		var leaf_mesh := BoxMesh.new()
		leaf_mesh.size = Vector3(0.22, 0.12, 3.6)
		var leaf := MeshInstance3D.new()
		leaf.mesh = leaf_mesh
		leaf.position = pos + Vector3(sin(angle) * 1.25, 5.0, cos(angle) * 1.25)
		leaf.rotation = Vector3(-0.28, angle, 0.18 * cos(angle))
		leaf.set_meta("base_roll", leaf.rotation.z)
		leaf.set_meta("wind_phase", angle)
		leaf.material_override = _material(Color(0.18, 0.34, 0.17))
		add_child(leaf)
		palm_fronds.append(leaf)

func _add_lamp(pos: Vector3) -> void:
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.055
	pole_mesh.bottom_radius = 0.09
	pole_mesh.height = 5.2
	var pole := MeshInstance3D.new()
	pole.mesh = pole_mesh
	pole.position = pos + Vector3(0, 2.6, 0)
	pole.material_override = _material(Color(0.19, 0.20, 0.19), 0.55, 0.45)
	add_child(pole)
	_box(self, Vector3(1.0, 0.10, 0.12), pos + Vector3(0.42, 5.05, 0), Color(0.19, 0.20, 0.19))
	_box(self, Vector3(0.42, 0.12, 0.34), pos + Vector3(0.82, 4.98, 0), Color(0.92, 0.78, 0.52), 0.35)


func _add_vehicle(pos: Vector3, paint: Color, speed: float) -> void:
	var car := Node3D.new()
	car.position = pos
	car.rotation.y = 0.0 if speed < 0.0 else PI
	car.set_meta("speed", speed)
	add_child(car)

	var vehicle_model := _create_vehicle_model()
	vehicle_model.name = "SudanSedanModel"
	car.add_child(vehicle_model)

	# Give each traffic instance a different paint color without changing shared imported resources.
	var painted_parts := ["Body_Shell", "Hood", "Trunk", "Roof", "Cabin_Frame", "Left_Window_Pillar", "Right_Window_Pillar"]
	for part_name in painted_parts:
		var paint_part := vehicle_model.find_child(part_name, true, false) as MeshInstance3D
		if paint_part == null:
			continue
		# Use the explicit override; querying mesh surfaces is unsupported by the headless dummy renderer.
		var source_material := paint_part.material_override as StandardMaterial3D
		if source_material != null:
			var instance_material := source_material.duplicate() as StandardMaterial3D
			instance_material.albedo_color = paint
			paint_part.material_override = instance_material

	traffic_cars.append(car)


func _create_vehicle_model() -> Node3D:
	var model := Node3D.new()
	model.name = "SudanSedanModel"
	_add_vehicle_part(model, "Body_Shell", Vector3(1.82, 0.58, 3.88), Vector3(0, 0.60, 0), Color(0.80, 0.72, 0.56))
	_add_vehicle_part(model, "Hood", Vector3(1.72, 0.18, 1.05), Vector3(0, 0.90, -1.36), Color(0.80, 0.72, 0.56))
	_add_vehicle_part(model, "Trunk", Vector3(1.72, 0.16, 0.72), Vector3(0, 0.91, 1.48), Color(0.80, 0.72, 0.56))
	_add_vehicle_part(model, "Cabin_Frame", Vector3(1.28, 0.72, 1.48), Vector3(0, 1.22, -0.08), Color(0.12, 0.23, 0.27), 0.24)
	_add_vehicle_part(model, "Roof", Vector3(1.24, 0.10, 1.32), Vector3(0, 1.62, -0.08), Color(0.80, 0.72, 0.56))
	for side: float in [-1.0, 1.0]:
		_add_vehicle_part(model, "Window_Pillar", Vector3(0.07, 0.72, 0.08), Vector3(side * 0.66, 1.20, -0.08), Color(0.72, 0.67, 0.55))
		_add_vehicle_part(model, "Side_Window", Vector3(0.035, 0.42, 0.68), Vector3(side * 0.81, 1.22, -0.45), Color(0.10, 0.22, 0.27), 0.22)
		_add_vehicle_part(model, "Side_Window", Vector3(0.035, 0.42, 0.58), Vector3(side * 0.81, 1.22, 0.32), Color(0.10, 0.22, 0.27), 0.22)
		_add_vehicle_part(model, "Mirror", Vector3(0.16, 0.12, 0.24), Vector3(side * 0.94, 1.16, -0.78), Color(0.18, 0.20, 0.20), 0.35)
		_add_vehicle_part(model, "Door_Handle", Vector3(0.05, 0.06, 0.18), Vector3(side * 0.93, 0.83, 0.05), Color(0.72, 0.72, 0.68), 0.3)
	_add_vehicle_part(model, "Front_Bumper", Vector3(1.80, 0.15, 0.18), Vector3(0, 0.38, -1.99), Color(0.62, 0.64, 0.62), 0.35)
	_add_vehicle_part(model, "Rear_Bumper", Vector3(1.80, 0.15, 0.18), Vector3(0, 0.38, 1.99), Color(0.62, 0.64, 0.62), 0.35)
	_add_vehicle_part(model, "Front_Grille", Vector3(0.72, 0.20, 0.05), Vector3(0, 0.66, -2.02), Color(0.12, 0.14, 0.14), 0.45)
	for side: float in [-1.0, 1.0]:
		_add_vehicle_part(model, "Headlamp", Vector3(0.34, 0.18, 0.07), Vector3(side * 0.60, 0.74, -2.01), Color(1.0, 0.88, 0.62), 0.22)
		_add_vehicle_part(model, "TailLamp", Vector3(0.32, 0.18, 0.07), Vector3(side * 0.60, 0.74, 2.01), Color(0.62, 0.08, 0.06), 0.24)
	for wheel_data in [
		["Wheel_Front_Left", Vector3(-0.92, 0.36, -1.24)],
		["Wheel_Front_Right", Vector3(0.92, 0.36, -1.24)],
		["Wheel_Rear_Left", Vector3(-0.92, 0.36, 1.25)],
		["Wheel_Rear_Right", Vector3(0.92, 0.36, 1.25)]
	]:
		var wheel := Node3D.new()
		wheel.name = wheel_data[0]
		wheel.position = wheel_data[1]
		model.add_child(wheel)
		var tyre := MeshInstance3D.new()
		var tyre_mesh := CylinderMesh.new()
		tyre_mesh.top_radius = 0.345
		tyre_mesh.bottom_radius = 0.345
		tyre_mesh.height = 0.23
		tyre_mesh.radial_segments = 24
		tyre.mesh = tyre_mesh
		tyre.rotation.z = PI / 2.0
		tyre.material_override = _material(Color(0.07, 0.075, 0.07), 0.95)
		wheel.add_child(tyre)
		var hub := MeshInstance3D.new()
		var hub_mesh := CylinderMesh.new()
		hub_mesh.top_radius = 0.14
		hub_mesh.bottom_radius = 0.14
		hub_mesh.height = 0.245
		hub.mesh = hub_mesh
		hub.rotation.z = PI / 2.0
		hub.material_override = _material(Color(0.62, 0.65, 0.64), 0.28, 0.75)
		wheel.add_child(hub)
	return model

func _add_vehicle_part(parent: Node3D, part_name: String, size: Vector3, pos: Vector3, color: Color, roughness: float = 0.82) -> void:
	var part := _box(parent, size, pos, color, roughness)
	part.name = part_name

func _add_street_vendors() -> void:
	var produce_colors := [
		Color(0.73, 0.19, 0.12),
		Color(0.88, 0.58, 0.12),
		Color(0.34, 0.48, 0.18),
		Color(0.72, 0.63, 0.36)
	]
	for side: float in [-1.0, 1.0]:
		for index in range(3):
			var z: float = -28.0 + float(index) * 34.0
			var x: float = side * 11.2
			var stall := Node3D.new()
			stall.position = Vector3(x, 0.0, z)
			add_child(stall)
			vendor_stalls.append(stall)
			_box(stall, Vector3(2.2, 1.45, 1.8), Vector3(0, 0.78, 0), Color(0.48, 0.31, 0.19))
			_box(stall, Vector3(2.55, 0.12, 2.15), Vector3(0, 1.58, 0), Color(0.72, 0.22, 0.12))
			_box(stall, Vector3(2.35, 0.12, 1.95), Vector3(0, 1.48, 0), Color(0.86, 0.75, 0.57))
			_box(stall, Vector3(2.0, 0.08, 0.12), Vector3(0, 1.05, -0.96), Color(0.30, 0.22, 0.16))
			for post_x in [-1.05, 1.05]:
				_box(stall, Vector3(0.10, 1.55, 0.10), Vector3(post_x, 0.86, 0.78), Color(0.30, 0.22, 0.15))
			for produce_index in range(4):
				var produce_color: Color = produce_colors[(produce_index + index) % produce_colors.size()]
				var produce := _box(stall, Vector3(0.40, 0.24, 0.34), Vector3(-0.70 + float(produce_index) * 0.46, 1.68, -0.34), produce_color, 0.84)
				produce.rotation.y = float(produce_index) * 0.18
			_add_stall_keeper(stall, index)

func _add_stall_keeper(stall: Node3D, variant: int) -> void:
	var keeper := Node3D.new()
	keeper.position = Vector3(0.0, 0.0, 0.58)
	stall.add_child(keeper)
	var robe_mesh := CapsuleMesh.new()
	robe_mesh.radius = 0.25
	robe_mesh.height = 1.18
	var robe := MeshInstance3D.new()
	robe.mesh = robe_mesh
	robe.position = Vector3(0.0, 1.12, 0.0)
	var robe_colors := [Color(0.72, 0.68, 0.57), Color(0.39, 0.43, 0.39), Color(0.70, 0.60, 0.47)]
	robe.material_override = _material(robe_colors[variant % robe_colors.size()], 0.94)
	keeper.add_child(robe)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.18
	head_mesh.height = 0.36
	var head := MeshInstance3D.new()
	head.mesh = head_mesh
	head.position = Vector3(0.0, 1.84, 0.0)
	head.material_override = _material(Color(0.39, 0.25, 0.17))
	keeper.add_child(head)
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.19
	cap_mesh.height = 0.10
	var cap := MeshInstance3D.new()
	cap.mesh = cap_mesh
	cap.position = Vector3(0.0, 2.0, 0.0)
	cap.material_override = _material(Color(0.87, 0.83, 0.72))
	keeper.add_child(cap)

func _add_pedestrian(pos: Vector3, clothing: Color, speed: float, phase: float) -> void:
	var person := Node3D.new()
	person.position = pos
	person.rotation.y = 0.0 if speed < 0.0 else PI
	person.set_meta("speed", speed)
	person.set_meta("phase", phase)
	add_child(person)

	var robe_mesh := CapsuleMesh.new()
	robe_mesh.radius = 0.29
	robe_mesh.height = 1.38
	var robe := MeshInstance3D.new()
	robe.mesh = robe_mesh
	robe.position = Vector3(0, 1.02, 0)
	robe.material_override = _material(clothing, 0.94)
	person.add_child(robe)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.19
	head_mesh.height = 0.38
	var head := MeshInstance3D.new()
	head.mesh = head_mesh
	head.position = Vector3(0, 1.84, 0)
	head.material_override = _material(Color(0.39, 0.25, 0.17))
	person.add_child(head)

	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.205
	cap_mesh.height = 0.14
	var cap := MeshInstance3D.new()
	cap.mesh = cap_mesh
	cap.position = Vector3(0, 2.00, 0)
	cap.material_override = _material(Color(0.83, 0.79, 0.67))
	person.add_child(cap)

	for side in [-1.0, 1.0]:
		_add_npc_limb(person, 0.085, 0.66, Vector3(side * 0.34, 1.10, 0), clothing, 0.0 if side < 0.0 else PI)
		_add_npc_limb(person, 0.105, 0.78, Vector3(side * 0.14, 0.39, 0), Color(0.24, 0.25, 0.24), PI if side < 0.0 else 0.0)

func _add_npc_limb(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, phase_offset: float) -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	var limb := MeshInstance3D.new()
	limb.mesh = capsule
	limb.position = pos
	limb.material_override = _material(color, 0.92)
	limb.set_meta("swing_offset", phase_offset)
	parent.add_child(limb)

func _add_pedestrians() -> void:
	_add_pedestrian(Vector3(-9.6, 0, -24), Color(0.70, 0.65, 0.54), 0.72, 0.0)
	_add_pedestrian(Vector3(9.6, 0, 6), Color(0.31, 0.39, 0.36), -0.66, 1.1)
	_add_pedestrian(Vector3(-9.6, 0, 42), Color(0.76, 0.73, 0.64), -0.70, 2.2)
	_add_pedestrian(Vector3(9.6, 0, 76), Color(0.53, 0.36, 0.25), 0.68, 0.6)

func _build_environment_details() -> void:
	# Scattered low rocks and dry scrub add scale to the sandy open spaces.
	for i in range(36):
		var x := -78.0 + float((i * 29) % 150)
		var z := -2.0 + float((i * 17) % 92)
		if abs(x) < 13.0:
			continue
		var rock := _box(self, Vector3(0.5 + float(i % 3) * 0.25, 0.25, 0.45), Vector3(x, 0.12, z), Color(0.48, 0.39, 0.29))
		rock.rotation.y = float(i) * 0.7

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0, 0.2, 12)
	add_child(player)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(320, 76)
	layer.add_child(panel)
	var text_box := VBoxContainer.new()
	panel.add_child(text_box)
	var title := Label.new()
	title.text = "السودان الواقعي  |  الخرطوم"
	title.add_theme_font_size_override("font_size", 22)
	text_box.add_child(title)
	time_label = Label.new()
	time_label.text = "الوقت داخل اللعبة: 13:12"
	text_box.add_child(time_label)
	mission_label = Label.new()
	mission_label.text = "المهمة: استكشف ضفاف النيل"
	text_box.add_child(mission_label)
	var hint := Label.new()
	hint.text = "WASD للحركة • E أو تفاعل للقيادة والخروج"
	text_box.add_child(hint)
	_add_touch_controls(layer)

func _add_touch_controls(layer: CanvasLayer) -> void:
	var pad := Control.new()
	pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pad.position = Vector2(22, -188)
	pad.size = Vector2(190, 170)
	layer.add_child(pad)
	var directions := [
		["↑", Vector2(62, 0), Vector2(0, -1)],
		["↓", Vector2(62, 112), Vector2(0, 1)],
		["←", Vector2(0, 56), Vector2(-1, 0)],
		["→", Vector2(124, 56), Vector2(1, 0)]
	]
	for item in directions:
		var button := Button.new()
		button.text = item[0]
		button.position = item[1]
		button.size = Vector2(58, 54)
		button.add_theme_font_size_override("font_size", 25)
		pad.add_child(button)
		button.button_down.connect(func(): player.set_touch_direction(item[2]))
		button.button_up.connect(func(): player.set_touch_direction(Vector2.ZERO))
	var action := Button.new()
	action.text = "تفاعل / قيادة"
	action.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	action.position = Vector2(-164, -112)
	action.size = Vector2(145, 64)
	layer.add_child(action)
	action.pressed.connect(_interact)

func _interact() -> void:
	if _toggle_vehicle():
		return
	var nearest_distance := INF
	var nearest_stall: Node3D
	for stall in vendor_stalls:
		var distance := player.global_position.distance_to(stall.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_stall = stall
	if nearest_stall != null and nearest_distance <= 4.8:
		coins += 5
		mission_label.text = "تفاعلت مع بائع محلي • الرصيد: %d" % coins
	else:
		mission_label.text = "اقترب من أحد الأكشاك ثم اضغط تفاعل"
