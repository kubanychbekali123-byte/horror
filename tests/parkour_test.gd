extends SceneTree

## Headless physics test for the parkour course.
## Teleports the player along the course waypoints, applies jump impulses
## and verifies that the player lands and stays on course, respawns after
## a fall, and can trigger the finish.

const WAYPOINTS: Array = [
	[Vector3(0.0, 0.4, -42.5), true, 0.6],
	[Vector3(0.0, 0.7, -47.8), true, 0.7],
	[Vector3(0.0, 0.9, -52.7), true, 0.8],
	[Vector3(0.0, 1.2, -56.5), true, 1.0],
	[Vector3(0.0, 1.3, -59.5), true, 1.0],
	[Vector3(0.0, 1.6, -65.0), true, 0.9],
	[Vector3(0.0, 1.8, -74.8), true, 1.1],
	[Vector3(0.0, 1.8, -77.0), true, 1.1],
	[Vector3(0.0, 1.2, -82.5), true, 1.0],
	[Vector3(0.0, 0.9, -85.8), true, 0.9],
	[Vector3(0.0, 1.2, -90.3), true, 1.0],
	[Vector3(0.0, 1.2, -94.8), true, 1.0],
	[Vector3(0.0, 1.2, -103.0), true, 1.1],
	[Vector3(0.0, 1.2, -106.2), true, 1.0],
	[Vector3(0.0, 1.5, -110.2), true, 0.9],
	[Vector3(0.0, 1.6, -114.4), true, 0.9],
	[Vector3(0.0, 1.5, -120.3), true, 1.1],
	[Vector3(0.0, 1.5, -124.0), true, 1.1],
	[Vector3(0.0, 1.5, -128.4), true, 1.2],
	[Vector3(0.0, 1.5, -132.4), true, 1.2],
	[Vector3(0.0, 1.5, -136.4), true, 1.2],
	[Vector3(0.0, 1.5, -139.4), true, 1.2],
	[Vector3(0.0, 1.5, -142.4), true, 1.2],
	[Vector3(0.0, 1.7, -146.4), true, 1.2],
	[Vector3(0.0, 1.7, -149.8), true, 1.3],
	[Vector3(0.0, 4.3, -155.1), true, 1.2],
	[Vector3(0.0, 2.0, -159.8), true, 1.1],
	[Vector3(0.0, 2.0, -169.0), true, 1.2],
	[Vector3(0.0, 2.0, -173.2), true, 1.0],
	[Vector3(0.0, 2.3, -177.4), true, 1.0],
	[Vector3(0.0, 2.3, -181.4), true, 1.0],
	[Vector3(0.0, 2.0, -187.3), true, 1.0],
	[Vector3(0.0, 2.2, -191.6), true, 1.0],
	[Vector3(0.0, 2.2, -195.6), true, 1.0],
	[Vector3(0.0, 2.2, -199.8), true, 1.0],
	[Vector3(0.0, 1.5, -204.8), true, 1.0],
	[Vector3(0.0, 1.5, -210.2), true, 1.0],
	[Vector3(0.0, 1.8, -214.2), true, 1.0],
	[Vector3(0.0, 2.3, -218.4), true, 1.0],
	[Vector3(0.0, 2.3, -222.4), true, 1.0],
	[Vector3(0.0, 2.3, -226.8), true, 1.0],
	[Vector3(0.0, 1.6, -233.0), true, 1.2],
	[Vector3(0.0, 1.6, -238.3), true, 1.5],
]

var _failures: int = 0
var _saw_checkpoint: bool = false
var _saw_finish: bool = false


func _init() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node3D = packed.instantiate() as Node3D
	root.add_child(main)
	await process_frame
	await physics_frame
	await process_frame

	var parkour: Node = main.get_node("Parkour")
	var player: CharacterBody3D = main.get_node("Player") as CharacterBody3D
	parkour.checkpoint_reached.connect(func() -> void: _saw_checkpoint = true)
	parkour.finished.connect(func() -> void: _saw_finish = true)
	parkour.set_active(true)

	_run_waypoints(player)
	await _test_fall_respawn(player)
	await _test_moving_platform_carry(player, parkour)

	print("CHECKPOINT signal seen: ", _saw_checkpoint)
	print("FINISH signal seen: ", _saw_finish)
	print("TEST RESULT: ", "PASS" if _failures == 0 and _saw_finish else "FAIL", " (failures: ", _failures, ")")
	quit(0 if _failures == 0 and _saw_finish else 1)


func _run_waypoints(player: CharacterBody3D) -> void:
	for entry in WAYPOINTS:
		var pos: Vector3 = entry[0] as Vector3
		var do_jump: bool = entry[1] as bool
		var settle_time: float = entry[2] as float
		player.global_position = pos
		player.velocity = Vector3.ZERO
		if player.has_method("reset_physics_interpolation"):
			player.reset_physics_interpolation()
		await physics_frame
		await physics_frame
		if do_jump:
			player.velocity.y = 4.5
		await _wait(settle_time)
		if player.global_position.y < -4.0:
			_failures += 1
			print("FAIL fell below course at waypoint ", pos, " -> ", player.global_position)
			await _wait(0.6)
		else:
			print("OK lands at ", pos, " -> now at ", player.global_position)


func _test_fall_respawn(player: CharacterBody3D) -> void:
	print("--- fall/respawn test ---")
	player.global_position = Vector3(0.0, 3.0, -90.0)
	player.velocity = Vector3.ZERO
	await _wait(3.5)
	var z: float = player.global_position.z
	if z < -100.0:
		print("OK respawned at checkpoint (z=", z, ")")
	else:
		_failures += 1
		print("FAIL expected respawn at checkpoint, player at ", player.global_position)


func _test_moving_platform_carry(player: CharacterBody3D, parkour: Node) -> void:
	print("--- moving platform carry test ---")
	var platform: AnimatableBody3D = parkour.get_node("MovingPlatform1") as AnimatableBody3D
	var before: Vector3 = platform.global_position
	var start_pos: Vector3 = Vector3(0.0, 2.2, -94.8)
	player.global_position = start_pos
	player.velocity = Vector3.ZERO
	if player.has_method("reset_physics_interpolation"):
		player.reset_physics_interpolation()
	await physics_frame
	await physics_frame
	await _wait(6.0)
	var carried_z: float = player.global_position.z
	var platform_z: float = platform.global_position.z
	if carried_z < before.z - 1.0 and player.global_position.y > -4.0:
		print("OK player carried by moving platform: platform z ", before.z, " -> ", platform_z,
			", player z=", carried_z)
	else:
		_failures += 1
		print("FAIL player not carried: platform z=", platform_z, ", player=", player.global_position)


func _wait(seconds: float) -> void:
	var remaining: float = seconds
	while remaining > 0.0:
		await physics_frame
		remaining -= 1.0 / 60.0
