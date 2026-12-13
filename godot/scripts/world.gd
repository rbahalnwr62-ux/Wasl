extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
var player: CharacterBody3D
var mission_label: Label
var coins := 120

func _ready() -> void:
	_build_environment()
	_build_player()
	_build_hud()

func _material(color: Color, roughness := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = _material(color)
	parent.add_child(node)
	return node

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.19, 0.39, 0.52)
	sky_mat.sky_horizon_color = Color(0.83, 0.69, 0.49)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.70, 0.62)
	env.ambient_light_energy = 0.75
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color(1.0, 0.83, 0.63)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

	_box(self, Vector3(180, 1, 180), Vector3(0, -0.55, 0), Color(0.70, 0.53, 0.32))
	var ground_body := StaticBody3D.new()
	ground_body.position = Vector3(0, -0.55, 0)
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(180, 1, 180)
	ground_collision.shape = ground_shape
	ground_body.add_child(ground_collision)
	add_child(ground_body)
	# Nile river and sandy banks.
	_box(self, Vector3(180, 0.18, 22), Vector3(0, 0.05, -34), Color(0.08, 0.39, 0.53))
	_box(self, Vector3(180, 0.22, 2.8), Vector3(0, 0.02, -22), Color(0.84, 0.70, 0.48))
	_box(self, Vector3(180, 0.22, 2.8), Vector3(0, 0.02, -46), Color(0.84, 0.70, 0.48))
	# Main road.
	_box(self, Vector3(11, 0.12, 150), Vector3(0, 0.04, 18), Color(0.22, 0.23, 0.22))
	for z in range(-48, 90, 12):
		_box(self, Vector3(0.22, 0.04, 5), Vector3(0, 0.12, float(z)), Color(0.92, 0.83, 0.61))
	# Neighborhood blocks.
	for i in range(7):
		for j in range(5):
			var x := -48.0 + float(i) * 16.0
			var z := -4.0 + float(j) * 18.0
			if abs(x) < 12.0:
				continue
			var h := 3.5 + float((i * 3 + j * 7) % 4) * 1.15
			var house := _box(self, Vector3(8.5, h, 7.5), Vector3(x, h * 0.5, z), Color(0.73, 0.59, 0.42))
			house.material_override = _material(Color(0.73, 0.59, 0.42))
			_box(self, Vector3(8.7, 0.35, 7.7), Vector3(x, h + 0.12, z), Color(0.47, 0.35, 0.25))
			_box(self, Vector3(1.0, 1.8, 0.12), Vector3(x, 1.0, z - 3.82), Color(0.22, 0.31, 0.31))
	# Palm trees along the river and roads.
	for i in range(18):
		var x := -72.0 + float(i) * 8.5
		_add_palm(Vector3(x, 0, -19.0))
		if i % 2 == 0:
			_add_palm(Vector3(x + 3.0, 0, -50.0))

func _add_palm(pos: Vector3) -> void:
	var trunk := _box(self, Vector3(0.48, 4.5, 0.48), pos + Vector3(0, 2.25, 0), Color(0.34, 0.23, 0.14))
	trunk.rotation.z = -0.08
	for i in range(7):
		var angle := TAU * float(i) / 7.0
		var leaf := _box(self, Vector3(0.32, 0.16, 3.0), pos + Vector3(sin(angle) * 1.1, 4.35, cos(angle) * 1.1), Color(0.16, 0.34, 0.19))
		leaf.rotation.y = angle
		leaf.rotation.x = -0.18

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
	panel.custom_minimum_size = Vector2(300, 68)
	layer.add_child(panel)
	var text_box := VBoxContainer.new()
	panel.add_child(text_box)
	var title := Label.new()
	title.text = "السودان الواقعي  |  الخرطوم"
	title.add_theme_font_size_override("font_size", 22)
	text_box.add_child(title)
	mission_label = Label.new()
	mission_label.text = "المهمة: استكشف ضفاف النيل"
	text_box.add_child(mission_label)
	var hint := Label.new()
	hint.text = "استخدم WASD أو الأسهم للحركة"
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
	action.text = "تفاعل"
	action.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	action.position = Vector2(-150, -112)
	action.size = Vector2(125, 64)
	layer.add_child(action)
	action.pressed.connect(_interact)

func _interact() -> void:
	coins += 10
	mission_label.text = "أحسنت! استكشاف جديد • النقاط: %d" % coins
