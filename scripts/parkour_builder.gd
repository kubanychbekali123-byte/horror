extends RefCounted
## One-time builder that generates res://scenes/parkour.tscn (the 3D parkour
## course from the school exit at Z=-40 to the finish at Z=-240).
## The generated scene is fully editable in the Godot editor afterwards.
## Re-run build() from execute_script to regenerate the course from scratch:
##   load("res://scripts/parkour_builder.gd").new().build()

const PARKOUR_SCENE_PATH: String = "res://scenes/parkour.tscn"
const PARKOUR_SCRIPT_PATH: String = "res://scripts/parkour.gd"
const MOVING_PLATFORM_SCRIPT_PATH: String = "res://scripts/moving_platform.gd"
const SLAB_THICKNESS: float = 0.35


func build() -> void:
	var mats: Dictionary = _make_materials()
	var root: Node3D = Node3D.new()
	root.name = "Parkour"
	root.set_script(load(PARKOUR_SCRIPT_PATH) as GDScript)

	_build_start_and_early(root, mats)
	_build_mid(root, mats)
	_build_checkpoint_section(root, mats)
	_build_late(root, mats)
	_build_finish(root, mats)
	_build_triggers(root, mats)

	_set_owners(root, root)
	var packed: PackedScene = PackedScene.new()
	var pack_err: int = packed.pack(root)
	if pack_err != OK:
		push_error("ParkourBuilder: pack failed with error %d" % pack_err)
		return
	var save_err: int = ResourceSaver.save(packed, PARKOUR_SCENE_PATH)
	if save_err != OK:
		push_error("ParkourBuilder: save failed with error %d" % save_err)
		return
	print("ParkourBuilder: saved %s (root children: %d)" % [PARKOUR_SCENE_PATH, root.get_child_count()])


# ---------------------------------------------------------------- materials

func _make_materials() -> Dictionary:
	var concrete: StandardMaterial3D = _make_mat(Color(0.34, 0.34, 0.35), 0.9, 0.0)
	var concrete_dark: StandardMaterial3D = _make_mat(Color(0.2, 0.2, 0.22), 0.95, 0.0)
	var metal: StandardMaterial3D = _make_mat(Color(0.45, 0.47, 0.5), 0.35, 0.85)
	var metal_dark: StandardMaterial3D = _make_mat(Color(0.16, 0.17, 0.19), 0.5, 0.7)
	var orange: StandardMaterial3D = _make_mat(Color(0.85, 0.4, 0.1), 0.6, 0.1)
	var yellow: StandardMaterial3D = _make_mat(Color(0.9, 0.7, 0.1), 0.6, 0.1)
	var cyan: StandardMaterial3D = _make_mat(Color(0.1, 0.65, 0.75), 0.5, 0.2)
	var lamp_glow: StandardMaterial3D = _make_mat(Color(1.0, 0.85, 0.6), 0.4, 0.0)
	lamp_glow.emission_enabled = true
	lamp_glow.emission = Color(1.0, 0.8, 0.5)
	lamp_glow.emission_energy_multiplier = 2.0
	var green_glow: StandardMaterial3D = _make_mat(Color(0.2, 1.0, 0.4), 0.4, 0.0)
	green_glow.emission_enabled = true
	green_glow.emission = Color(0.2, 1.0, 0.4)
	green_glow.emission_energy_multiplier = 2.0
	return {
		"concrete": concrete,
		"concrete_dark": concrete_dark,
		"metal": metal,
		"metal_dark": metal_dark,
		"orange": orange,
		"yellow": yellow,
		"cyan": cyan,
		"lamp_glow": lamp_glow,
		"green_glow": green_glow,
	}


func _make_mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


# ---------------------------------------------------------------- primitives

## Adds a colliding, visible box (CollisionShape3D + MeshInstance3D) to a body.
func _add_box(body: StaticBody3D, size: Vector3, local_pos: Vector3, mat: Material) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box_shape: BoxShape3D = BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	shape.position = local_pos
	body.add_child(shape)
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = size
	mesh_inst.mesh = box_mesh
	mesh_inst.material_override = mat
	mesh_inst.position = local_pos
	body.add_child(mesh_inst)


