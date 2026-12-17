class_name VehicleController
extends CharacterBody3D

const MAX_SPEED := 30.0
const REVERSE_SPEED := 9.0
const ACCEL := 12.0
const BRAKE := 24.0
const FRICTION := 5.0
const STEER_RATE := 2.0
const GRAVITY := 18.0

var driver := false
var speed := 0.0  # m/s, positif = avant


func _ready() -> void:
	var size := Vector3(2.0, 0.9, 4.2)
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.5
	add_child(cs)

	# Carrosserie, habitacle, roues
	_part(BoxMesh.new(), Vector3(0, 0.6, 0), Color(0.85, 0.12, 0.12), Vector3.ZERO, size)
	_part(BoxMesh.new(), Vector3(0, 1.25, -0.3), Color(0.1, 0.12, 0.16), Vector3.ZERO, Vector3(1.7, 0.6, 2.0))
	for wx in [-1.0, 1.0]:
		for wz in [-1.4, 1.4]:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.4
			cyl.bottom_radius = 0.4
			cyl.height = 0.3
			_part(cyl, Vector3(wx, 0.4, wz), Color(0.05, 0.05, 0.05), Vector3(0, 0, 90), Vector3.ZERO)


func _part(mesh: Mesh, pos: Vector3, color: Color, rot: Vector3, box_size: Vector3) -> void:
	if mesh is BoxMesh and box_size != Vector3.ZERO:
		(mesh as BoxMesh).size = box_size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)


func _physics_process(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta

	if not driver:
		speed = move_toward(speed, 0.0, BRAKE * delta)
	else:
		var throttle := Input.get_axis("move_back", "move_forward")
		var steer := Input.get_axis("move_right", "move_left")

		if throttle > 0.0:
			speed = minf(speed + ACCEL * throttle * delta, MAX_SPEED)
		elif throttle < 0.0:
			if speed > 0.5:
				speed = maxf(speed - BRAKE * (-throttle) * delta, 0.0)
			else:
				speed = maxf(speed + throttle * ACCEL * delta, -REVERSE_SPEED)
		else:
			speed = move_toward(speed, 0.0, FRICTION * delta)

		if Input.is_action_pressed("handbrake"):
			speed = move_toward(speed, 0.0, 35.0 * delta)

		# La direction n'agit que si la voiture roule
		var turn_factor := clampf(absf(speed) / 8.0, 0.0, 1.0) * signf(speed)
		rotation.y += steer * STEER_RATE * turn_factor * delta

	var fwd := -global_transform.basis.z
	velocity.x = fwd.x * speed
	velocity.z = fwd.z * speed
	move_and_slide()
