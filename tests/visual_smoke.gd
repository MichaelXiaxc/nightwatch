extends SceneTree

const Scene = preload("res://nightwatch.tscn")
const Rules = preload("res://rules.gd")
var game
var failures := 0


func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)


func _initialize() -> void:
	call_deferred("capture")


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	expect(image != null, "Missing rendered frame " + name)
	if image != null:
		print(name, " ", image.get_size(), " save=", image.save_png("res://.godot/" + name + ".png"))


func click(point: Vector2) -> void:
	# Input.parse_input_event 使用窗口坐标，测试点位按 1280 × 720 逻辑画布给出。
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = root.get_final_transform() * point
		event.global_position = event.position
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame


func key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame


func capture() -> void:
	game = Scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await shot("dusk-title")
	await click(Vector2(1083,48))
	expect(game.ui.guide, "Guide opens with a click")
	await shot("dusk-help")
	await key(KEY_ESCAPE)
	await click(Vector2(432,535))
	await click(Vector2(1035,590))
	expect(game.hero == 2 and game.mode == "play", "Select archer and start hunt")
	expect(game.field_pixels.size == Vector2i(640,360), "Pixel art layer keeps its native resolution")
	expect(game.field_screen.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Upscaling preserves sharp pixels")
	await shot("dusk-start")
	await key(KEY_E)
	expect(game.mode == "shop", "Terminal opens with E")
	await shot("dusk-shop")
	await click(Vector2(401,332))
	await click(Vector2(412,212))
	await key(KEY_E)
	expect(game.loadout[0] == 3 and game.loadout[2] == 1 and game.coins == 1, "Two purchases debit coins exactly once")
	await key(KEY_3)
	var move := InputEventMouseMotion.new()
	move.position = root.get_final_transform() * Vector2(722, 477)
	move.global_position = move.position
	Input.parse_input_event(move)
	await shot("dusk-grid")
	var preview_cell := Rules.CAMP + Vector2i(2, 2)
	expect(game.pointer_cell() == preview_cell, "Grid preview uses logical viewport coordinates")
	await click(Vector2(722,477))
	expect(game.loadout[2] == 0 and game.deployed == 1 and game.devices.has(preview_cell), "A click builds a tower")
	await key(KEY_ESCAPE)
	expect(game.mode == "pause", "Esc pauses after placement")
	await shot("dusk-pause")
	if game.mode == "pause":
		await key(KEY_ESCAPE)
	game.upgrade_rolls.seed = 46
	game.level = 2
	game.xp = 100
	game.open_level()
	await shot("dusk-offer")
	await key(KEY_1)
	expect(game.branch == 0 and game.mode == "play", "First upgrade changes the weapon branch")
	# 下列场景是为查验重叠、夜色和冲撞预警固定布置的视觉测试。
	game.reset_run(2, 4812)
	game.mode = "play"
	game.ui.show_run()
	for i in 8:
		var d = game.add_device(i, Rules.CAMP + Vector2i(-3 + i%7, 2 + i/7))
		d.timer = 0.38
	game.player += Vector2(0, 178)
	game.time = 292.0
	game.deployed = 8
	game.invest = 32
	game.device_kills = 109
	game.hunt.next_wave = 300
	game.hunt.wave = 4
	game.hunt.alerted = true
	game.hunt.side = 5
	game.coins = 3
	game.level = 17
	game.stats = {"hp":36, "amp":0.4}
	game.kills = 314
	game.xp = 350
	for i in 29:
		var p = game.player + Vector2.from_angle((i + .5) * .75) * (220 + (i * 67) % 349)
		if not game.terrain.blocked(game.terrain.cell_at(p)):
			var b = game.spawn_beast(i%5,p)
			b.facing = p.direction_to(game.player)
	var r = game.spawn_beast(4,game.player + Vector2(-218,60))
	r.charge = 0.43
	r.aim = r.p.direction_to(game.player)
	r.facing = r.aim
	for i in 15:
		var b = game.spawn_beast(i%3,game.player + Vector2.from_angle(i+.4)* (96 + i*9))
		game.on_kill(b)
		b.hp = 0
	game.marks.clear()
	game.combat.cast(game)
	game.combat.tick_shots(game,.21)
	await shot("dusk-play")
	game.time = 499.0
	game.hunt.boss = game.spawn_beast(5, game.player + Vector2(132, 102))
	game.boss_started = true
	game.hunt.boss.hp *= 0.42
	game.hunt.boss.enraged = true
	game.hunt.boss.windup = .56
	game.shots.clear()
	game.marks.clear()
	r.charge = 0
	await shot("dusk-boss")
	game.hurt_player(10000)
	await shot("dusk-result")
	await click(Vector2(774,562))
	expect(game.mode == "title", "Result screen returns to title")
	game.queue_free()
	# 让混音线程处理最后的 stop，随后再结束场景树。
	await create_timer(0.18).timeout
	print("Visual smoke: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