## A flat platform slab (top at top_y) with two support pillars reaching down.
func _platform(parent: Node3D, node_name: String, cx: float, cz: float, top_y: float, sx: float, sz: float, mat: Material, mats: Dictionary, with_supports: bool = true) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = Vector3(cx, top_y - SLAB_THICKNESS * 0.5, cz)
	parent.add_child(body)
	_add_box(body, Vector3(sx, SLAB_THICKNESS, sz), Vector3.ZERO, mat)
	if with_supports:
		var bottom_world_y: float = top_y - SLAB_THICKNESS
		var ground_world_y: float = -4.5
		var pillar_height: float = bottom_world_y - ground_world_y
		var pillar_center_y: float = (bottom_world_y + ground_world_y) * 0.5 - body.position.y
		var offset_x: float = sx * 0.32
		_add_box(body, Vector3(0.45, pillar_height, 0.45), Vector3(-offset_x, pillar_center_y, 0.0), mats["metal_dark"] as Material)
		_add_box(body, Vector3(0.45, pillar_height, 0.45), Vector3(offset_x, pillar_center_y, 0.0), mats["metal_dark"] as Material)
	return body


## A jump-over hurdle: two posts and a top bar, standing on base_top.
func _hurdle(parent: Node3D, node_name: String, cz: float, base_top: float, width: float, mat: Material) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = Vector3(0.0, base_top, cz)
	parent.add_child(body)
	var post_x: float = width * 0.5 - 0.09
	_add_box(body, Vector3(0.18, 0.5, 0.18), Vector3(-post_x, 0.25, 0.0), mat)
	_add_box(body, Vector3(0.18, 0.5, 0.18), Vector3(post_x, 0.25, 0.0), mat)
	_add_box(body, Vector3(width + 0.18, 0.18, 0.26), Vector3(0.0, 0.41, 0.0), mat)


## A lamp post with a real light, collision included. Origin = standing surface.
func _lamp_post(parent: Node3D, node_name: String, surface_pos: Vector3, light_color: Color, mats: Dictionary) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = surface_pos
	parent.add_child(body)
	_add_box(body, Vector3(0.16, 2.2, 0.16), Vector3(0.0, 1.1, 0.0), mats["metal_dark"] as Material)
	_add_box(body, Vector3(0.34, 0.16, 0.34), Vector3(0.0, 2.28, 0.0), mats["lamp_glow"] as Material)
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "LampLight"
	light.position = Vector3(0.0, 2.45, 0.0)
	light.light_color = light_color
	light.light_energy = 1.4
	light.omni_range = 11.0
	light.omni_attenuation = 1.2
	body.add_child(light)


## Moving platform (AnimatableBody3D) driven by moving_platform.gd.
func _moving_platform(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, axis: int, distance: float, speed: float, pause: float, mat: Material) -> AnimatableBody3D:
	var body: AnimatableBody3D = AnimatableBody3D.new()
	body.name = node_name
	body.position = pos
	body.set_script(load(MOVING_PLATFORM_SCRIPT_PATH) as GDScript)
	body.collision_layer = 1
	body.collision_mask = 1
	parent.add_child(body)
	_add_box(body, size, Vector3.ZERO, mat)
	body.set("move_axis", axis)
	body.set("move_distance", distance)
	body.set("move_speed", speed)
	body.set("pause_time", pause)
	return body


func _area(parent: Node3D, node_name: String, center: Vector3, size: Vector3) -> void:
	var area: Area3D = Area3D.new()
	area.name = node_name
	area.position = center
	parent.add_child(area)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box_shape: BoxShape3D = BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	area.add_child(shape)


func _label(parent: Node3D, node_name: String, text: String, pos: Vector3, color: Color, font_size: int) -> void:
	var label: Label3D = Label3D.new()
	label.name = node_name
	label.text = text
	label.position = pos
	label.font_size = font_size
	label.pixel_size = 0.01
	label.modulate = color
	label.outline_size = 10
	label.outline_modulate = Color(0.0, 0.0, 0.0, 1.0)
	parent.add_child(label)


