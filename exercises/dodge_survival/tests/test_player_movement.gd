extends SceneTree

const SPAWN: Vector2 = Vector2(320, 180)
const SPEED: float = 180.0

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(30.0).timeout.connect(_on_timeout)
	var main_scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
	if change_scene_to_file(main_scene_path) != OK:
		push_error("Could not load the configured dodge survival scene.")
		quit(1)
		return
	await scene_changed

	var player: Area2D = current_scene.get_node_or_null("Player") as Area2D
	if player == null:
		push_error("The dodge survival scene must contain the Player Area2D.")
		quit(1)
		return
	_expect_position(player, SPAWN, "Player starts at PlayerSpawn")

	# physics_frame 在节点回调之前发出。从这个时间点开始可精确计步。
	await physics_frame
	var travel: float = SPEED * 12.0 / float(Engine.physics_ticks_per_second)
	await _check_movement(player, [KEY_W], SPAWN + Vector2.UP * travel, 12, "W moves up")
	await _check_movement(player, [KEY_A], SPAWN + Vector2.LEFT * travel, 12, "A moves left")
	await _check_movement(player, [KEY_S], SPAWN + Vector2.DOWN * travel, 12, "S moves down")
	await _check_movement(player, [KEY_D], SPAWN + Vector2.RIGHT * travel, 12, "D moves right")

	var diagonal: Vector2 = SPAWN + Vector2(1, -1).normalized() * travel
	await _check_movement(player, [KEY_W, KEY_D], diagonal, 12, "Diagonal matches straight speed")
	await physics_frame
	_expect_position(player, diagonal, "Releasing the keys stops movement")
	await _check_movement(player, [KEY_A, KEY_D], SPAWN, 12, "Opposite keys cancel")

	await _check_movement(player, [KEY_A], Vector2(12, 180), 180, "Left edge")
	await _check_movement(player, [KEY_D], Vector2(628, 180), 180, "Right edge")
	await _check_movement(player, [KEY_W], Vector2(320, 12), 180, "Top edge")
	await _check_movement(player, [KEY_S], Vector2(320, 348), 180, "Bottom edge")
	await _check_movement(player, [KEY_W, KEY_D], Vector2(628, 12), 180, "Top-right corner")

	if failures == 0:
		print("PASS: %d player movement checks." % checks)
	quit(0 if failures == 0 else 1)


func _check_movement(
	player: Area2D, keys: Array[Key], expected: Vector2, ticks: int, description: String
) -> void:
	player.global_position = SPAWN
	_send_keys(keys, true)
	for _tick in range(ticks):
		await physics_frame
	_send_keys(keys, false)
	_expect_position(player, expected, description)


func _send_keys(keys: Array[Key], pressed: bool) -> void:
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()


func _expect_position(player: Area2D, expected: Vector2, description: String) -> void:
	checks += 1
	if player.global_position.distance_to(expected) > 0.01:
		failures += 1
		push_error("%s: expected %s, got %s." % [description, expected, player.global_position])


func _on_timeout() -> void:
	push_error("Player movement checks exceeded 30 seconds of engine time.")
	quit(1)
