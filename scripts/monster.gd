extends CharacterBody3D

## AI Monster with honest vision (FOV + eye-level RayCast3D), last-known-position
## investigation, and school-interior boundary awareness.

signal player_caught

enum State {
	PATROL,
	CHASE,
}

const PATROL_SPEED: float = 1.8
const CHASE_SPEED: float = 3.8
const VISION_RANGE: float = 16.0
const FOV_DEGREES: float = 100.0
const SEARCH_DURATION: float = 2.5
const PATH_UPDATE_INTERVAL: float = 0.12
const TURN_SPEED: float = 7.5

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var eye_raycast: RayCast3D = $EyeRayCast
@onready var hitbox: Area3D = $Hitbox
@onready var visual_model: Node3D = $VisualModel

var is_player_inside: bool = false

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") as float
var _state: State = State.PATROL
var _player: CharacterBody3D = null
var _patrol_points: Array[Vector3] = []
var _current_patrol_index: int = -1
var _last_known_player_pos: Vector3 = Vector3.ZERO
var _can_see_player: bool = false
var _investigating_last_pos: bool = false
var _search_timer: float = 0.0
var _chase_stuck_timer: float = 0.0
var _path_update_timer: float = 0.0
var _patrol_stuck_timer: float = 0.0
var _active: bool = false
var _anim_time: float = 0.0
var _anim_player: AnimationPlayer = null
var _walk_anim: String = ""
var _run_anim: String = ""
var _idle_anim: String = ""
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _fov_cos_threshold: float = cos(deg_to_rad(FOV_DEGREES * 0.5))


func _ready() -> void:
	add_to_group("monsters")
	_rng.randomize()
	hitbox.body_entered.connect(_on_hitbox_body_entered)
	_setup_animations()
	set_physics_process(false)


func activate(target_player: CharacterBody3D, patrol_points: Array[Vector3]) -> void:
	_player = target_player
	_patrol_points = patrol_points
	_state = State.PATROL
	_can_see_player = false
	_investigating_last_pos = false
	_search_timer = 0.0
	_chase_stuck_timer = 0.0
	_active = true
	set_physics_process(true)
	_pick_next_patrol_point()


func deactivate() -> void:
	_active = false
	velocity = Vector3.ZERO
	if _anim_player != null and _anim_player.is_playing():
		_anim_player.stop()
	set_physics_process(false)


func _setup_animations() -> void:
	var found: Node = visual_model.find_child("AnimationPlayer", true, false)
	if not (found is AnimationPlayer):
		return
	_anim_player = found as AnimationPlayer
	var anims: PackedStringArray = _anim_player.get_animation_list()
	for anim_name: String in anims:
		var lower: String = anim_name.to_lower()
		if _run_anim.is_empty() and (lower.contains("run") or lower.contains("chase") or lower.contains("sprint")):
			_run_anim = anim_name
		elif _walk_anim.is_empty() and (lower.contains("walk") or lower.contains("move")):
			_walk_anim = anim_name
		elif _idle_anim.is_empty() and lower.contains("idle"):
			_idle_anim = anim_name
	if _walk_anim.is_empty() and not anims.is_empty():
		_walk_anim = anims[0]
	if _run_anim.is_empty():
		_run_anim = _walk_anim


func _update_animation() -> void:
	if _anim_player == null or _anim_player.get_animation_list().is_empty():
		return
	var target_anim: String = _walk_anim
	if _investigating_last_pos and not _idle_anim.is_empty():
		target_anim = _idle_anim
	elif _state == State.CHASE and not _run_anim.is_empty():
		target_anim = _run_anim
	if not target_anim.is_empty() and _anim_player.current_animation != target_anim:
		_anim_player.play(target_anim)


func _process(delta: float) -> void:
	if not _active:
		return
	_update_animation()
	if _anim_player != null and not _anim_player.get_animation_list().is_empty():
		return
	var is_moving_fast: bool = _state == State.CHASE and not _investigating_last_pos
	var speed_mult: float = 7.0 if is_moving_fast else (1.5 if _investigating_last_pos else 3.8)
	_anim_time += delta * speed_mult
	visual_model.position.y = absf(sin(_anim_time)) * (0.02 if _investigating_last_pos else 0.055)
	visual_model.rotation.z = sin(_anim_time * 0.5) * (0.055 if is_moving_fast else 0.025)


func _physics_process(delta: float) -> void:
	if not _active or _player == null:
		return

	if not is_on_floor():
		velocity.y -= _gravity * delta

	_update_perception(delta)

	if _state == State.CHASE:
		_process_chase_state(delta)
	else:
		_process_patrol_state(delta)

	move_and_slide()