func _marker(parent: Node3D, node_name: String, pos: Vector3) -> void:
	var marker: Marker3D = Marker3D.new()
	marker.name = node_name
	marker.position = pos
	parent.add_child(marker)


func _set_owners(node: Node, owner: Node) -> void:
	for child: Node in node.get_children():
		child.owner = owner
		_set_owners(child, owner)


# ---------------------------------------------------------------- course parts

func _build_start_and_early(root: Node3D, mats: Dictionary) -> void:
	# Start pad flush with the school exit hall floor (top Y=0, Z=-40).
	_platform(root, "StartPad", 0.0, -42.0, 0.0, 4.0, 4.0, mats["concrete"] as Material, mats)
	_label(root, "StartLabel", "СТАРТ", Vector3(0.0, 2.2, -40.6), Color(1.0, 0.85, 0.3), 72)
	_lamp_post(root, "StartLamp", Vector3(-1.7, 0.0, -40.7), Color(1.0, 0.85, 0.6), mats)
	# First jump platforms (1.8 m gaps, gentle rises).
	_platform(root, "Plat01", 0.0, -47.8, 0.25, 2.6, 4.0, mats["concrete"] as Material, mats)
	_platform(root, "Plat02", 0.0, -52.7, 0.4, 2.6, 2.2, mats["concrete"] as Material, mats)
	# Stairs up to the elevated walkway (3 steps of 0.15 m).
	var step_tops: Array[float] = [0.55, 0.7, 0.85]
	for i: int in range(step_tops.size()):
		var top_y: float = step_tops[i]
		var cz: float = -53.8 - 0.45 - float(i) * 0.9
		_platform(root, "StairStep%d" % (i + 1), 0.0, cz, top_y, 2.4, 0.9, mats["concrete_dark"] as Material, mats, i == 1)
	# Elevated walkway with two hurdles.
	_platform(root, "WalkC", 0.0, -59.5, 0.85, 3.2, 6.0, mats["concrete"] as Material, mats)
	_hurdle(root, "HurdleC1", -58.6, 0.85, 2.6, mats["orange"] as Material)
	_hurdle(root, "HurdleC2", -61.9, 0.85, 2.6, mats["orange"] as Material)


func _build_mid(root: Node3D, mats: Dictionary) -> void:
	_platform(root, "Plat03", 0.0, -65.0, 1.1, 2.2, 2.0, mats["concrete"] as Material, mats)
	_platform(root, "Plat04", 0.0, -69.2, 1.35, 2.0, 2.0, mats["concrete"] as Material, mats)
	# Rest block, then a ramp descending to the lower section.
	_platform(root, "RestBlockE", 0.0, -74.8, 1.35, 3.4, 5.0, mats["concrete"] as Material, mats)
	_lamp_post(root, "RestLamp", Vector3(1.45, 1.35, -72.9), Color(1.0, 0.85, 0.6), mats)
	_ramp_down(root, mats)
	_platform(root, "LowPlatF", 0.0, -85.8, 0.5, 2.4, 2.0, mats["concrete"] as Material, mats)
	_platform(root, "Plat05", 0.0, -90.3, 0.7, 2.2, 3.0, mats["concrete"] as Material, mats)
	# Anchor platform, then moving platform #1 (travels along Z).
	_platform(root, "AnchorPlatG", 0.0, -94.8, 0.7, 2.4, 2.0, mats["concrete"] as Material, mats)
	_moving_platform(root, "MovingPlatform1", Vector3(0.0, 0.525, -103.0), Vector3(2.4, SLAB_THICKNESS, 2.4), 3, 5.0, 2.2, 0.8, mats["metal"] as Material)
	_platform(root, "Plat06", 0.0, -106.2, 0.7, 2.4, 2.0, mats["concrete"] as Material, mats)


