extends StaticBody3D

## Exit double door that remains locked until all required keys are collected.

signal prompt_changed(message: String)
signal escaped

@onready var door_blocker: CollisionShape3D = $DoorBlocker
@onready var interaction_area: Area3D = $InteractionArea
@onready var left_pivot: Node3D = $LeftDoorPivot
@onready var right_pivot: Node3D = $RightDoorPivot
@onready var exit_sign_label: Label3D = $ExitSignLabel
@onready var sign_light: OmniLight3D = $SignLight

var _collected_keys: int = 0
var _required_keys: int = 5
var _player_in_zone: bool = false
var _is_opened: bool = false
var _has_escaped: bool = false


func _ready() -> void:
	interaction_area.body_entered.connect(_on_interaction_area_body_entered)
	interaction_area.body_exited.connect(_on_interaction_area_body_exited)
	_update_sign_visuals()


func set_keys_progress(collected: int, required: int) -> void:
	_collected_keys = collected
	_required_keys = required
	_update_sign_visuals()
	if _player_in_zone:
		_evaluate_door_state()


func _unhandled_input(event: InputEvent) -> void:
	if _has_escaped or not _player_in_zone:
		return
	if event.is_action_pressed("interact"):
		if _collected_keys >= _required_keys:
			_trigger_escape()
		else:
			prompt_changed.emit("Дверь заперта. Собрано ключей: %d / %d" % [_collected_keys, _required_keys])


func _update_sign_visuals() -> void:
	var unlocked: bool = _collected_keys >= _required_keys
	if unlocked:
		exit_sign_label.modulate = Color(0.25, 1.0, 0.45, 1.0)
		sign_light.light_color = Color(0.2, 1.0, 0.4, 1.0)
	else:
		exit_sign_label.modulate = Color(1.0, 0.25, 0.25, 1.0)
		sign_light.light_color = Color(1.0, 0.2, 0.2, 1.0)


func _evaluate_door_state() -> void:
	if _has_escaped:
		return
	if _collected_keys >= _required_keys:
		if not _is_opened:
			_open_doors()
		prompt_changed.emit("Нажмите [E], чтобы открыть выход")
	else:
		prompt_changed.emit("Дверь заперта. Собрано ключей: %d / %d" % [_collected_keys, _required_keys])


func _open_doors() -> void:
	_is_opened = true
	door_blocker.set_deferred("disabled", true)
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(left_pivot, "rotation:y", deg_to_rad(82.0), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(right_pivot, "rotation:y", deg_to_rad(-82.0), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _trigger_escape() -> void:
	if _has_escaped:
		return
	_has_escaped = true
	if not _is_opened:
		_open_doors()
	prompt_changed.emit("")
	escaped.emit()


func _on_interaction_area_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_in_zone = true
		_evaluate_door_state()


func _on_interaction_area_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_in_zone = false
		prompt_changed.emit("")
