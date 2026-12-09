extends Node3D
class_name ParkourCourse

## Parkour course controller (Z = -40 .. -240, 200 m).
## Detects the checkpoint and finish areas built into parkour.tscn,
## respawns the player after a fall, and reports progress to main.gd.
## The course becomes "active" only after the player escapes through
## the exit door (main.gd calls set_active(true)).

signal checkpoint_reached
signal player_respawned
signal finished

## Falling below this height counts as a missed jump -> respawn.
const FALL_Y: float = -5.0
## Fallback finish check (the FinishArea trigger is the primary one).
const FINISH_Z: float = -240.0

@onready var checkpoint_area: Area3D = $CheckpointArea
@onready var finish_area: Area3D = $FinishArea
@onready var start_respawn: Marker3D = $StartRespawn
@onready var checkpoint_respawn: Marker3D = $CheckpointRespawn

var _player: CharacterBody3D = null
var _active: bool = false
var _finished: bool = false
var _checkpoint_touched: bool = false
var _respawn_point: Vector3 = Vector3(0.0, 0.4, -43.5)


func _ready() -> void:
	if start_respawn != null:
		_respawn_point = start_respawn.global_position
	if checkpoint_area != null:
		checkpoint_area.body_entered.connect(_on_checkpoint_area_body_entered)
	if finish_area != null:
		finish_area.body_entered.connect(_on_finish_area_body_entered)


func set_active(active: bool) -> void:
	_active = active


func is_active() -> bool:
	return _active


func get_respawn_point() -> Vector3:
	return _respawn_point


func _physics_process(_delta: float) -> void:
	var player: CharacterBody3D = _get_player()
	if player == null:
		return
	if _active and not _finished and player.global_position.z <= FINISH_Z:
		_trigger_finish()
		return
	if player.global_position.y < FALL_Y:
		_respawn_player(player)


func _get_player() -> CharacterBody3D:
	if _player != null and is_instance_valid(_player):
		return _player
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_player = players[0] as CharacterBody3D
	return _player


func _respawn_player(player: CharacterBody3D) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = _respawn_point
	player.velocity = Vector3.ZERO
	if player.has_method("reset_physics_interpolation"):
		player.reset_physics_interpolation()
	player_respawned.emit()


func _on_checkpoint_area_body_entered(body: Node3D) -> void:
	if not _active or _finished or _checkpoint_touched:
		return
	if body.is_in_group("player"):
		_checkpoint_touched = true
		if checkpoint_respawn != null:
			_respawn_point = checkpoint_respawn.global_position
		checkpoint_reached.emit()


func _on_finish_area_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_trigger_finish()


func _trigger_finish() -> void:
	if _finished or not _active:
		return
	_finished = true
	finished.emit()