func _ramp_down(root: Node3D, mats: Dictionary) -> void:
	# Slope from (Z=-77.3, top 1.35) down to (Z=-83.3, top 0.5).
	var run: float = 6.0
	var drop: float = 0.85
	var length: float = sqrt(run * run + drop * drop)
	var angle_deg: float = rad_to_deg(atan2(drop, run))
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "RampDown"
	body.position = Vector3(0.0, (1.35 + 0.5) * 0.5 - SLAB_THICKNESS * 0.5, -80.3)
	body.rotation_degrees = Vector3(-angle_deg, 0.0, 0.0)
	root.add_child(body)
	_add_box(body, Vector3(3.0, SLAB_THICKNESS, length), Vector3.ZERO, mats["metal"] as Material)
	# Side rails following the slope.
	for side: float in [-1.44, 1.44]:
		_add_box(body, Vector3(0.12, 0.35, length), Vector3(side, SLAB_THICKNESS * 0.5 + 0.175, 0.0), mats["metal_dark"] as Material)


func _build_checkpoint_section(root: Node3D, mats: Dictionary) -> void:
	_platform(root, "HighPlatH", 0.0, -110.2, 1.0, 2.2, 2.0, mats["concrete"] as Material, mats)
	_platform(root, "Plat07", 0.0, -114.4, 1.15, 2.0, 2.0, mats["concrete"] as Material, mats)
	# Lower walkway with a hurdle, then the narrow bridge.
	_platform(root, "LowerWalkI", 0.0, -120.3, 1.0, 3.0, 6.2, mats["concrete"] as Material, mats)
	_hurdle(root, "HurdleI", -119.5, 1.0, 2.4, mats["orange"] as Material)
	_platform(root, "BridgeJ", 0.0, -128.4, 1.0, 1.0, 10.0, mats["metal_dark"] as Material, mats)
	# Checkpoint pad (bright cyan) roughly in the middle of the course.
	_platform(root, "CheckpointPad", 0.0, -136.4, 1.0, 2.6, 2.0, mats["cyan"] as Material, mats)
	_label(root, "CheckpointLabel", "ЧЕКПОИНТ", Vector3(0.0, 2.6, -136.4), Color(0.3, 0.95, 1.0), 64)
	_lamp_post(root, "CheckpointLamp", Vector3(-1.05, 1.0, -135.7), Color(0.5, 0.9, 1.0), mats)
	# The 4 m sprint gap (unreachable at walking speed, easy at sprint).
	_platform(root, "SprintPlatL", 0.0, -142.4, 1.0, 2.4, 2.0, mats["yellow"] as Material, mats)
	_platform(root, "Plat08", 0.0, -146.4, 1.25, 2.0, 2.0, mats["concrete"] as Material, mats)
	# Moving platform #2: vertical lift up to the tower.
	_moving_platform(root, "MovingPlatform2", Vector3(0.0, 1.325, -150.0), Vector3(2.2, SLAB_THICKNESS, 2.2), 2, 2.4, 1.2, 1.0, mats["metal"] as Material)


