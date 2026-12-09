class_name SchoolBuilder
extends Node3D

## Procedurally builds a large 3-wing horror school (Main Lobby, Left/Center/Right wings,
## North cross-passage, Exit Hall, 13 furnished rooms, and exterior starting courtyard)
## using Godot 4 CSG primitives and StandardMaterial3D.

const WALL_HEIGHT: float = 4.0
const WALL_THICKNESS: float = 0.24
const DADO_HEIGHT: float = 1.32
const TRIM_HEIGHT: float = 0.06

var _nav_geometry_root: Node3D
var _decor_root: Node3D
var _exterior_root: Node3D

var _mat_floor_corridor: StandardMaterial3D
var _mat_floor_classroom: StandardMaterial3D
var _mat_floor_gym: StandardMaterial3D
var _mat_floor_tile_light: StandardMaterial3D
var _mat_asphalt: StandardMaterial3D
var _mat_concrete: StandardMaterial3D
var _mat_wall_lower: StandardMaterial3D
var _mat_wall_lower_blue: StandardMaterial3D
var _mat_wall_trim: StandardMaterial3D
var _mat_wall_upper: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_blackboard: StandardMaterial3D
var _mat_wood_desk: StandardMaterial3D
var _mat_wood_dark: StandardMaterial3D
var _mat_metal_locker: StandardMaterial3D
var _mat_metal_dark: StandardMaterial3D
var _mat_lab_top: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _mat_fixture_housing: StandardMaterial3D
var _mat_fixture_glow: StandardMaterial3D
var _book_materials: Array[StandardMaterial3D] = []

var _flickering_lights: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 40413
	build_school()


func _process(delta: float) -> void:
	for entry: Dictionary in _flickering_lights:
		var light: OmniLight3D = entry["light"] as OmniLight3D
		var mat: StandardMaterial3D = entry["material"] as StandardMaterial3D
		var base_energy: float = entry["base_energy"] as float
		var timer: float = (entry["timer"] as float) - delta
		if timer <= 0.0:
			var roll: float = _rng.randf()
			if roll < 0.14:
				light.light_energy = 0.03
				mat.emission_energy_multiplier = 0.15
				timer = _rng.randf_range(0.04, 0.12)
			elif roll < 0.30:
				light.light_energy = base_energy * _rng.randf_range(0.35, 0.70)
				mat.emission_energy_multiplier = 0.9
				timer = _rng.randf_range(0.06, 0.18)
			else:
				light.light_energy = base_energy
				mat.emission_energy_multiplier = 2.2
				timer = _rng.randf_range(0.45, 2.4)
		entry["timer"] = timer


func build_school() -> void:
	for child: Node in get_children():
		child.queue_free()
	_flickering_lights.clear()

	_init_materials()

	_nav_geometry_root = Node3D.new()
	_nav_geometry_root.name = "NavGeometry"
	_nav_geometry_root.add_to_group("nav_source")
	add_child(_nav_geometry_root)

	_decor_root = Node3D.new()
	_decor_root.name = "CeilingAndDecor"
	add_child(_decor_root)

	_exterior_root = Node3D.new()
	_exterior_root.name = "ExteriorCourtyard"
	add_child(_exterior_root)

	_build_corridors_lobby_and_exit()
	_build_all_rooms()
	_build_corridor_and_lobby_props()
	_build_exterior_courtyard()
	_build_ceilings_and_lights()


func get_key_spawn_positions() -> Array[Vector3]:
	var all_positions: Array[Vector3] = [
		Vector3(-33.0, 1.05, 6.2),    # 1. Cafeteria dining table (Left Wing)
		Vector3(-30.5, 1.05, -16.0),  # 2. Library reading table (Left Wing)
		Vector3(-29.0, 1.05, -29.0),  # 3. Storage Room 1 crate table (Left Wing North)
		Vector3(-16.7, 1.05, -0.2),   # 4. Classroom L1 teacher's desk (Left Wing)
		Vector3(-6.9, 1.08, 0.0),     # 5. Physics Lab demo bench (Center Wing)
		Vector3(9.0, 1.08, 5.4),      # 6. Chemistry Lab worktable (Center Wing)
		Vector3(9.2, 1.05, -20.4),    # 7. Classroom C2 student desk (Center Wing North)
		Vector3(17.7, 1.05, -22.0),   # 8. Archive / Storage 2 crate table (Right Wing)
		Vector3(35.2, 0.90, -5.8),    # 9. Gymnasium bench (Right Wing)
		Vector3(30.5, 1.05, -26.2),   # 10. Classroom R2 teacher's desk (Right Wing North)
	]
	var count: int = min(5, all_positions.size())
	var result: Array[Vector3] = []
	# Simple random selection of 5 positions
	var indices: Array[int] = []
	for i: int in range(all_positions.size()):
		indices.append(i)
	indices.shuffle()
	for i: int in range(count):
		result.append(all_positions[indices[i]])
	return result


func get_patrol_points() -> Array[Vector3]:
	return [
		# Main Lobby
		Vector3(-18.0, 0.1, 16.5),
		Vector3(0.0, 0.1, 16.5),
		Vector3(18.0, 0.1, 16.5),
		# Left Wing corridor & rooms
		Vector3(-23.6, 0.1, 6.0),
		Vector3(-23.6, 0.1, -12.0),
		Vector3(-23.6, 0.1, -32.0),
		Vector3(-31.0, 0.1, 3.0),     # Cafeteria
		Vector3(-30.5, 0.1, -16.0),   # Library
		Vector3(-29.0, 0.1, -29.0),   # Storage 1
		Vector3(-16.7, 0.1, 3.0),     # Classroom L1
		Vector3(-16.7, 0.1, -21.0),   # Classroom L2
		# Center Wing corridor & rooms
		Vector3(0.0, 0.1, 5.0),
		Vector3(0.0, 0.1, -12.0),
		Vector3(0.0, 0.1, -32.5),
		Vector3(0.0, 0.1, -37.2),     # Exit Hall
		Vector3(-6.9, 0.1, 3.0),      # Physics Lab
		Vector3(6.9, 0.1, 3.0),       # Chemistry Lab
		Vector3(-6.9, 0.1, -19.0),    # Classroom C1
		Vector3(6.9, 0.1, -19.0),     # Classroom C2
		# North Cross-Passage
		Vector3(-12.0, 0.1, -32.75),
		Vector3(12.0, 0.1, -32.75),
		# Right Wing corridor & rooms
		Vector3(23.6, 0.1, 6.0),
		Vector3(23.6, 0.1, -12.0),
		Vector3(23.6, 0.1, -32.0),
		Vector3(16.7, 0.1, 3.0),      # Classroom R1
		Vector3(17.7, 0.1, -22.0),    # Archive / Storage 2
		Vector3(32.0, 0.1, 0.0),      # Gymnasium
		Vector3(30.5, 0.1, -22.0),    # Classroom R2
	]


