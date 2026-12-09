extends CanvasLayer

## HUD and end-game screens controller.

signal restart_requested

@onready var keys_label: Label = $HUD/TopLeftPanel/MarginContainer/VBoxContainer/KeysLabel
@onready var stamina_bar: ProgressBar = $HUD/TopLeftPanel/MarginContainer/VBoxContainer/StaminaBar
@onready var prompt_label: Label = $HUD/PromptLabel
@onready var notification_label: Label = $HUD/NotificationLabel
@onready var victory_panel: Control = $VictoryPanel
@onready var defeat_panel: Control = $DefeatPanel
@onready var victory_restart_btn: Button = $VictoryPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/RestartButton
@onready var defeat_restart_btn: Button = $DefeatPanel/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/RestartButton

var _notification_timer: float = 0.0
var _stamina_fill_style: StyleBoxFlat = null


func _ready() -> void:
	victory_panel.visible = false
	defeat_panel.visible = false
	prompt_label.visible = false
	notification_label.visible = false

	victory_restart_btn.pressed.connect(_on_restart_button_pressed)
	defeat_restart_btn.pressed.connect(_on_restart_button_pressed)

	var fill_sb: StyleBox = stamina_bar.get_theme_stylebox("fill")
	if fill_sb is StyleBoxFlat:
		_stamina_fill_style = fill_sb.duplicate() as StyleBoxFlat
		stamina_bar.add_theme_stylebox_override("fill", _stamina_fill_style)

	update_keys(0, 5)
	update_stamina(100.0, 100.0)


func _process(delta: float) -> void:
	if _notification_timer > 0.0:
		_notification_timer -= delta
		if _notification_timer <= 0.0:
			notification_label.visible = false


func update_keys(collected: int, required: int) -> void:
	keys_label.text = "Ключи: %d / %d" % [collected, required]
	if collected >= required:
		keys_label.modulate = Color(0.45, 1.0, 0.55, 1.0)
	else:
		keys_label.modulate = Color(1.0, 0.92, 0.65, 1.0)


func update_stamina(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = current
	if _stamina_fill_style != null:
		var ratio: float = current / maxf(1.0, maximum)
		if ratio <= 0.25:
			_stamina_fill_style.bg_color = Color(0.88, 0.28, 0.22, 1.0)
		elif ratio <= 0.50:
			_stamina_fill_style.bg_color = Color(0.92, 0.68, 0.22, 1.0)
		else:
			_stamina_fill_style.bg_color = Color(0.24, 0.78, 0.85, 1.0)


func set_prompt(message: String) -> void:
	if message.is_empty():
		prompt_label.visible = false
		prompt_label.text = ""
	else:
		prompt_label.text = message
		prompt_label.visible = true


func show_notification(message: String, duration: float = 2.8) -> void:
	notification_label.text = message
	notification_label.visible = true
	_notification_timer = duration


func show_victory() -> void:
	prompt_label.visible = false
	notification_label.visible = false
	victory_panel.visible = true


func show_defeat() -> void:
	prompt_label.visible = false
	notification_label.visible = false
	defeat_panel.visible = true


func _on_restart_button_pressed() -> void:
	restart_requested.emit()
