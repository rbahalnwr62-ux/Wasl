extends CharacterBody3D

@export var walk_speed: float = 4.8
@export var acceleration: float = 16.0
@export var gravity: float = 18.0
var touch_direction := Vector2.ZERO
var camera_pivot: Node3D
var body_visual: Node3D
var animated_limbs: Array[MeshInstance3D] = []
var limb_phase_offsets: Array[float] = []
var walk_phase := 0.0
var driving_vehicle: Node3D

func _ready() -> void:
	_build_body()
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 2.15, 0)
	add_child(camera_pivot)
	var spring := SpringArm3D.new()
	spring.spring_length = 6.4
	spring.margin = 0.25
	spring.rotation_degrees.x = -12.0
	spring.collision_mask = 1
	camera_pivot.add_child(spring)
	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 72.0
	spring.add_child(camera)

func _capsule_mesh(radius: float, height: float, color: Color, pos: Vector3) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	visual.material_override = material
	visual.position = pos
	body_visual.add_child(visual)
	return visual

func _build_body() -> void:
	body_visual = Node3D.new()
	add_child(body_visual)
	# A simple stylized civilian character silhouette with layered clothing.
	_capsule_mesh(0.34, 1.15, Color(0.78, 0.76, 0.67), Vector3(0, 1.02, 0))
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.235
	head_mesh.height = 0.47
	var head := MeshInstance3D.new()
	head.mesh = head_mesh
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.43, 0.27, 0.18)
	head.material_override = skin
	head.position = Vector3(0, 1.78, 0)
	body_visual.add_child(head)
	# White Sudanese-style head wrap, kept deliberately generic.
	var wrap_mesh := SphereMesh.new()
	wrap_mesh.radius = 0.245
	wrap_mesh.height = 0.19
	var wrap := MeshInstance3D.new()
	wrap.mesh = wrap_mesh
	var wrap_mat := StandardMaterial3D.new()
	wrap_mat.albedo_color = Color(0.91, 0.88, 0.78)
	wrap.material_override = wrap_mat
	wrap.position = Vector3(0, 1.98, 0)
	body_visual.add_child(wrap)
	animated_limbs.append(_capsule_mesh(0.12, 0.78, Color(0.70, 0.69, 0.62), Vector3(-0.40, 1.02, 0)))
	limb_phase_offsets.append(0.0)
	animated_limbs.append(_capsule_mesh(0.12, 0.78, Color(0.70, 0.69, 0.62), Vector3(0.40, 1.02, 0)))
	limb_phase_offsets.append(PI)
	animated_limbs.append(_capsule_mesh(0.15, 0.78, Color(0.27, 0.29, 0.30), Vector3(-0.16, 0.38, 0)))
	limb_phase_offsets.append(PI)
	animated_limbs.append(_capsule_mesh(0.15, 0.78, Color(0.27, 0.29, 0.30), Vector3(0.16, 0.38, 0)))
	limb_phase_offsets.append(0.0)
	var shoe_mat := StandardMaterial3D.new()
	shoe_mat.albedo_color = Color(0.16, 0.14, 0.12)
	for side in [-1.0, 1.0]:
		var shoe := MeshInstance3D.new()
		var shoe_mesh := BoxMesh.new()
		shoe_mesh.size = Vector3(0.28, 0.14, 0.42)
		shoe.mesh = shoe_mesh
		shoe.material_override = shoe_mat
		shoe.position = Vector3(side * 0.16, 0.08, -0.06)
		body_visual.add_child(shoe)
	var shape := CollisionShape3D.new()
	var collider := CapsuleShape3D.new()
	collider.radius = 0.34
	collider.height = 2.0
	shape.shape = collider
	shape.position.y = 1.0
	add_child(shape)

func _physics_process(delta: float) -> void:
	if driving_vehicle != null:
		velocity = Vector3.ZERO
		body_visual.visible = false
		return
	body_visual.visible = true
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input_vector += touch_direction
	input_vector = input_vector.limit_length(1.0)
	var direction := Vector3(input_vector.x, 0, input_vector.y)
	var moving := direction.length() > 0.05
	if moving:
		direction = direction.normalized()
		velocity.x = move_toward(velocity.x, direction.x * walk_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * walk_speed, acceleration * delta)
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 9.0)
		walk_phase += delta * 9.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		walk_phase = lerp(walk_phase, 0.0, delta * 8.0)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.2
	move_and_slide()

	for index in range(animated_limbs.size()):
		var swing := sin(walk_phase + limb_phase_offsets[index])
		var amplitude := 0.32 if index < 2 else 0.48
		animated_limbs[index].rotation.x = swing * amplitude
	body_visual.position.y = absf(sin(walk_phase * 2.0)) * 0.035 if moving else lerp(body_visual.position.y, 0.0, delta * 8.0)

func set_touch_direction(value: Vector2) -> void:
	touch_direction = value.limit_length(1.0)

func enter_vehicle(vehicle: Node3D) -> void:
	driving_vehicle = vehicle
	body_visual.visible = false
	velocity = Vector3.ZERO

func exit_vehicle(exit_position: Vector3) -> void:
	driving_vehicle = null
	global_position = exit_position
	body_visual.visible = true
	velocity = Vector3.ZERO

func get_drive_input() -> Vector2:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return (input_vector + touch_direction).limit_length(1.0)

func is_driving() -> bool:
	return driving_vehicle != null