func _init_materials() -> void:
	_mat_floor_corridor = _make_mat(Color(0.11, 0.12, 0.13), 0.52, 0.08)
	_mat_floor_classroom = _make_mat(Color(0.16, 0.13, 0.10), 0.64, 0.04)
	_mat_floor_gym = _make_mat(Color(0.28, 0.19, 0.11), 0.45, 0.04)
	_mat_floor_tile_light = _make_mat(Color(0.18, 0.19, 0.21), 0.48, 0.06)
	_mat_asphalt = _make_mat(Color(0.08, 0.09, 0.10), 0.92, 0.0)
	_mat_concrete = _make_mat(Color(0.32, 0.33, 0.34), 0.88, 0.0)
	_mat_wall_lower = _make_mat(Color(0.10, 0.21, 0.17), 0.78, 0.02)
	_mat_wall_lower_blue = _make_mat(Color(0.11, 0.17, 0.25), 0.76, 0.02)
	_mat_wall_trim = _make_mat(Color(0.19, 0.12, 0.08), 0.58, 0.05)
	_mat_wall_upper = _make_mat(Color(0.56, 0.57, 0.54), 0.90, 0.0)
	_mat_ceiling = _make_mat(Color(0.38, 0.39, 0.38), 0.94, 0.0)
	_mat_blackboard = _make_mat(Color(0.04, 0.15, 0.08), 0.92, 0.0)
	_mat_wood_desk = _make_mat(Color(0.36, 0.24, 0.14), 0.56, 0.04)
	_mat_wood_dark = _make_mat(Color(0.20, 0.13, 0.08), 0.62, 0.04)
	_mat_metal_locker = _make_mat(Color(0.20, 0.26, 0.31), 0.42, 0.68)
	_mat_metal_dark = _make_mat(Color(0.11, 0.12, 0.13), 0.45, 0.75)
	_mat_lab_top = _make_mat(Color(0.08, 0.09, 0.10), 0.35, 0.12)

	_mat_glass = StandardMaterial3D.new()
	_mat_glass.albedo_color = Color(0.45, 0.58, 0.76, 0.16)
	_mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glass.roughness = 0.08
	_mat_glass.metallic = 0.15

	_mat_fixture_housing = _make_mat(Color(0.22, 0.23, 0.24), 0.5, 0.4)

	_mat_fixture_glow = StandardMaterial3D.new()
	_mat_fixture_glow.albedo_color = Color(0.85, 0.94, 1.0)
	_mat_fixture_glow.emission_enabled = true
	_mat_fixture_glow.emission = Color(0.75, 0.90, 1.0)
	_mat_fixture_glow.emission_energy_multiplier = 2.2

	_book_materials = [
		_make_mat(Color(0.42, 0.12, 0.12), 0.80, 0.0),
		_make_mat(Color(0.12, 0.20, 0.38), 0.80, 0.0),
		_make_mat(Color(0.15, 0.30, 0.18), 0.80, 0.0),
		_make_mat(Color(0.45, 0.34, 0.14), 0.80, 0.0),
	]


