class_name CameraController
extends Camera2D

@export var min_zoom: float = 0.82
@export var max_zoom: float = 1.70
@export var world_rect: Rect2 = Rect2(0.0, 0.0, 1600.0, 900.0)

var _touches: Dictionary = {}
var _prev_pinch_dist: float = 0.0
var _panning: bool = false
var _velocity: Vector2 = Vector2.ZERO
var _pan_locked_by_world: bool = false

func _ready() -> void:
	position = Vector2(800.0, 480.0)
	zoom = Vector2(1.0, 1.0)
	make_current()

func set_pan_locked(locked: bool) -> void:
	_pan_locked_by_world = locked
	if locked:
		_panning = false
		_velocity = Vector2.ZERO

func _process(delta: float) -> void:
	if not _panning and _velocity.length_squared() > 1.0:
		position += _velocity * delta
		_velocity = _velocity.lerp(Vector2.ZERO, minf(1.0, delta * 9.0))
		_clamp_position()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
			if _touches.size() == 2:
				_prev_pinch_dist = _get_pinch_distance()
				_panning = false
			elif _touches.size() == 1 and not _pan_locked_by_world:
				_panning = true
				_velocity = Vector2.ZERO
		else:
			_touches.erase(st.index)
			if _touches.size() < 2:
				_prev_pinch_dist = 0.0
			if _touches.is_empty():
				_panning = false
				_pan_locked_by_world = false
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 2:
			var dist := _get_pinch_distance()
			if _prev_pinch_dist > 10.0 and dist > 10.0:
				var factor := dist / _prev_pinch_dist
				var target_z := clampf(zoom.x * factor, min_zoom, max_zoom)
				zoom = Vector2(target_z, target_z)
				_clamp_position()
			_prev_pinch_dist = dist
		elif _touches.size() == 1 and _panning and not _pan_locked_by_world:
			var move := -sd.relative / zoom.x
			position += move
			_velocity = move * 18.0
			_clamp_position()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			var z := clampf(zoom.x * 1.08, min_zoom, max_zoom)
			zoom = Vector2(z, z)
			_clamp_position()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var z := clampf(zoom.x / 1.08, min_zoom, max_zoom)
			zoom = Vector2(z, z)
			_clamp_position()

func _get_pinch_distance() -> float:
	var vals := _touches.values()
	if vals.size() < 2:
		return 0.0
	return (vals[0] as Vector2).distance_to(vals[1] as Vector2)

func _clamp_position() -> void:
	var vp_size := get_viewport_rect().size / zoom
	var half_w := vp_size.x * 0.5
	var half_h := vp_size.y * 0.5
	var min_x := world_rect.position.x + half_w
	var max_x := world_rect.end.x - half_w
	var min_y := world_rect.position.y + half_h
	var max_y := world_rect.end.y - half_h
	if min_x <= max_x:
		position.x = clampf(position.x, min_x, max_x)
	else:
		position.x = world_rect.get_center().x
	if min_y <= max_y:
		position.y = clampf(position.y, min_y, max_y)
	else:
		position.y = world_rect.get_center().y
