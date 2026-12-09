extends Node3D

## Main game coordinator: spawns keys, bakes navigation mesh after CSG build,
## activates AI monster, and connects player, exit door, and UI signals.

const KEY_SCENE: PackedScene = preload("res://scenes/key.tscn")
const REQUIRED_KEYS: int = 5

@onready var school_map: SchoolBuilder = $SchoolMap
@onready var school_interior_zone: Area3D = $SchoolInteriorZone
@onready var navigation_region: NavigationRegion3D = $NavigationRegion3D
@onready var player: CharacterBody3D = $Player
@onready var monster: CharacterBody3D = $Monster
@onready var monster2: CharacterBody3D = $Monster2
@onready var exit_door: StaticBody3D = $ExitDoor
@onready var keys_container: Node3D = $KeysContainer
@onready var ui: CanvasLayer = $UI
@onready var parkour: Node3D = $Parkour

var _collected_keys: int = 0
var _game_ended: bool = false


func _ready() -> void:
	player.stamina_changed.connect(_on_player_stamina_changed)
	monster.player_caught.connect(_on_monster_player_caught)
	monster2.player_caught.connect(_on_monster_player_caught)
	exit_door.prompt_changed.connect(_on_exit_door_prompt_changed)
	exit_door.escaped.connect(_on_exit_door_escaped)
	parkour.finished.connect(_on_parkour_finished)
	parkour.checkpoint_reached.connect(_on_parkour_checkpoint_reached)
	parkour.player_respawned.connect(_on_parkour_player_respawned)
	ui.restart_requested.connect(_on_restart_requested)
	school_interior_zone.body_entered.connect(_on_school_interior_zone_body_entered)
	school_interior_zone.body_exited.connect(_on_school_interior_zone_body_exited)

	_spawn_keys()
	exit_door.set_keys_progress(_collected_keys, REQUIRED_KEYS)
	ui.update_keys(_collected_keys, REQUIRED_KEYS)

	await _bake_navigation_and_start_monster()


func _spawn_keys() -> void:
	var positions: Array[Vector3] = school_map.get_key_spawn_positions()
	for i: int in range(positions.size()):
		var key_node: Area3D = KEY_SCENE.instantiate() as Area3D
		key_node.name = "Key_%d" % (i + 1)
		key_node.position = positions[i]
		keys_container.add_child(key_node)
		key_node.collected.connect(_on_key_collected)


func _bake_navigation_and_start_monster() -> void:
	# Allow CSG shapes inside SchoolMap to finalize meshes and static colliders
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame

	if not is_inside_tree():
		return

	var nav_mesh: NavigationMesh = navigation_region.navigation_mesh
	if nav_mesh == null:
		nav_mesh = NavigationMesh.new()
		navigation_region.navigation_mesh = nav_mesh

	nav_mesh.agent_radius = 0.45
	nav_mesh.agent_height = 2.0
	nav_mesh.agent_max_climb = 0.25
	nav_mesh.agent_max_slope = 45.0
	nav_mesh.cell_size = 0.25
	nav_mesh.cell_height = 0.25
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_BOTH
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav_mesh.geometry_source_group_name = &"nav_source"

	navigation_region.bake_navigation_mesh(false)
	var patrol_points: Array[Vector3] = school_map.get_patrol_points()
	for m_node: Node in get_tree().get_nodes_in_group("monsters"):
		if m_node.has_method("activate"):
			m_node.call("activate", player, patrol_points)


func _on_key_collected(_key_node: Node3D) -> void:
	if _game_ended:
		return
	_collected_keys += 1
	ui.update_keys(_collected_keys, REQUIRED_KEYS)
	exit_door.set_keys_progress(_collected_keys, REQUIRED_KEYS)
	if _collected_keys >= REQUIRED_KEYS:
		ui.show_notification("Все ключи собраны! Бегите к выходу!", 4.0)
	else:
		ui.show_notification("Подобран ключ (%d / %d)" % [_collected_keys, REQUIRED_KEYS], 2.5)


func _on_player_stamina_changed(current_stamina: float, max_stamina: float) -> void:
	ui.update_stamina(current_stamina, max_stamina)


func _on_exit_door_prompt_changed(message: String) -> void:
	if not _game_ended:
		ui.set_prompt(message)


func _on_exit_door_escaped() -> void:
	if _game_ended:
		return
	# The parkour now starts immediately after the exit door: the player
	# must traverse the 200-meter course (Z from -40 to -240) to finish.
	_deactivate_all_monsters()
	parkour.set_active(true)
	ui.show_notification("Пройдите паркур! Дистанция: 200 м", 3.0)


func _on_parkour_finished() -> void:
	if _game_ended:
		return
	_game_ended = true
	player.set_controls_enabled(false)
	ui.show_victory()


func _on_parkour_checkpoint_reached() -> void:
	if not _game_ended:
		ui.show_notification("Чекпоинт! Теперь вы на середине пути", 3.0)


func _on_parkour_player_respawned() -> void:
	if not _game_ended:
		ui.show_notification("Вы упали! Возврат к последней точке", 2.0)


func _on_monster_player_caught() -> void:
	if _game_ended:
		return
	_game_ended = true
	player.set_controls_enabled(false)
	_deactivate_all_monsters()
	ui.show_defeat()


func _deactivate_all_monsters() -> void:
	for m_node: Node in get_tree().get_nodes_in_group("monsters"):
		if m_node.has_method("deactivate"):
			m_node.call("deactivate")


func _on_restart_requested() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().reload_current_scene()


func _on_school_interior_zone_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		for m_node: Node in get_tree().get_nodes_in_group("monsters"):
			m_node.set("is_player_inside", true)


func _on_school_interior_zone_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		for m_node: Node in get_tree().get_nodes_in_group("monsters"):
			m_node.set("is_player_inside", false)