func _make_mat(color: Color, rough: float, metal: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	mat.metallic = metal
	return mat


func _add_box(
	parent: Node3D,
	box_name: String,
	pos: Vector3,
	box_size: Vector3,
	mat: Material,
	collision: bool = true,
	cast_shadow: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
) -> CSGBox3D:
	var box := CSGBox3D.new()
	box.name = box_name
	box.position = pos
	box.size = box_size
	box.material = mat
	box.use_collision = collision
	box.cast_shadow = cast_shadow
	parent.add_child(box)
	return box


func _add_two_tone_wall(
	parent: Node3D,
	wall_name: String,
	start_pos: Vector3,
	end_pos: Vector3,
	y_bottom: float = 0.0,
	y_top: float = WALL_HEIGHT,
	use_blue_dado: bool = false
) -> void:
	var diff: Vector3 = end_pos - start_pos
	var length: float = Vector2(diff.x, diff.z).length()
	if length < 0.05:
		return

	var center_xz := Vector3((start_pos.x + end_pos.x) * 0.5, 0.0, (start_pos.z + end_pos.z) * 0.5)
	var angle: float = atan2(diff.x, diff.z)

	var wall_holder := Node3D.new()
	wall_holder.name = wall_name
	wall_holder.position = center_xz
	wall_holder.rotation.y = angle
	parent.add_child(wall_holder)

	var dado_mat: StandardMaterial3D = _mat_wall_lower_blue if use_blue_dado else _mat_wall_lower

	if y_bottom < DADO_HEIGHT and y_top > y_bottom:
		var lower_bot: float = y_bottom
		var lower_top: float = minf(y_top, DADO_HEIGHT)
		var lower_h: float = lower_top - lower_bot
		if lower_h > 0.01:
			_add_box(wall_holder, "Lower", Vector3(0.0, lower_bot + lower_h * 0.5, 0.0), Vector3(WALL_THICKNESS, lower_h, length), dado_mat, true)

	var trim_top_y: float = DADO_HEIGHT + TRIM_HEIGHT
	if y_bottom < trim_top_y and y_top > DADO_HEIGHT:
		var trim_bot: float = maxf(y_bottom, DADO_HEIGHT)
		var trim_top: float = minf(y_top, trim_top_y)
		var trim_h: float = trim_top - trim_bot
		if trim_h > 0.01:
			_add_box(wall_holder, "Trim", Vector3(0.0, trim_bot + trim_h * 0.5, 0.0), Vector3(WALL_THICKNESS + 0.03, trim_h, length), _mat_wall_trim, true)

	if y_top > trim_top_y:
		var upper_bot: float = maxf(y_bottom, trim_top_y)
		var upper_top: float = y_top
		var upper_h: float = upper_top - upper_bot
		if upper_h > 0.01:
			_add_box(wall_holder, "Upper", Vector3(0.0, upper_bot + upper_h * 0.5, 0.0), Vector3(WALL_THICKNESS, upper_h, length), _mat_wall_upper, true)


func _add_window_wall(
	parent: Node3D,
	wall_name: String,
	start_pos: Vector3,
	end_pos: Vector3,
	window_count: int = 2,
	window_width: float = 2.2,
	use_blue_dado: bool = false
) -> void:
	var diff: Vector3 = end_pos - start_pos
	var total_len: float = Vector2(diff.x, diff.z).length()
	var dir: Vector3 = diff.normalized()

	var sill_y: float = 1.05
	var head_y: float = 3.05

	_add_two_tone_wall(parent, wall_name + "_Sill", start_pos, end_pos, 0.0, sill_y, use_blue_dado)
	_add_two_tone_wall(parent, wall_name + "_Header", start_pos, end_pos, head_y, WALL_HEIGHT, use_blue_dado)

	var total_win_len: float = float(window_count) * window_width
	var pillar_count: int = window_count + 1
	var pillar_len: float = maxf(0.3, (total_len - total_win_len) / float(pillar_count))

	var cursor: float = 0.0
	for i: int in range(window_count):
		var p_start: Vector3 = start_pos + dir * cursor
		var p_end: Vector3 = start_pos + dir * (cursor + pillar_len)
		_add_two_tone_wall(parent, "%s_Pillar_%d" % [wall_name, i], p_start, p_end, sill_y, head_y, use_blue_dado)
		cursor += pillar_len

		var w_start: Vector3 = start_pos + dir * cursor
		var w_end: Vector3 = start_pos + dir * (cursor + window_width)
		_add_window_frame(w_start, w_end, sill_y, head_y, "%s_Win_%d" % [wall_name, i])
		cursor += window_width

	var last_start: Vector3 = start_pos + dir * cursor
	_add_two_tone_wall(parent, wall_name + "_LastPillar", last_start, end_pos, sill_y, head_y, use_blue_dado)


func _add_doorway_wall(
	parent: Node3D,
	wall_name: String,
	start_pos: Vector3,
	end_pos: Vector3,
	door_center_t: float = 0.5,
	door_width: float = 2.6,
	door_height: float = 3.0,
	use_blue_dado: bool = false
) -> void:
	var diff: Vector3 = end_pos - start_pos
	var total_len: float = Vector2(diff.x, diff.z).length()
	var dir: Vector3 = diff.normalized()
	var door_center_dist: float = clampf(total_len * door_center_t, door_width * 0.5 + 0.2, total_len - door_width * 0.5 - 0.2)
	var d_start: Vector3 = start_pos + dir * (door_center_dist - door_width * 0.5)
	var d_end: Vector3 = start_pos + dir * (door_center_dist + door_width * 0.5)

	_add_two_tone_wall(parent, wall_name + "_A", start_pos, d_start, 0.0, WALL_HEIGHT, use_blue_dado)
	_add_two_tone_wall(parent, wall_name + "_B", d_end, end_pos, 0.0, WALL_HEIGHT, use_blue_dado)
	_add_two_tone_wall(parent, wall_name + "_Top", d_start, d_end, door_height, WALL_HEIGHT, use_blue_dado)


func _add_window_frame(
	start_pos: Vector3,
	end_pos: Vector3,
	sill_y: float,
	head_y: float,
	win_name: String
) -> void:
	var diff: Vector3 = end_pos - start_pos
	var width: float = Vector2(diff.x, diff.z).length()
	var center_xz := Vector3((start_pos.x + end_pos.x) * 0.5, 0.0, (start_pos.z + end_pos.z) * 0.5)
	var angle: float = atan2(diff.x, diff.z)
	var height: float = head_y - sill_y
	var mid_y: float = sill_y + height * 0.5

	var holder := Node3D.new()
	holder.name = win_name
	holder.position = center_xz
	holder.rotation.y = angle
	_decor_root.add_child(holder)

	_add_box(holder, "Glass", Vector3(0.0, mid_y, 0.0), Vector3(0.04, height, width), _mat_glass, true, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(holder, "SillTrim", Vector3(0.0, sill_y + 0.03, 0.0), Vector3(0.28, 0.06, width + 0.04), _mat_wood_dark, false)
	_add_box(holder, "TopTrim", Vector3(0.0, head_y - 0.03, 0.0), Vector3(0.26, 0.06, width + 0.04), _mat_wood_dark, false)
	_add_box(holder, "MullionV", Vector3(0.0, mid_y, 0.0), Vector3(0.08, height, 0.06), _mat_wood_dark, false)
	_add_box(holder, "MullionH", Vector3(0.0, mid_y + 0.15, 0.0), Vector3(0.08, 0.05, width), _mat_wood_dark, false)


func _build_corridors_lobby_and_exit() -> void:
	# 1. Floors for Main Lobby, 3 Wings (Z: -35 to +13), North Cross-Passage, Exit Hall
	_add_box(_nav_geometry_root, "LobbyFloor", Vector3(0.0, -0.2, 16.5), Vector3(52.0, 0.4, 7.0), _mat_floor_tile_light, true)
	_add_box(_nav_geometry_root, "LeftWingFloor", Vector3(-23.6, -0.2, -11.0), Vector3(4.8, 0.4, 48.0), _mat_floor_corridor, true)
	_add_box(_nav_geometry_root, "CenterWingFloor", Vector3(0.0, -0.2, -11.0), Vector3(4.8, 0.4, 48.0), _mat_floor_corridor, true)
	_add_box(_nav_geometry_root, "RightWingFloor", Vector3(23.6, -0.2, -11.0), Vector3(4.8, 0.4, 48.0), _mat_floor_corridor, true)
	_add_box(_nav_geometry_root, "NorthCrossLeftFloor", Vector3(-11.8, -0.2, -32.75), Vector3(18.8, 0.4, 4.5), _mat_floor_corridor, true)
	_add_box(_nav_geometry_root, "NorthCrossRightFloor", Vector3(11.8, -0.2, -32.75), Vector3(18.8, 0.4, 4.5), _mat_floor_corridor, true)
	_add_box(_nav_geometry_root, "ExitHallFloor", Vector3(0.0, -0.2, -37.5), Vector3(6.4, 0.4, 5.0), _mat_floor_corridor, true)

	# 2. Main Lobby exterior walls (Z = +20.0, X = -26..+26) with 3.2m central main entrance
	_add_window_wall(_nav_geometry_root, "Lobby_SouthW", Vector3(-26.0, 0.0, 20.0), Vector3(-2.8, 0.0, 20.0), 5, 2.6)
	_add_two_tone_wall(_nav_geometry_root, "Lobby_EntrL", Vector3(-2.8, 0.0, 20.0), Vector3(-1.6, 0.0, 20.0))
	_add_two_tone_wall(_nav_geometry_root, "Lobby_EntrTop", Vector3(-1.6, 0.0, 20.0), Vector3(1.6, 0.0, 20.0), 3.2, WALL_HEIGHT)
	_add_two_tone_wall(_nav_geometry_root, "Lobby_EntrR", Vector3(1.6, 0.0, 20.0), Vector3(2.8, 0.0, 20.0))
	_add_window_wall(_nav_geometry_root, "Lobby_SouthE", Vector3(2.8, 0.0, 20.0), Vector3(26.0, 0.0, 20.0), 5, 2.6)

	_add_window_wall(_nav_geometry_root, "Lobby_WestWall", Vector3(-26.0, 0.0, 13.0), Vector3(-26.0, 0.0, 20.0), 2, 1.8)
	_add_window_wall(_nav_geometry_root, "Lobby_EastWall", Vector3(26.0, 0.0, 13.0), Vector3(26.0, 0.0, 20.0), 2, 1.8)
	# Lobby North wall segments between the 3 wing openings
	_add_two_tone_wall(_nav_geometry_root, "Lobby_NorthW", Vector3(-21.2, 0.0, 13.0), Vector3(-2.4, 0.0, 13.0))
	_add_two_tone_wall(_nav_geometry_root, "Lobby_NorthE", Vector3(2.4, 0.0, 13.0), Vector3(21.2, 0.0, 13.0))

	# 3. Left Wing corridor walls (not covered by rooms)
	_add_two_tone_wall(_nav_geometry_root, "LW_West_S", Vector3(-26.0, 0.0, 10.0), Vector3(-26.0, 0.0, 13.0))
	_add_window_wall(_nav_geometry_root, "LW_West_Mid", Vector3(-26.0, 0.0, -10.0), Vector3(-26.0, 0.0, -4.0), 2, 1.8)
	_add_two_tone_wall(_nav_geometry_root, "LW_West_Gap", Vector3(-26.0, 0.0, -25.0), Vector3(-26.0, 0.0, -22.0))
	_add_two_tone_wall(_nav_geometry_root, "LW_West_N", Vector3(-26.0, 0.0, -35.0), Vector3(-26.0, 0.0, -33.0))
	_add_window_wall(_nav_geometry_root, "LW_NorthCap", Vector3(-26.0, 0.0, -35.0), Vector3(-21.2, 0.0, -35.0), 1, 2.2)

	_add_two_tone_wall(_nav_geometry_root, "LW_East_S", Vector3(-21.2, 0.0, 8.0), Vector3(-21.2, 0.0, 13.0))
	_add_window_wall(_nav_geometry_root, "LW_East_Mid", Vector3(-21.2, 0.0, -16.0), Vector3(-21.2, 0.0, -2.0), 3, 2.4)
	_add_window_wall(_nav_geometry_root, "LW_East_N", Vector3(-21.2, 0.0, -30.5), Vector3(-21.2, 0.0, -26.0), 1, 2.0)

	# 4. Center Wing corridor walls (not covered by rooms)
	_add_two_tone_wall(_nav_geometry_root, "CW_West_S", Vector3(-2.4, 0.0, 8.0), Vector3(-2.4, 0.0, 13.0))
	_add_window_wall(_nav_geometry_root, "CW_West_Mid", Vector3(-2.4, 0.0, -14.0), Vector3(-2.4, 0.0, -2.0), 3, 2.2)
	_add_window_wall(_nav_geometry_root, "CW_West_N", Vector3(-2.4, 0.0, -30.5), Vector3(-2.4, 0.0, -24.0), 2, 1.8)

	_add_two_tone_wall(_nav_geometry_root, "CW_East_S", Vector3(2.4, 0.0, 8.0), Vector3(2.4, 0.0, 13.0))
	_add_window_wall(_nav_geometry_root, "CW_East_Mid", Vector3(2.4, 0.0, -14.0), Vector3(2.4, 0.0, -2.0), 3, 2.2)
	_add_window_wall(_nav_geometry_root, "CW_East_N", Vector3(2.4, 0.0, -30.5), Vector3(2.4, 0.0, -24.0), 2, 1.8)

	# 5. Right Wing corridor walls (not covered by rooms)
	_add_two_tone_wall(_nav_geometry_root, "RW_West_S", Vector3(21.2, 0.0, 8.0), Vector3(21.2, 0.0, 13.0))
	_add_window_wall(_nav_geometry_root, "RW_West_Mid", Vector3(21.2, 0.0, -18.0), Vector3(21.2, 0.0, -2.0), 4, 2.2)
	_add_window_wall(_nav_geometry_root, "RW_West_N", Vector3(21.2, 0.0, -30.5), Vector3(21.2, 0.0, -26.0), 1, 2.0)

	_add_two_tone_wall(_nav_geometry_root, "RW_East_S", Vector3(26.0, 0.0, 8.0), Vector3(26.0, 0.0, 13.0))
	_add_window_wall(_nav_geometry_root, "RW_East_Mid", Vector3(26.0, 0.0, -16.0), Vector3(26.0, 0.0, -8.0), 2, 2.2)
	_add_window_wall(_nav_geometry_root, "RW_East_N", Vector3(26.0, 0.0, -35.0), Vector3(26.0, 0.0, -28.0), 2, 2.0)
	_add_window_wall(_nav_geometry_root, "RW_NorthCap", Vector3(21.2, 0.0, -35.0), Vector3(26.0, 0.0, -35.0), 1, 2.2)

	# 6. North Cross-Passage walls (Z = -35.0 and Z = -30.5)
	_add_window_wall(_nav_geometry_root, "NorthCross_NL", Vector3(-21.2, 0.0, -35.0), Vector3(-3.2, 0.0, -35.0), 4, 2.4)
	_add_window_wall(_nav_geometry_root, "NorthCross_SL", Vector3(-21.2, 0.0, -30.5), Vector3(-2.4, 0.0, -30.5), 4, 2.4)
	_add_window_wall(_nav_geometry_root, "NorthCross_NR", Vector3(3.2, 0.0, -35.0), Vector3(21.2, 0.0, -35.0), 4, 2.4)
	_add_window_wall(_nav_geometry_root, "NorthCross_SR", Vector3(2.4, 0.0, -30.5), Vector3(21.2, 0.0, -30.5), 4, 2.4)

	# 7. Exit Hall (Z: -40.0 to -35.0, X: -3.2 to +3.2)
	_add_two_tone_wall(_nav_geometry_root, "ExitHall_WallL", Vector3(-3.2, 0.0, -40.0), Vector3(-3.2, 0.0, -35.0))
	_add_two_tone_wall(_nav_geometry_root, "ExitHall_WallR", Vector3(3.2, 0.0, -40.0), Vector3(3.2, 0.0, -35.0))
	_add_two_tone_wall(_nav_geometry_root, "ExitHall_BackL", Vector3(-3.2, 0.0, -40.0), Vector3(-1.3, 0.0, -40.0))
	_add_two_tone_wall(_nav_geometry_root, "ExitHall_BackR", Vector3(1.3, 0.0, -40.0), Vector3(3.2, 0.0, -40.0))
	_add_two_tone_wall(_nav_geometry_root, "ExitHall_BackTop", Vector3(-1.3, 0.0, -40.0), Vector3(1.3, 0.0, -40.0), 3.0, WALL_HEIGHT)


func _build_all_rooms() -> void:
	# Left Wing rooms
	_build_cafeteria()
	_build_library()
	_build_storage_room("Storage1", -32.0, -26.0, -33.0, -25.0, true)
	_build_standard_classroom("Classroom_L1", -21.2, -12.2, -2.0, 8.0, true, true)
	_build_standard_classroom("Classroom_L2", -21.2, -12.2, -26.0, -16.0, true, false)

	# Center Wing rooms
	_build_lab_room("PhysicsLab", -11.4, -2.4, -2.0, 8.0, false, true)
	_build_standard_classroom("Classroom_C1", -11.4, -2.4, -24.0, -14.0, false, false)
	_build_lab_room("ChemistryLab", 2.4, 11.4, -2.0, 8.0, true, true)
	_build_standard_classroom("Classroom_C2", 2.4, 11.4, -24.0, -14.0, true, false)

	# Right Wing rooms
	_build_standard_classroom("Classroom_R1", 12.2, 21.2, -2.0, 8.0, false, true)
	_build_storage_room("ArchiveStorage2", 14.2, 21.2, -26.0, -18.0, false)
	_build_gymnasium()
	_build_standard_classroom("Classroom_R2", 26.0, 35.0, -28.0, -16.0, true, true)


func _build_room_shell(
	room_name: String,
	x_min: float,
	x_max: float,
	z_min: float,
	z_max: float,
	door_on_east_wall: bool,
	door_width: float = 2.6,
	floor_mat: Material = null,
	use_blue_dado: bool = false
) -> Node3D:
	var room := Node3D.new()
	room.name = room_name
	_nav_geometry_root.add_child(room)

	var cx: float = (x_min + x_max) * 0.5
	var cz: float = (z_min + z_max) * 0.5
	var w: float = x_max - x_min
	var l: float = z_max - z_min

	_add_box(room, "Floor", Vector3(cx, -0.2, cz), Vector3(w, 0.4, l), floor_mat if floor_mat != null else _mat_floor_classroom, true)

	if door_on_east_wall:
		_add_doorway_wall(room, "DoorWall", Vector3(x_max, 0.0, z_min), Vector3(x_max, 0.0, z_max), 0.5, door_width, 3.0, use_blue_dado)
		_add_window_wall(room, "OuterWall", Vector3(x_min, 0.0, z_min), Vector3(x_min, 0.0, z_max), 2, 2.4, use_blue_dado)
	else:
		_add_doorway_wall(room, "DoorWall", Vector3(x_min, 0.0, z_min), Vector3(x_min, 0.0, z_max), 0.5, door_width, 3.0, use_blue_dado)
		_add_window_wall(room, "OuterWall", Vector3(x_max, 0.0, z_min), Vector3(x_max, 0.0, z_max), 2, 2.4, use_blue_dado)

	_add_two_tone_wall(room, "NorthWall", Vector3(x_min, 0.0, z_min), Vector3(x_max, 0.0, z_min), 0.0, WALL_HEIGHT, use_blue_dado)
	_add_two_tone_wall(room, "SouthWall", Vector3(x_min, 0.0, z_max), Vector3(x_max, 0.0, z_max), 0.0, WALL_HEIGHT, use_blue_dado)
	return room


func _build_standard_classroom(
	room_name: String,
	x_min: float,
	x_max: float,
	z_min: float,
	z_max: float,
	door_on_west: bool,
	face_north: bool
) -> void:
	# door_on_west == true means corridor is at x_min (so doorway is on West wall, OuterWall on East)
	var room: Node3D = _build_room_shell(room_name, x_min, x_max, z_min, z_max, not door_on_west, 2.6, _mat_floor_classroom, false)

	var cx: float = (x_min + x_max) * 0.5
	var front_z: float = z_min if face_north else z_max
	var back_z: float = z_max if face_north else z_min
	var dir_in: float = 1.0 if face_north else -1.0

	_build_blackboard(room, Vector3(cx, 1.85, front_z + dir_in * 0.16), face_north)
	_build_teacher_desk(room, Vector3(cx, 0.0, front_z + dir_in * 1.8), dir_in)

	var col_xs: Array[float] = [cx - 2.3, cx, cx + 2.3]
	var row_zs: Array[float] = [front_z + dir_in * 3.8, front_z + dir_in * 6.4]
	for rz: float in row_zs:
		for dx: float in col_xs:
			_build_student_desk(room, Vector3(dx, 0.0, rz), dir_in)

	_build_bookcase(room, Vector3(cx - 2.0, 0.0, back_z - dir_in * 0.36), -dir_in)
	_build_bookcase(room, Vector3(cx + 2.0, 0.0, back_z - dir_in * 0.36), -dir_in)


func _build_lab_room(
	room_name: String,
	x_min: float,
	x_max: float,
	z_min: float,
	z_max: float,
	door_on_west: bool,
	is_physics: bool
) -> void:
	var room: Node3D = _build_room_shell(room_name, x_min, x_max, z_min, z_max, not door_on_west, 2.6, _mat_floor_tile_light, true)
	var cx: float = (x_min + x_max) * 0.5

	_build_blackboard(room, Vector3(cx, 1.85, z_min + 0.16), true)

	# Front demonstration lab counter
	_build_lab_table(room, Vector3(cx, 0.0, z_min + 2.0), 2.8, 0.9, is_physics)

	# 4 student lab workbenches (2x2 with generous aisles)
	var lab_xs: Array[float] = [cx - 2.1, cx + 2.1]
	var lab_zs: Array[float] = [z_min + 4.8, z_min + 7.4]
	for lz: float in lab_zs:
		for lx: float in lab_xs:
			_build_lab_table(room, Vector3(lx, 0.0, lz), 2.1, 0.85, is_physics)

	_build_bookcase(room, Vector3(cx - 2.1, 0.0, z_max - 0.36), -1.0)
	_build_bookcase(room, Vector3(cx + 2.1, 0.0, z_max - 0.36), -1.0)


func _build_lab_table(parent: Node3D, pos: Vector3, width: float, depth: float, is_physics: bool) -> void:
	var tbl := Node3D.new()
	tbl.name = "LabTable"
	tbl.position = pos
	parent.add_child(tbl)

	_add_box(tbl, "Base", Vector3(0.0, 0.41, 0.0), Vector3(width - 0.1, 0.82, depth - 0.1), _mat_wood_dark, true)
	_add_box(tbl, "Top", Vector3(0.0, 0.85, 0.0), Vector3(width, 0.06, depth), _mat_lab_top, true)

	# Simple lab props on table (non-colliding so players smoothly brush past)
	if is_physics:
		_add_box(tbl, "Oscilloscope", Vector3(-width * 0.25, 1.01, 0.0), Vector3(0.32, 0.26, 0.26), _mat_metal_locker, false)
	else:
		_add_box(tbl, "Rack", Vector3(width * 0.22, 0.96, 0.0), Vector3(0.36, 0.16, 0.14), _mat_metal_dark, false)
		_add_box(tbl, "BeakerBox", Vector3(-width * 0.2, 0.96, 0.05), Vector3(0.14, 0.18, 0.14), _mat_glass, false)


func _build_cafeteria() -> void:
	# X: -36..-26, Z: -4..+10, doorway on East wall (-26)
	var room: Node3D = _build_room_shell("Cafeteria", -36.0, -26.0, -4.0, 10.0, true, 2.8, _mat_floor_tile_light, true)

	# Serving counter along North wall (Z = -2.2)
	_add_box(room, "ServingCounter", Vector3(-31.0, 0.5, -2.2), Vector3(7.4, 1.0, 0.95), _mat_metal_locker, true)
	_add_box(room, "CounterTop", Vector3(-31.0, 1.03, -2.2), Vector3(7.5, 0.06, 1.05), _mat_lab_top, true)

	# 4 Long cafeteria dining tables with attached bench seating
	var table_xs: Array[float] = [-33.0, -29.0]
	var table_zs: Array[float] = [1.5, 6.2]
	for tz: float in table_zs:
		for tx: float in table_xs:
			_build_dining_table(room, Vector3(tx, 0.0, tz))


func _build_dining_table(parent: Node3D, pos: Vector3) -> void:
	var tbl := Node3D.new()
	tbl.name = "DiningTable"
	tbl.position = pos
	parent.add_child(tbl)

	_add_box(tbl, "TableTop", Vector3(0.0, 0.76, 0.0), Vector3(2.2, 0.06, 0.9), _mat_wood_desk, true)
	_add_box(tbl, "LegL", Vector3(-0.85, 0.37, 0.0), Vector3(0.1, 0.74, 0.75), _mat_metal_dark, true)
	_add_box(tbl, "LegR", Vector3(0.85, 0.37, 0.0), Vector3(0.1, 0.74, 0.75), _mat_metal_dark, true)
	_add_box(tbl, "BenchN", Vector3(0.0, 0.44, -0.72), Vector3(2.1, 0.06, 0.34), _mat_wood_desk, true)
	_add_box(tbl, "BenchS", Vector3(0.0, 0.44, 0.72), Vector3(2.1, 0.06, 0.34), _mat_wood_desk, true)


func _build_library() -> void:
	# X: -35..-26, Z: -22..-10, doorway on East wall (-26)
	var room: Node3D = _build_room_shell("Library", -35.0, -26.0, -22.0, -10.0, true, 2.6, _mat_floor_classroom, false)

	# Tall library bookshelf rows with wide walkable aisles
	var shelf_xs: Array[float] = [-33.4, -30.5, -28.0]
	for sx: float in shelf_xs:
		_build_bookcase(room, Vector3(sx, 0.0, -20.2), 1.0)
		_build_bookcase(room, Vector3(sx, 0.0, -11.8), -1.0)

	# Central reading tables
	_build_reading_table(room, Vector3(-30.5, 0.0, -16.0))


func _build_reading_table(parent: Node3D, pos: Vector3) -> void:
	var tbl := Node3D.new()
	tbl.name = "ReadingTable"
	tbl.position = pos
	parent.add_child(tbl)

	_add_box(tbl, "Top", Vector3(0.0, 0.76, 0.0), Vector3(2.2, 0.06, 1.1), _mat_wood_dark, true)
	_add_box(tbl, "LegL", Vector3(-0.92, 0.37, 0.0), Vector3(0.08, 0.74, 0.9), _mat_metal_dark, true)
	_add_box(tbl, "LegR", Vector3(0.92, 0.37, 0.0), Vector3(0.08, 0.74, 0.9), _mat_metal_dark, true)
	_build_chair(tbl, Vector3(-0.5, 0.0, -0.78), false)
	_build_chair(tbl, Vector3(0.5, 0.0, 0.78), true)


func _build_storage_room(
	room_name: String,
	x_min: float,
	x_max: float,
	z_min: float,
	z_max: float,
	door_on_east: bool
) -> void:
	var room: Node3D = _build_room_shell(room_name, x_min, x_max, z_min, z_max, door_on_east, 2.4, _mat_floor_corridor, false)
	var cx: float = (x_min + x_max) * 0.5
	var cz: float = (z_min + z_max) * 0.5

	# Crates and metal storage racks along North/South walls
	_add_box(room, "RackN", Vector3(cx, 1.05, z_min + 0.45), Vector3(3.2, 2.1, 0.6), _mat_metal_locker, true)
	_add_box(room, "RackS", Vector3(cx, 1.05, z_max - 0.45), Vector3(3.2, 2.1, 0.6), _mat_metal_locker, true)
	_add_box(room, "CrateTable", Vector3(cx, 0.42, cz), Vector3(1.4, 0.84, 1.0), _mat_wood_dark, true)
	_add_box(room, "CrateSmall", Vector3(cx - 1.4, 0.32, cz + 0.8), Vector3(0.64, 0.64, 0.64), _mat_wood_desk, true)


func _build_gymnasium() -> void:
	# X: +26..+38, Z: -8..+8, wide 3.0m doorway on West wall (+26)
	var room: Node3D = _build_room_shell("Gymnasium", 26.0, 38.0, -8.0, 8.0, false, 3.0, _mat_floor_gym, true)

	# Basketball backboards at North and South ends
	for end_sign: int in [-1, 1]:
		var bz: float = float(end_sign) * 7.6
		_add_box(room, "BackboardSupport", Vector3(32.0, 2.9, bz), Vector3(0.25, 0.25, 0.6), _mat_metal_dark, false)
		_add_box(room, "Backboard", Vector3(32.0, 3.0, bz - float(end_sign) * 0.3), Vector3(1.8, 1.1, 0.08), _mat_wall_upper, false)
		_add_box(room, "Hoop", Vector3(32.0, 2.65, bz - float(end_sign) * 0.6), Vector3(0.5, 0.05, 0.5), _mat_metal_dark, false)

	# Gym benches along East wall and North-East corner (where Key #9 sits)
	_build_bench(Vector3(35.2, 0.0, -5.8), 0.0)
	_build_bench(Vector3(37.1, 0.0, 2.5), -PI * 0.5)
	_build_bench(Vector3(37.1, 0.0, -2.5), -PI * 0.5)

	# Vaulting box / mats in side area (clear center lane)
	_add_box(room, "GymMat1", Vector3(30.0, 0.06, -4.5), Vector3(2.2, 0.12, 1.4), _mat_wall_lower_blue, true)
	_add_box(room, "VaultBox", Vector3(30.0, 0.45, 4.5), Vector3(1.5, 0.9, 0.65), _mat_wood_desk, true)


func _build_blackboard(parent: Node3D, pos: Vector3, face_plus_z: bool) -> void:
	var board := Node3D.new()
	board.name = "Blackboard"
	board.position = pos
	board.rotation.y = 0.0 if face_plus_z else PI
	parent.add_child(board)

	_add_box(board, "Frame", Vector3(0.0, 0.0, 0.0), Vector3(3.8, 1.45, 0.06), _mat_wood_dark, false)
	_add_box(board, "Surface", Vector3(0.0, 0.0, 0.02), Vector3(3.62, 1.28, 0.04), _mat_blackboard, false)
	_add_box(board, "ChalkLedge", Vector3(0.0, -0.70, 0.07), Vector3(3.7, 0.05, 0.12), _mat_wood_dark, false)


func _build_teacher_desk(parent: Node3D, pos: Vector3, facing_z: float) -> void:
	var desk := Node3D.new()
	desk.name = "TeacherDesk"
	desk.position = pos
	desk.rotation.y = 0.0 if facing_z > 0.0 else PI
	parent.add_child(desk)

	_add_box(desk, "Top", Vector3(0.0, 0.76, 0.0), Vector3(1.5, 0.06, 0.78), _mat_wood_dark, true)
	_add_box(desk, "FrontPanel", Vector3(0.0, 0.42, 0.30), Vector3(1.42, 0.64, 0.05), _mat_wood_dark, true)
	_add_box(desk, "Drawers", Vector3(0.46, 0.38, 0.0), Vector3(0.48, 0.70, 0.70), _mat_wood_desk, true)
	_add_box(desk, "LegL", Vector3(-0.68, 0.37, 0.0), Vector3(0.06, 0.74, 0.70), _mat_metal_dark, true)
	_build_chair(desk, Vector3(0.0, 0.0, -0.60), true)


func _build_student_desk(parent: Node3D, pos: Vector3, facing_z: float) -> void:
	var desk := Node3D.new()
	desk.name = "StudentDesk"
	desk.position = pos
	desk.rotation.y = 0.0 if facing_z > 0.0 else PI
	parent.add_child(desk)

	_add_box(desk, "Top", Vector3(0.0, 0.73, 0.0), Vector3(1.12, 0.05, 0.56), _mat_wood_desk, true)
	_add_box(desk, "LegFL", Vector3(-0.48, 0.36, -0.22), Vector3(0.05, 0.72, 0.05), _mat_metal_dark, true)
	_add_box(desk, "LegFR", Vector3(0.48, 0.36, -0.22), Vector3(0.05, 0.72, 0.05), _mat_metal_dark, true)
	_add_box(desk, "LegBL", Vector3(-0.48, 0.36, 0.22), Vector3(0.05, 0.72, 0.05), _mat_metal_dark, true)
	_add_box(desk, "LegBR", Vector3(0.48, 0.36, 0.22), Vector3(0.05, 0.72, 0.05), _mat_metal_dark, true)
	_build_chair(desk, Vector3(0.0, 0.0, 0.52), false)


func _build_chair(parent: Node3D, pos: Vector3, face_plus_z: bool) -> void:
	var chair := Node3D.new()
	chair.name = "Chair"
	chair.position = pos
	chair.rotation.y = 0.0 if face_plus_z else PI
	parent.add_child(chair)

	_add_box(chair, "Seat", Vector3(0.0, 0.44, 0.0), Vector3(0.42, 0.04, 0.42), _mat_wood_desk, true)
	_add_box(chair, "Back", Vector3(0.0, 0.72, -0.18), Vector3(0.42, 0.32, 0.04), _mat_wood_desk, true)
	_add_box(chair, "LegFL", Vector3(-0.17, 0.22, 0.17), Vector3(0.04, 0.44, 0.04), _mat_metal_dark, false)
	_add_box(chair, "LegFR", Vector3(0.17, 0.22, 0.17), Vector3(0.04, 0.44, 0.04), _mat_metal_dark, false)
	_add_box(chair, "LegBL", Vector3(-0.17, 0.42, -0.17), Vector3(0.04, 0.84, 0.04), _mat_metal_dark, false)
	_add_box(chair, "LegBR", Vector3(0.17, 0.42, -0.17), Vector3(0.04, 0.84, 0.04), _mat_metal_dark, false)


func _build_bookcase(parent: Node3D, pos: Vector3, facing_z: float) -> void:
	var shelf := Node3D.new()
	shelf.name = "Bookcase"
	shelf.position = pos
	shelf.rotation.y = 0.0 if facing_z > 0.0 else PI
	parent.add_child(shelf)

	_add_box(shelf, "Back", Vector3(0.0, 1.05, -0.18), Vector3(1.6, 2.1, 0.04), _mat_wood_dark, true)
	_add_box(shelf, "SideL", Vector3(-0.77, 1.05, 0.0), Vector3(0.06, 2.1, 0.40), _mat_wood_dark, true)
	_add_box(shelf, "SideR", Vector3(0.77, 1.05, 0.0), Vector3(0.06, 2.1, 0.40), _mat_wood_dark, true)

	for i: int in range(5):
		var sy: float = 0.08 + float(i) * 0.48
		_add_box(shelf, "Shelf_%d" % i, Vector3(0.0, sy, 0.0), Vector3(1.5, 0.04, 0.38), _mat_wood_dark, true)
		if i < 4:
			for b: int in range(4):
				var bx: float = -0.52 + float(b) * 0.34
				var bh: float = _rng.randf_range(0.24, 0.33)
				var bw: float = _rng.randf_range(0.16, 0.28)
				var mat: StandardMaterial3D = _book_materials[(i + b) % _book_materials.size()]
				_add_box(shelf, "Books_%d_%d" % [i, b], Vector3(bx, sy + 0.02 + bh * 0.5, 0.02), Vector3(bw, bh, 0.24), mat, false)


func _build_corridor_and_lobby_props() -> void:
	# Main Lobby reception desk & benches
	_add_box(_nav_geometry_root, "LobbyReception", Vector3(-6.2, 0.55, 16.5), Vector3(2.8, 1.1, 0.9), _mat_wood_dark, true)
	_build_bench(Vector3(7.0, 0.0, 13.7), 0.0)
	_build_bench(Vector3(-12.0, 0.0, 13.7), 0.0)
	_build_bench(Vector3(14.0, 0.0, 13.7), 0.0)

	# Lobby columns framing wing openings
	for cx: float in [-21.0, -12.0, -2.6, 2.6, 12.0, 21.0]:
		_add_box(_nav_geometry_root, "LobbyColumn", Vector3(cx, WALL_HEIGHT * 0.5, 13.3), Vector3(0.36, WALL_HEIGHT, 0.36), _mat_wall_upper, true)

	# Lockers along Left, Center, and Right Wings
	_build_locker_row(Vector3(-25.64, 0.0, -7.0), 10, 1.0)
	_build_locker_row(Vector3(-21.56, 0.0, -9.0), 14, -1.0)
	_build_locker_row(Vector3(-2.04, 0.0, -8.0), 14, 1.0)
	_build_locker_row(Vector3(2.04, 0.0, -8.0), 14, -1.0)
	_build_locker_row(Vector3(21.56, 0.0, -10.0), 14, 1.0)
	_build_locker_row(Vector3(25.64, 0.0, -12.0), 10, -1.0)

	# Corridor benches
	_build_bench(Vector3(-23.6, 0.0, -34.2), 0.0)
	_build_bench(Vector3(23.6, 0.0, -34.2), 0.0)
	_build_bench(Vector3(2.75, 0.0, -37.2), -PI * 0.5)
	_build_bench(Vector3(-11.8, 0.0, -34.4), 0.0)
	_build_bench(Vector3(11.8, 0.0, -34.4), 0.0)


func _build_locker_row(center_pos: Vector3, count: int, facing_x: float) -> void:
	var locker_w: float = 0.48
	var total_len: float = float(count) * locker_w
	var row := Node3D.new()
	row.name = "LockerRow"
	row.position = center_pos
	row.rotation.y = PI * 0.5 if facing_x > 0.0 else -PI * 0.5
	_nav_geometry_root.add_child(row)

	_add_box(row, "LockerBody", Vector3(0.0, 0.98, 0.0), Vector3(total_len, 1.96, 0.48), _mat_metal_locker, true)

	for i: int in range(count):
		var lx: float = -total_len * 0.5 + (float(i) + 0.5) * locker_w
		_add_box(row, "DoorPanel_%d" % i, Vector3(lx, 0.98, 0.25), Vector3(locker_w - 0.05, 1.84, 0.02), _mat_metal_locker, false)
		_add_box(row, "Handle_%d" % i, Vector3(lx + 0.14, 1.05, 0.27), Vector3(0.03, 0.14, 0.03), _mat_metal_dark, false)
		_add_box(row, "Vent_%d" % i, Vector3(lx, 1.68, 0.27), Vector3(0.22, 0.10, 0.02), _mat_metal_dark, false)


func _build_bench(pos: Vector3, rot_y: float) -> void:
	var bench := Node3D.new()
	bench.name = "Bench"
	bench.position = pos
	bench.rotation.y = rot_y
	_nav_geometry_root.add_child(bench)

	_add_box(bench, "Seat", Vector3(0.0, 0.44, 0.0), Vector3(1.8, 0.06, 0.46), _mat_wood_desk, true)
	_add_box(bench, "LegL", Vector3(-0.72, 0.21, 0.0), Vector3(0.08, 0.42, 0.40), _mat_metal_dark, true)
	_add_box(bench, "LegR", Vector3(0.72, 0.21, 0.0), Vector3(0.08, 0.42, 0.40), _mat_metal_dark, true)


func _build_exterior_courtyard() -> void:
	# Asphalt yard in front of the school entrance (Z: +20 to +34, top at Y = -0.48)
	_add_box(_exterior_root, "CourtyardGround", Vector3(0.0, -0.68, 27.0), Vector3(24.0, 0.4, 14.0), _mat_asphalt, true)

	# Concrete porch landing flush with interior lobby floor (Y = 0.0)
	_add_box(_exterior_root, "EntrancePorch", Vector3(0.0, -0.24, 21.15), Vector3(5.6, 0.48, 2.3), _mat_concrete, true)

	# Wide steps from yard (-0.48) up to porch (0.0)
	_add_box(_exterior_root, "Step1", Vector3(0.0, -0.42, 23.8), Vector3(5.0, 0.12, 0.6), _mat_concrete, true)
	_add_box(_exterior_root, "Step2", Vector3(0.0, -0.36, 23.3), Vector3(5.0, 0.24, 0.6), _mat_concrete, true)
	_add_box(_exterior_root, "Step3", Vector3(0.0, -0.30, 22.8), Vector3(5.0, 0.36, 0.6), _mat_concrete, true)

	# Entrance portico awning & pillars
	_add_box(_exterior_root, "PorticoRoof", Vector3(0.0, 3.45, 21.25), Vector3(5.4, 0.24, 2.5), _mat_concrete, true)
	_add_box(_exterior_root, "PorticoPillarL", Vector3(-2.3, 1.72, 22.2), Vector3(0.32, 3.45, 0.32), _mat_wall_upper, true)
	_add_box(_exterior_root, "PorticoPillarR", Vector3(2.3, 1.72, 22.2), Vector3(0.32, 3.45, 0.32), _mat_wall_upper, true)

	_add_box(_exterior_root, "EntranceFrameL", Vector3(-1.64, 1.6, 20.0), Vector3(0.14, 3.2, 0.32), _mat_wood_dark, true)
	_add_box(_exterior_root, "EntranceFrameR", Vector3(1.64, 1.6, 20.0), Vector3(0.14, 3.2, 0.32), _mat_wood_dark, true)
	_add_box(_exterior_root, "EntranceFrameTop", Vector3(0.0, 3.22, 20.0), Vector3(3.42, 0.14, 0.32), _mat_wood_dark, true)

	# Warm porch lantern
	_add_box(_exterior_root, "PorchLampBox", Vector3(0.0, 3.28, 21.85), Vector3(0.36, 0.08, 0.36), _mat_fixture_glow, false, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var porch_light := OmniLight3D.new()
	porch_light.name = "PorchLight"
	porch_light.position = Vector3(0.0, 3.0, 21.85)
	porch_light.light_color = Color(1.0, 0.86, 0.62)
	porch_light.light_energy = 1.6
	porch_light.omni_range = 12.0
	porch_light.omni_attenuation = 1.2
	_exterior_root.add_child(porch_light)

	# Courtyard perimeter fence
	_build_courtyard_fence_segment(Vector3(-11.85, -0.48, 20.0), Vector3(-11.85, -0.48, 33.85), 5)
	_build_courtyard_fence_segment(Vector3(11.85, -0.48, 20.0), Vector3(11.85, -0.48, 33.85), 5)
	_build_courtyard_fence_segment(Vector3(-11.85, -0.48, 33.85), Vector3(11.85, -0.48, 33.85), 8)


func _build_courtyard_fence_segment(start_pos: Vector3, end_pos: Vector3, post_spans: int) -> void:
	var diff: Vector3 = end_pos - start_pos
	var length: float = Vector2(diff.x, diff.z).length()
	var center: Vector3 = (start_pos + end_pos) * 0.5
	var angle: float = atan2(diff.x, diff.z)

	var fence := Node3D.new()
	fence.name = "CourtyardFence"
	fence.position = center
	fence.rotation.y = angle
	_exterior_root.add_child(fence)

	_add_box(fence, "Curb", Vector3(0.0, 0.15, 0.0), Vector3(0.24, 0.30, length), _mat_concrete, true)
	_add_box(fence, "TopRail", Vector3(0.0, 1.32, 0.0), Vector3(0.10, 0.08, length), _mat_metal_dark, true)
	_add_box(fence, "MidRail", Vector3(0.0, 0.78, 0.0), Vector3(0.08, 0.06, length), _mat_metal_dark, true)

	for i: int in range(post_spans + 1):
		var pz: float = -length * 0.5 + (float(i) / float(post_spans)) * length
		_add_box(fence, "Post_%d" % i, Vector3(0.0, 0.72, pz), Vector3(0.16, 1.44, 0.16), _mat_metal_dark, true)


func _build_ceilings_and_lights() -> void:
	# Ceilings covering Lobby, 3 Wings, Cross-Passage, Exit Hall, and all 13 rooms
	_add_box(_decor_root, "Ceiling_Lobby", Vector3(0.0, WALL_HEIGHT + 0.15, 16.5), Vector3(52.4, 0.3, 7.4), _mat_ceiling, false)
	_add_box(_decor_root, "Ceiling_LW", Vector3(-23.6, WALL_HEIGHT + 0.15, -11.0), Vector3(5.2, 0.3, 48.4), _mat_ceiling, false)
	_add_box(_decor_root, "Ceiling_CW", Vector3(0.0, WALL_HEIGHT + 0.15, -11.0), Vector3(5.2, 0.3, 48.4), _mat_ceiling, false)
	_add_box(_decor_root, "Ceiling_RW", Vector3(23.6, WALL_HEIGHT + 0.15, -11.0), Vector3(5.2, 0.3, 48.4), _mat_ceiling, false)
	_add_box(_decor_root, "Ceiling_NCross", Vector3(0.0, WALL_HEIGHT + 0.15, -32.75), Vector3(44.0, 0.3, 4.9), _mat_ceiling, false)
	_add_box(_decor_root, "Ceiling_ExitHall", Vector3(0.0, WALL_HEIGHT + 0.15, -37.5), Vector3(6.8, 0.3, 5.4), _mat_ceiling, false)

	var room_ceilings: Array[Array] = [
		[Vector2(-31.0, 3.0), 10.4, 14.4],   # Cafeteria
		[Vector2(-30.5, -16.0), 9.4, 12.4],  # Library
		[Vector2(-29.0, -29.0), 6.4, 8.4],   # Storage 1
		[Vector2(-16.7, 3.0), 9.4, 10.4],    # L1
		[Vector2(-16.7, -21.0), 9.4, 10.4],  # L2
		[Vector2(-6.9, 3.0), 9.4, 10.4],     # Physics
		[Vector2(-6.9, -19.0), 9.4, 10.4],   # C1
		[Vector2(6.9, 3.0), 9.4, 10.4],      # Chemistry
		[Vector2(6.9, -19.0), 9.4, 10.4],    # C2
		[Vector2(16.7, 3.0), 9.4, 10.4],     # R1
		[Vector2(17.7, -22.0), 7.4, 8.4],    # Archive 2
		[Vector2(32.0, 0.0), 12.4, 16.4],    # Gym
		[Vector2(30.5, -22.0), 9.4, 12.4],   # R2
	]
	for rc: Array in room_ceilings:
		var cpos: Vector2 = rc[0] as Vector2
		_add_box(_decor_root, "RoomCeiling", Vector3(cpos.x, WALL_HEIGHT + 0.15, cpos.y), Vector3(rc[1] as float, 0.3, rc[2] as float), _mat_ceiling, false)

	# Lobby lights
	for lx: float in [-18.0, -6.0, 6.0, 18.0]:
		_add_ceiling_light(Vector3(lx, WALL_HEIGHT - 0.04, 16.5), 0.42, lx == -6.0)

	# Lights along the 3 wings
	for wx: float in [-23.6, 0.0, 23.6]:
		var wing_zs: Array[float] = [8.0, -4.0, -16.0, -28.0]
		for idx: int in range(wing_zs.size()):
			_add_ceiling_light(Vector3(wx, WALL_HEIGHT - 0.04, wing_zs[idx]), 0.38, idx % 2 == 1)

	# Cross-passage & Exit Hall lights
	_add_ceiling_light(Vector3(-12.0, WALL_HEIGHT - 0.04, -32.75), 0.35, true)
	_add_ceiling_light(Vector3(12.0, WALL_HEIGHT - 0.04, -32.75), 0.35, false)
	_add_ceiling_light(Vector3(0.0, WALL_HEIGHT - 0.04, -37.2), 0.42, false)

	# Room lights (dim, atmospheric)
	var room_lights: Array[Vector3] = [
		Vector3(-31.0, WALL_HEIGHT - 0.04, 3.0),
		Vector3(-30.5, WALL_HEIGHT - 0.04, -16.0),
		Vector3(-29.0, WALL_HEIGHT - 0.04, -29.0),
		Vector3(-16.7, WALL_HEIGHT - 0.04, 3.0),
		Vector3(-16.7, WALL_HEIGHT - 0.04, -21.0),
		Vector3(-6.9, WALL_HEIGHT - 0.04, 3.0),
		Vector3(-6.9, WALL_HEIGHT - 0.04, -19.0),
		Vector3(6.9, WALL_HEIGHT - 0.04, 3.0),
		Vector3(6.9, WALL_HEIGHT - 0.04, -19.0),
		Vector3(16.7, WALL_HEIGHT - 0.04, 3.0),
		Vector3(17.7, WALL_HEIGHT - 0.04, -22.0),
		Vector3(32.0, WALL_HEIGHT - 0.04, -3.0),
		Vector3(32.0, WALL_HEIGHT - 0.04, 3.0),
		Vector3(30.5, WALL_HEIGHT - 0.04, -22.0),
	]
	for i: int in range(room_lights.size()):
		_add_ceiling_light(room_lights[i], 0.32, i % 3 == 0)


func _add_ceiling_light(pos: Vector3, energy: float, flicker: bool) -> void:
	var fixture := Node3D.new()
	fixture.name = "CeilingLight"
	fixture.position = pos
	_decor_root.add_child(fixture)

	var glow_mat: StandardMaterial3D = _mat_fixture_glow
	if flicker:
		glow_mat = _mat_fixture_glow.duplicate() as StandardMaterial3D

	_add_box(fixture, "Housing", Vector3(0.0, 0.0, 0.0), Vector3(0.42, 0.08, 1.35), _mat_fixture_housing, false, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_add_box(fixture, "Tube", Vector3(0.0, -0.04, 0.0), Vector3(0.24, 0.04, 1.24), glow_mat, false, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, -0.35, 0.0)
	light.light_color = Color(0.78, 0.90, 1.0)
	light.light_energy = energy
	light.omni_range = 9.5
	light.omni_attenuation = 1.4
	fixture.add_child(light)

	if flicker:
		_flickering_lights.append({
			"light": light,
			"material": glow_mat,
			"base_energy": energy,
			"timer": _rng.randf_range(0.2, 1.5),
		})
