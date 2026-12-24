class_name CameraController
extends Camera2D

@export var min_zoom: float = 0.80
@export var max_zoom: float = 1.75
@export var world_rect: Rect2 = Rect2(0.0, 0.0, 1600.0, 900.0)

var _velocity: Vector2 = Vector2.ZERO
var _active_pan: bool = false

func _ready() -> void:
	position = Vector2(800.0, 475.0)
	zoom = Vector2(1.0, 1.0)
	make_current()

func _process(delta: float) -> void:
	if not _active_pan and _velocity.length_squared() > 1.0:
		position += _velocity * delta
		_velocity = _velocity.lerp(Vector2.ZERO, minf(1.0, delta * 9.0))
		_clamp_position()

func begin_pan() -> void:
	_active_pan = true
	_velocity = Vector2.ZERO

func apply_pan(screen_delta: Vector2) -> void:
	_active_pan = true
	var move := -screen_delta / zoom.x
	position += move
	_velocity = move * 16.0
	_clamp_position()

func end_pan() -> void:
	_active_pan = false

func stop_motion() -> void:
	_active_pan = false
	_velocity = Vector2.ZERO

func apply_zoom_factor(factor: float) -> void:
	if factor <= 0.0:
		return
	var target_z := clampf(zoom.x * factor, min_zoom, max_zoom)
	zoom = Vector2(target_z, target_z)
	_clamp_position()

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
