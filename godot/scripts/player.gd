extends CharacterBody3D

@export var walk_speed: float = 5.0
@export var acceleration: float = 18.0
@export var gravity: float = 18.0
var touch_direction := Vector2.ZERO
var camera_pivot: Node3D

func _ready() -> void:
	_build_body()
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 1.6, 0)
	add_child(camera_pivot)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.4, 6.8)
	camera.rotation_degrees = Vector3(-12, 0, 0)
	camera.current = true
	camera_pivot.add_child(camera)

func _build_body() -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.34
	capsule.height = 1.65
	var visual := MeshInstance3D.new()
	visual.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.88, 0.82, 0.69)
	visual.material_override = material
	visual.position.y = 0.85
	add_child(visual)
	var shape := CollisionShape3D.new()
	var collider := CapsuleShape3D.new()
	collider.radius = 0.34
	collider.height = 1.65
	shape.shape = collider
	shape.position.y = 0.85
	add_child(shape)

func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input_vector += touch_direction
	input_vector = input_vector.limit_length(1.0)
	var direction := Vector3(input_vector.x, 0, input_vector.y)
	if direction.length() > 0.05:
		direction = direction.normalized()
		velocity.x = move_toward(velocity.x, direction.x * walk_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * walk_speed, acceleration * delta)
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 10.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.2
	move_and_slide()

func set_touch_direction(value: Vector2) -> void:
	touch_direction = value.limit_length(1.0)
