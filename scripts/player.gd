extends CharacterBody3D

@export var move_speed: float = 4.8
@export var mouse_sensitivity: float = 0.0022
@export_range(60.0, 100.0, 1.0) var camera_fov: float = 75.0
@export_range(0.0, 1.0, 0.05) var camera_shake_strength: float = 0.35
@export var jump_velocity: float = 4.2

var gravity: float = 18.0
var camera_pitch: float = 0.0
var camera: Camera3D
var interaction_ray: RayCast3D
var body_collision: CollisionShape3D
var is_crouching := false
var standing_camera_height := 1.58
var crouching_camera_height := 1.05
var standing_capsule_height := 1.8
var crouching_capsule_height := 1.2
var sprint_multiplier := 1.55
var crouch_speed := 2.6
var camera_bob_time := 0.0
var camera_bob_offset := Vector3.ZERO

func _ready() -> void:
	body_collision = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = standing_capsule_height
	body_collision.shape = shape
	body_collision.position.y = standing_capsule_height * 0.5
	add_child(body_collision)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0, standing_camera_height, 0)
	camera.current = true
	camera.fov = clampf(camera_fov, 60.0, 100.0)
	add_child(camera)

	interaction_ray = RayCast3D.new()
	interaction_ray.name = "InteractionRay"
	interaction_ray.target_position = Vector3(0, 0, -3.0)
	interaction_ray.collision_mask = collision_mask
	interaction_ray.collide_with_areas = true
	interaction_ray.collide_with_bodies = false
	interaction_ray.enabled = true
	camera.add_child(interaction_ray)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera_pitch = clamp(camera_pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-84), deg_to_rad(84))
		camera.rotation.x = camera_pitch

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_key_just_pressed(KEY_SPACE):
		velocity.y = jump_velocity

	var input_x := 0.0
	var input_z := 0.0
	if Input.is_key_pressed(KEY_A):
		input_x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input_x += 1.0
	if Input.is_key_pressed(KEY_W):
		input_z -= 1.0
	if Input.is_key_pressed(KEY_S):
		input_z += 1.0

	var wants_to_crouch := Input.is_key_pressed(KEY_CTRL)
	# Remove the previous frame's bob before calculating the new camera height.
	var previous_camera_bob_offset := camera_bob_offset
	var current_capsule_height := (body_collision.shape as CapsuleShape3D).height
	if wants_to_crouch:
		is_crouching = true
	elif current_capsule_height < standing_capsule_height - 0.05 and not _has_standing_clearance():
		is_crouching = true
	else:
		is_crouching = false

	var target_height := crouching_capsule_height if is_crouching else standing_capsule_height
	var target_camera_height := crouching_camera_height if is_crouching else standing_camera_height
	if body_collision.shape is CapsuleShape3D:
		(body_collision.shape as CapsuleShape3D).height = move_toward((body_collision.shape as CapsuleShape3D).height, target_height, 4.5 * delta)
	body_collision.position.y = (body_collision.shape as CapsuleShape3D).height * 0.5
	camera.position.y = move_toward(camera.position.y - previous_camera_bob_offset.y, target_camera_height, 5.0 * delta)

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var movement_amount := clampf(horizontal_speed / (move_speed * sprint_multiplier), 0.0, 1.0)
	if is_on_floor() and movement_amount > 0.08:
		var bob_rate := 8.5 if not Input.is_key_pressed(KEY_SHIFT) else 11.5
		camera_bob_time += delta * bob_rate
		var bob_scale := camera_shake_strength * movement_amount
		camera_bob_offset.x = sin(camera_bob_time * 0.5) * 0.018 * bob_scale
		camera_bob_offset.y = absf(sin(camera_bob_time)) * 0.035 * bob_scale
		camera_bob_offset.z = cos(camera_bob_time) * 0.008 * bob_scale
	else:
		camera_bob_offset = camera_bob_offset.lerp(Vector3.ZERO, minf(delta * 8.0, 1.0))
	camera.position.x = camera_bob_offset.x
	camera.position.y += camera_bob_offset.y
	camera.position.z = camera_bob_offset.z

	var input_vector := Vector2(input_x, input_z).normalized()
	var direction := (global_transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
	var current_speed := move_speed
	if is_crouching:
		current_speed = crouch_speed
	elif Input.is_key_pressed(KEY_SHIFT):
		current_speed = move_speed * sprint_multiplier

	if input_vector.length() > 0.0:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, current_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, current_speed * 5.0 * delta)

	move_and_slide()
func _has_standing_clearance() -> bool:
	var standing_shape := CapsuleShape3D.new()
	standing_shape.radius = 0.38
	standing_shape.height = standing_capsule_height

	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = standing_shape
	query.transform = global_transform * Transform3D(Basis(), Vector3(0, standing_capsule_height * 0.5, 0))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var space_state := get_world_3d().direct_space_state
	return space_state.intersect_shape(query, 8).is_empty()

func get_look_target() -> Object:
	if not is_instance_valid(interaction_ray):
		return null
	interaction_ray.force_raycast_update()
	if interaction_ray.is_colliding():
		return interaction_ray.get_collider()
	return null

func get_look_position() -> Vector3:
	if not is_instance_valid(interaction_ray):
		return Vector3.ZERO
	interaction_ray.force_raycast_update()
	if interaction_ray.is_colliding():
		return interaction_ray.get_collision_point()
	return Vector3.ZERO