func _build_late(root: Node3D, mats: Dictionary) -> void:
	# Tower reached by the lift, then a drop to the next platform.
	_platform(root, "TowerM", 0.0, -155.1, 3.9, 3.0, 3.0, mats["concrete_dark"] as Material, mats)
	_lamp_post(root, "TowerLamp", Vector3(1.25, 3.9, -154.0), Color(1.0, 0.85, 0.6), mats)
	_platform(root, "Plat09", 0.0, -159.8, 1.5, 2.2, 2.0, mats["concrete"] as Material, mats)
	# Moving platform #3 (travels along Z).
	_moving_platform(root, "MovingPlatform3", Vector3(0.0, 1.325, -169.0), Vector3(2.4, SLAB_THICKNESS, 2.4), 3, 5.0, 2.4, 0.8, mats["metal"] as Material)
	_platform(root, "Plat10", 0.0, -173.2, 1.5, 2.4, 2.0, mats["concrete"] as Material, mats)
	# Final stretch: narrower platforms and slightly bigger gaps.
	_platform(root, "Plat11", 0.0, -177.4, 1.8, 2.0, 2.0, mats["concrete"] as Material, mats)
	_platform(root, "Plat12", 0.0, -181.4, 1.8, 2.0, 2.0, mats["concrete"] as Material, mats)
	_platform(root, "EndWalkN", 0.0, -187.3, 1.5, 3.0, 6.2, mats["concrete"] as Material, mats)
	_hurdle(root, "HurdleN", -186.5, 1.5, 2.4, mats["orange"] as Material)
	_platform(root, "Plat13", 0.0, -191.6, 1.75, 1.8, 2.0, mats["concrete"] as Material, mats)
	_platform(root, "Plat14", 0.0, -195.6, 1.75, 1.8, 2.0, mats["concrete"] as Material, mats)
	_platform(root, "Plat15", 0.0, -199.8, 1.75, 1.6, 2.0, mats["concrete"] as Material, mats)
	_platform(root, "RestPlatO", 0.0, -204.8, 1.0, 2.8, 4.0, mats["concrete"] as Material, mats)
	_platform(root, "Plat16", 0.0, -210.2, 1.0, 2.2, 2.0, mats["concrete"] as Material, mats)
	_platform(root, "Plat17", 0.0, -214.2, 1.3, 2.0, 2.0, mats["concrete"] as Material, mats)
	_platform(root, "Plat18", 0.0, -218.4, 1.8, 1.8, 2.0, mats["concrete"] as Material, mats)
	_platform(root, "Plat19", 0.0, -222.4, 1.8, 1.8, 2.0, mats["concrete"] as Material, mats)
	_platform(root, "FinalPlat", 0.0, -226.8, 1.8, 2.4, 2.0, mats["concrete"] as Material, mats)


func _build_finish(root: Node3D, mats: Dictionary) -> void:
	# Finish pad: Z from -240 to -230.3, top at Y=1.1.
	_platform(root, "FinishPad", 0.0, -235.15, 1.1, 4.0, 9.7, mats["concrete"] as Material, mats)
	# Finish gate with lamps and a back wall so the player cannot overshoot.
	var gate: StaticBody3D = StaticBody3D.new()
	gate.name = "FinishGate"
	gate.position = Vector3(0.0, 1.1, -238.0)
	root.add_child(gate)
	_add_box(gate, Vector3(0.35, 3.4, 0.35), Vector3(-2.0, 1.7, 0.0), mats["metal_dark"] as Material)
	_add_box(gate, Vector3(0.35, 3.4, 0.35), Vector3(2.0, 1.7, 0.0), mats["metal_dark"] as Material)
	_add_box(gate, Vector3(4.7, 0.35, 0.4), Vector3(0.0, 3.55, 0.0), mats["metal_dark"] as Material)
	_add_box(gate, Vector3(0.4, 0.25, 0.45), Vector3(-2.0, 3.15, 0.1), mats["green_glow"] as Material)
	_add_box(gate, Vector3(0.4, 0.25, 0.45), Vector3(2.0, 3.15, 0.1), mats["green_glow"] as Material)
	_add_box(gate, Vector3(4.4, 3.4, 0.3), Vector3(0.0, 1.7, -2.3), mats["concrete_dark"] as Material)
	for side_x: float in [-2.0, 2.0]:
		var light: OmniLight3D = OmniLight3D.new()
		light.name = "FinishLight"
		light.position = Vector3(side_x, 3.15, 0.6)
		light.light_color = Color(0.35, 1.0, 0.45)
		light.light_energy = 1.6
		light.omni_range = 10.0
		light.omni_attenuation = 1.2
		gate.add_child(light)
	_label(gate, "FinishLabel", "ФИНИШ", Vector3(0.0, 2.9, 0.3), Color(0.35, 1.0, 0.45), 96)


func _build_triggers(root: Node3D, mats: Dictionary) -> void:
	_marker(root, "StartRespawn", Vector3(0.0, 0.45, -42.5))
	_marker(root, "CheckpointRespawn", Vector3(0.0, 1.45, -136.4))
	_area(root, "CheckpointArea", Vector3(0.0, 2.0, -136.4), Vector3(3.4, 2.0, 2.6))
	_area(root, "FinishArea", Vector3(0.0, 2.2, -238.6), Vector3(4.4, 2.2, 2.8))
