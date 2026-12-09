extends Area3D

## Collectible key item with rotating golden primitive mesh and soft glow light.

signal collected(key_node: Node3D)

const ROTATION_SPEED: float = 1.8
const BOB_SPEED: float = 2.6
const BOB_AMPLITUDE: float = 0.08

@onready var visual_model: Node3D = $VisualModel

var _time: float = 0.0
var _is_collected: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	visual_model.rotate_y(ROTATION_SPEED * delta)
	visual_model.position.y = sin(_time * BOB_SPEED) * BOB_AMPLITUDE


func _on_body_entered(body: Node3D) -> void:
	if _is_collected:
		return
	if body.is_in_group("player"):
		_is_collected = true
		collected.emit(self)
		queue_free()
