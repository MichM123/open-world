class_name PlayerController
extends CharacterBody3D

const WALK_SPEED := 5.0
const RUN_SPEED := 9.0
const JUMP_VELOCITY := 6.5
const GRAVITY := 18.0

var controlled := true
var cam_yaw := 0.0


func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.9
	add_child(cs)

	var mesh := CapsuleMesh.new()
	mesh.radius = 0.4
	mesh.height = 1.8
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.35, 0.85)
	mi.material_override = mat
	mi.position.y = 0.9
	add_child(mi)


func _physics_process(delta: float) -> void:
	if not controlled:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	# get_vector(gauche, droite, arrière, avant) : y positif = avant
	var input := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	var dir := Basis(Vector3.UP, cam_yaw) * Vector3(input.x, 0, -input.y)
	var speed := RUN_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED

	velocity.x = dir.x * speed
	velocity.z = dir.z * speed

	if dir.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(10.0 * delta, 0.0, 1.0))

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	move_and_slide()
