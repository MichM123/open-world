class_name TouchControls
extends Control

# Joystick virtuel (bas gauche) et boutons (bas droite).
# Ils pilotent les mêmes actions que le clavier, donc le gameplay est identique.

const STICK_RADIUS := 90.0
const BTN := 74.0
const MARGIN := 24.0
const MOVE_ACTIONS := ["move_forward", "move_back", "move_left", "move_right"]
const BUTTON_LABELS := {"jump": "Saut", "sprint": "Cours", "interact": "E", "handbrake": "Frein"}

var stick_id := -1
var stick_pos := Vector2.ZERO
var btn_touch := {}  # index du doigt -> nom de l'action


func stick_center() -> Vector2:
	return Vector2(MARGIN + STICK_RADIUS + 20.0, size.y - MARGIN - STICK_RADIUS - 20.0)


func button_rects() -> Dictionary:
	var base := Vector2(size.x - MARGIN - BTN, size.y - MARGIN - BTN)
	var step := BTN + 12.0
	return {
		"jump": Rect2(base, Vector2(BTN, BTN)),
		"sprint": Rect2(base - Vector2(step, 0), Vector2(BTN, BTN)),
		"interact": Rect2(base - Vector2(0, step), Vector2(BTN, BTN)),
		"handbrake": Rect2(base - Vector2(step, step), Vector2(BTN, BTN)),
	}


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_on_press(t.index, t.position)
		else:
			_on_release(t.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == stick_id:
			_set_stick(d.position)
			queue_redraw()


func _on_press(index: int, pos: Vector2) -> void:
	if stick_id == -1 and pos.distance_to(stick_center()) < STICK_RADIUS * 1.6:
		stick_id = index
		_set_stick(pos)
		return
	var rects := button_rects()
	for action in rects:
		if rects[action].has_point(pos):
			Input.action_press(action)
			btn_touch[index] = action
			return


func _on_release(index: int) -> void:
	if index == stick_id:
		stick_id = -1
		stick_pos = Vector2.ZERO
		for a in MOVE_ACTIONS:
			Input.action_release(a)
	if btn_touch.has(index):
		Input.action_release(btn_touch[index])
		btn_touch.erase(index)


func _set_stick(pos: Vector2) -> void:
	var d := pos - stick_center()
	stick_pos = d.limit_length(STICK_RADIUS)
	var v := stick_pos / STICK_RADIUS
	_axis("move_right", v.x)
	_axis("move_left", -v.x)
	_axis("move_back", v.y)
	_axis("move_forward", -v.y)


func _axis(action: String, value: float) -> void:
	if value > 0.05:
		Input.action_press(action, minf(value, 1.0))
	else:
		Input.action_release(action)


func _draw() -> void:
	draw_circle(stick_center(), STICK_RADIUS, Color(1, 1, 1, 0.12))
	draw_circle(stick_center() + stick_pos, 36.0, Color(1, 1, 1, 0.35))
	var rects := button_rects()
	for a in rects:
		var pressed: bool = btn_touch.values().has(a)
		draw_rect(rects[a], Color(1, 1, 1, 0.45 if pressed else 0.18))
		draw_string(ThemeDB.fallback_font, rects[a].position + Vector2(8, BTN * 0.6), BUTTON_LABELS[a], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.85))
