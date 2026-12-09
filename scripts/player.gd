extends CharacterBody3D

## First-person horror survival player controller with stamina-based sprinting,
## mouse-look camera, and toggleable flashlight.

signal stamina_changed(current_stamina: float, max_stamina: float)
signal flashlight_toggled(is_on: bool)

const WALK_SPEED: float = 3.5
const SPRINT_SPEED: float = 6.5
const JUMP_VELOCITY: float = 4.5
const MAX_STAMINA: float = 250.0
const STAMINA_DRAIN_RATE: float = 15.0
const STAMINA_REGEN_RATE: float = 20.0
const STAMINA_RECOVERY_THRESHOLD: float = 25.0
const MOUSE_SENSITIVITY: float = 0.0022
const ACCELERATION: float = 26.0
const DECELERATION: float = 22.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var flashlight: SpotLight3D = $Head/Flashlight
@onready var visual_model: Node3D = $VisualModel

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") as float
var _stamina: float = MAX_STAMINA
var _is_exhausted: bool = false
var _pitch: float = 0.0
var _controls_enabled: bool = true


func _ready() -> void:
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	stamina_changed.emit(_stamina, MAX_STAMINA)


func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	if not enabled:
		velocity = Vector3.ZERO
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not _controls_enabled:
		return

	if event.is_action_pressed("toggle_flashlight"):
		flashlight.visible = not flashlight.visible
		flashlight_toggled.emit(flashlight.visible)
		return

	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return

	if event is InputEventMouseButton:
		var mouse_btn := event as InputEventMouseButton
		if mouse_btn.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		rotate_y(-motion.relative.x * MOUSE_SENSITIVITY)
		_pitch = clampf(_pitch - motion.relative.y * MOUSE_SENSITIVITY, deg_to_rad(-85.0), deg_to_rad(85.0))
		head.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta

	if not _controls_enabled:
		velocity.x = move_toward(velocity.x, 0.0, DECELERATION * delta)
		velocity.z = move_toward(velocity.z, 0.0, DECELERATION * delta)
		move_and_slide()
		return

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_dir: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var is_moving: bool = input_dir.length() > 0.1

	var wants_sprint: bool = Input.is_action_pressed("sprint") and is_moving
	var can_sprint: bool = not _is_exhausted and _stamina > 0.0
	var is_sprinting: bool = wants_sprint and can_sprint

	var prev_stamina: float = _stamina
	if is_sprinting:
		_stamina = maxf(0.0, _stamina - STAMINA_DRAIN_RATE * delta)
		if _stamina <= 0.0:
			_is_exhausted = true
	else:
		_stamina = minf(MAX_STAMINA, _stamina + STAMINA_REGEN_RATE * delta)
		if _is_exhausted and _stamina >= STAMINA_RECOVERY_THRESHOLD:
			_is_exhausted = false

	if not is_equal_approx(prev_stamina, _stamina):
		stamina_changed.emit(_stamina, MAX_STAMINA)

	var target_speed: float = SPRINT_SPEED if is_sprinting else WALK_SPEED
	if is_moving:
		velocity.x = move_toward(velocity.x, move_dir.x * target_speed, ACCELERATION * delta)
		velocity.z = move_toward(velocity.z, move_dir.z * target_speed, ACCELERATION * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, DECELERATION * delta)
		velocity.z = move_toward(velocity.z, 0.0, DECELERATION * delta)

	move_and_slide()
