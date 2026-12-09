extends AnimatableBody3D

## Moving parkour platform: patrols back and forth along a fixed axis.
## The player standing on it is carried along (AnimatableBody3D platform
## motion is automatically applied to a CharacterBody3D standing on top).

## Distance in meters the platform travels from its start position.
@export var move_distance: float = 6.0
## Platform speed in meters per second.
@export var move_speed: float = 2.0
## Pause (seconds) at each end of the path.
@export var pause_time: float = 1.0
## Movement axis in the platform's local space (1=X, 2=Y, 3=Z).
@export var move_axis: int = 3

var _start_position: Vector3 = Vector3.ZERO
var _direction: float = 1.0
var _progress: float = 0.0
var _pause_remaining: float = 0.0


func _ready() -> void:
	_start_position = position


func _physics_process(delta: float) -> void:
	if move_distance <= 0.0:
		return

	if _pause_remaining > 0.0:
		_pause_remaining -= delta
		return

	_progress += _direction * move_speed * delta / move_distance
	if _progress >= 1.0 or _progress <= 0.0:
		_progress = clampf(_progress, 0.0, 1.0)
		_direction = -_direction
		_pause_remaining = pause_time

	var offset: float = _progress * move_distance
	var new_position: Vector3 = _start_position
	match move_axis:
		1:
			new_position.x += offset
		2:
			new_position.y += offset
		_:
			new_position.z += offset
	position = new_position
