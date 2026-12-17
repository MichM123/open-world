extends Node3D

# Monde ouvert : sol, routes en grille, immeubles, pièces à collecter.
# Objectif : récupérer toutes les pièces avant la fin du temps.

const WORLD_HALF := 400.0
const ROAD_SPACING := 80.0
const ROAD_WIDTH := 12.0
const COIN_COUNT := 30
const TIME_LIMIT := 180.0

var player: PlayerController
var car: VehicleController
var camera: Camera3D
var active: CharacterBody3D
var hud: Label
var coins: Array[Node3D] = []
var score := 0
var time_left := TIME_LIMIT
var cam_yaw := 0.0
var cam_pitch := -0.35
var finished := false
var won := false
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 42
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_setup_actions()
	_build_environment()
	_build_world()
	_spawn_entities()
	_spawn_coins()
	_setup_hud()
	_setup_touch()


# ---------- Contrôles ----------

func _setup_actions() -> void:
	var map := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"sprint": [KEY_SHIFT],
		"interact": [KEY_E],
		"handbrake": [KEY_CTRL],
		"restart": [KEY_R],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = code
			InputMap.action_add_event(action, ev)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look((event as InputEventMouseMotion).relative)
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).position.x > get_viewport().get_visible_rect().size.x * 0.4:
		_look((event as InputEventScreenDrag).relative)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _look(rel: Vector2) -> void:
	cam_yaw -= rel.x * 0.004
	cam_pitch = clampf(cam_pitch + rel.y * 0.004, -1.2, -0.1)


# ---------- Construction du monde ----------

func _build_environment() -> void:
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.fog_enabled = true
	env.fog_density = 0.0015
	env.fog_light_color = Color(0.7, 0.8, 0.9)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)


func _build_world() -> void:
	# Sol
	_add_block(Vector3(0, -0.5, 0), Vector3(WORLD_HALF * 2, 1, WORLD_HALF * 2), Color(0.28, 0.46, 0.24))
	# Routes en grille
	for k in range(-5, 6):
		var p := k * ROAD_SPACING
		_add_block(Vector3(0, 0.04, p), Vector3(WORLD_HALF * 2, 0.08, ROAD_WIDTH), Color(0.13, 0.13, 0.14))
		_add_block(Vector3(p, 0.04, 0), Vector3(ROAD_WIDTH, 0.08, WORLD_HALF * 2), Color(0.13, 0.13, 0.14))
	# Immeubles dans les îlots entre les routes
	for gx in range(-5, 5):
		for gz in range(-5, 5):
			if rng.randf() < 0.8:
				_build_building(gx * ROAD_SPACING + ROAD_SPACING * 0.5, gz * ROAD_SPACING + ROAD_SPACING * 0.5)


func _build_building(cx: float, cz: float) -> void:
	var w := rng.randf_range(12.0, 26.0)
	var d := rng.randf_range(12.0, 26.0)
	var h := rng.randf_range(8.0, 50.0)
	var ox := rng.randf_range(-6.0, 6.0)
	var oz := rng.randf_range(-6.0, 6.0)
	var tint := rng.randf_range(0.45, 0.8)
	_add_block(Vector3(cx + ox, h * 0.5, cz + oz), Vector3(w, h, d), Color(tint, tint * 0.95, tint * 0.9))


func _add_block(pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat(color)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	body.add_child(mi)
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func _spawn_entities() -> void:
	player = PlayerController.new()
	player.position = Vector3(-14, 0.5, 2)
	add_child(player)

	car = VehicleController.new()
	car.position = Vector3(-10, 0.1, 0)
	add_child(car)

	camera = Camera3D.new()
	camera.fov = 70
	camera.current = true
	add_child(camera)

	active = player


func _spawn_coins() -> void:
	for i in COIN_COUNT:
		var coin := Node3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.6
		cyl.bottom_radius = 0.6
		cyl.height = 0.12
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1, 0.8, 0.1)
		mat.metallic = 0.9
		mat.roughness = 0.3
		var mi := MeshInstance3D.new()
		mi.mesh = cyl
		mi.material_override = mat
		mi.rotation_degrees.x = 90
		coin.add_child(mi)

		var k := rng.randi_range(-5, 5) * ROAD_SPACING
		var along := rng.randf_range(-WORLD_HALF + 20.0, WORLD_HALF - 20.0)
		if rng.randf() < 0.5:
			coin.position = Vector3(along, 1.0, k)
		else:
			coin.position = Vector3(k, 1.0, along)
		add_child(coin)
		coins.append(coin)


# ---------- Logique de jeu ----------

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		return

	if finished:
		player.controlled = false
		car.driver = false
		if Input.is_action_just_pressed("interact"):
			get_tree().reload_current_scene()
			return
	else:
		time_left = maxf(time_left - delta, 0.0)
		if time_left <= 0.0:
			finished = true
		if Input.is_action_just_pressed("interact"):
			_toggle_vehicle()
		_collect_coins()

	_update_camera(delta)
	_update_hud()


func _toggle_vehicle() -> void:
	if active == player:
		if player.global_position.distance_to(car.global_position) < 4.0:
			_enter_car()
	else:
		_exit_car()


func _enter_car() -> void:
	active = car
	car.driver = true
	player.controlled = false
	player.visible = false
	player.collision_layer = 0


func _exit_car() -> void:
	car.driver = false
	var side := car.global_transform.basis.x
	player.global_position = car.global_position + side * 2.2 + Vector3(0, 0.5, 0)
	player.velocity = Vector3.ZERO
	player.collision_layer = 1
	player.visible = true
	player.controlled = true
	active = player


func _collect_coins() -> void:
	var dt := get_process_delta_time()
	for i in range(coins.size() - 1, -1, -1):
		var c: Node3D = coins[i]
		c.rotate_y(3.0 * dt)
		if active.global_position.distance_to(c.global_position) < 2.5:
			score += 1
			c.queue_free()
			coins.remove_at(i)
	if score >= COIN_COUNT:
		won = true
		finished = true


func _update_camera(delta: float) -> void:
	player.cam_yaw = cam_yaw
	var target := active.global_position + Vector3(0, 1.6, 0)
	var offset := Basis(Vector3.UP, cam_yaw) * (Basis(Vector3.RIGHT, cam_pitch) * Vector3(0, 0, 7.0))
	camera.global_position = camera.global_position.lerp(target + offset, clampf(12.0 * delta, 0.0, 1.0))
	camera.look_at(target, Vector3.UP)


func _update_hud() -> void:
	if finished:
		var title := "BRAVO, toutes les pièces sont récupérées !" if won else "TEMPS ÉCOULÉ"
		hud.text = title + "\nAppuie sur E (ou R) pour rejouer"
		return
	var lines := PackedStringArray()
	lines.append("Pièces : %d / %d" % [score, COIN_COUNT])
	lines.append("Temps : %d s" % ceili(time_left))
	if active == car:
		lines.append("En voiture : %d km/h" % int(absf(car.speed) * 3.6))
	else:
		lines.append("À pied")
	hud.text = "\n".join(lines)


# ---------- Interface ----------

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 22)
	hud.add_theme_color_override("font_color", Color.WHITE)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 6)
	layer.add_child(hud)


func _setup_touch() -> void:
	if not (OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()):
		return
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var t := TouchControls.new()
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(t)