func _update_perception(_delta: float) -> void:
	if not is_player_inside:
		_can_see_player = false
		if _state != State.PATROL:
			_exit_chase_to_patrol()
		return

	var sees_now: bool = _check_line_of_sight()
	if sees_now:
		var was_chasing: bool = _state == State.CHASE
		_state = State.CHASE
		_can_see_player = true
		_investigating_last_pos = false
		_search_timer = 0.0
		_chase_stuck_timer = 0.0
		_last_known_player_pos = _player.global_position
		if not was_chasing:
			_path_update_timer = 0.0
	else:
		if _can_see_player and _state == State.CHASE:
			# Just lost sight: lock navigation target to the last visible spot
			nav_agent.target_position = _last_known_player_pos
			_chase_stuck_timer = 0.0
		_can_see_player = false


func _check_line_of_sight() -> bool:
	var to_player_flat: Vector3 = _player.global_position - global_position
	to_player_flat.y = 0.0
	var dist: float = to_player_flat.length()
	if dist > VISION_RANGE:
		return false

	# Forward direction of the monster (VisualModel faces -Z)
	if dist > 0.05:
		var forward: Vector3 = -global_transform.basis.z
		forward.y = 0.0
		if forward.length_squared() > 0.0001:
			forward = forward.normalized()
			var dir_to_player: Vector3 = to_player_flat / dist
			if forward.dot(dir_to_player) < _fov_cos_threshold:
				return false

	var target_point: Vector3 = _player.global_position + Vector3(0.0, 1.2, 0.0)
	eye_raycast.target_position = eye_raycast.to_local(target_point)
	eye_raycast.force_raycast_update()

	if eye_raycast.is_colliding():
		return eye_raycast.get_collider() == _player

	return false


func _process_chase_state(delta: float) -> void:
	if _can_see_player:
		_path_update_timer -= delta
		if _path_update_timer <= 0.0:
			nav_agent.target_position = _last_known_player_pos
			_path_update_timer = PATH_UPDATE_INTERVAL
		_move_along_path(CHASE_SPEED, delta)
		return

	# Lost sight of player: run to last known position, then look around before returning to patrol
	if not _investigating_last_pos:
		_chase_stuck_timer += delta
		var flat_dist_to_last: float = Vector2(
			_last_known_player_pos.x - global_position.x,
			_last_known_player_pos.z - global_position.z
		).length()
		if nav_agent.is_navigation_finished() or flat_dist_to_last <= 0.9 or _chase_stuck_timer >= 6.0:
			_investigating_last_pos = true
			_search_timer = SEARCH_DURATION
			velocity.x = 0.0
			velocity.z = 0.0
		else:
			_move_along_path(CHASE_SPEED, delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		# Slowly scan left and right while inspecting last known spot
		rotate_y(sin(_anim_time * 0.9) * 1.4 * delta)
		_search_timer -= delta
		if _search_timer <= 0.0:
			_exit_chase_to_patrol()


func _process_patrol_state(delta: float) -> void:
	_patrol_stuck_timer += delta
	if nav_agent.is_navigation_finished() or _patrol_stuck_timer >= 20.0:
		_pick_next_patrol_point()
	_move_along_path(PATROL_SPEED, delta)


func _move_along_path(speed: float, delta: float) -> void:
	var next_pos: Vector3 = nav_agent.get_next_path_position()
	var to_next: Vector3 = next_pos - global_position
	to_next.y = 0.0

	if to_next.length_squared() > 0.01:
		var move_dir: Vector3 = to_next.normalized()
		velocity.x = move_dir.x * speed
		velocity.z = move_dir.z * speed
		var target_yaw: float = atan2(-move_dir.x, -move_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, TURN_SPEED * delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0


func _exit_chase_to_patrol() -> void:
	_state = State.PATROL
	_can_see_player = false
	_investigating_last_pos = false
	_search_timer = 0.0
	_chase_stuck_timer = 0.0
	_pick_next_patrol_point()


func _pick_next_patrol_point() -> void:
	if _patrol_points.is_empty():
		return

	var next_idx: int = _rng.randi_range(0, _patrol_points.size() - 1)
	if _patrol_points.size() > 1 and next_idx == _current_patrol_index:
		next_idx = (next_idx + 1) % _patrol_points.size()

	_current_patrol_index = next_idx
	_patrol_stuck_timer = 0.0
	nav_agent.target_position = _patrol_points[next_idx]


func _on_hitbox_body_entered(body: Node3D) -> void:
	if not _active or not is_player_inside:
		return
	if body.is_in_group("player"):
		deactivate()
		player_caught.emit()
