extends Node2D

const Rules = preload("res://rules.gd")
const Actors = preload("res://actors.gd")
const Terrain = preload("res://terrain.gd")
const Combat = preload("res://combat.gd")
const FieldView = preload("res://field_view.gd")
const Interface = preload("res://interface.gd")
const Soundbook = preload("res://soundbook.gd")

const Hunt = preload("res://hunt.gd")
const Offerings = preload("res://offerings.gd")

var hunt := Hunt.new()
var rerolls := 2
var skill_cd := 0.0
var recoil := 0.0
var shake := 0.0
var flash := 0.0
var harvest := 0
var fires: Array[Actors.Device] = []
var simulation := false
var rng := RandomNumberGenerator.new()
var spawning := RandomNumberGenerator.new()
var upgrade_rolls := RandomNumberGenerator.new()
var loot_rolls := RandomNumberGenerator.new()
var terrain := Terrain.new()
var combat := Combat.new()
var field: FieldView
var field_pixels := SubViewport.new()
var field_screen := Sprite2D.new()
var cursor := Vector2.ZERO
var ui: Interface
var soundbook: Soundbook

var mode := "title"
var hero := 0
var player := Vector2.ZERO
var facing := Vector2.DOWN
var movement := Vector2.ZERO
var hp := 0.0
var invulnerable := 0.0
var roll_timer := 0.0
var roll_rest := 0.0
var roll_direction := Vector2.ZERO
var time := 0.0
var level := 1
var xp := 0
var coins := 0
var xp_spent := 0
var coins_spent := 0
var total_xp := 0
var kills := 0
var device_kills := 0
var deployed := 0
var branch := -1
var branch_power := 0.0
var branch_steps := 0
var perks: Dictionary = {}
var stats: Dictionary = {}
var strikes := 0
var weapon_cd := 0.0
var thorn_cd := 0.0
var spawn_cd := 0.0
var supply_at := 42.0
var invest := 0
var load_used := 0
var loadout := PackedInt32Array()
var selected_build := -1
var boss_started := false
var boss_felled := false
var dawn_at := 0.0
var ambience := 0.0
var world_seed := 0
var hint := ""
var hint_time := 0.0
var beasts: Array[Actors.Beast] = []
var devices: Dictionary = {}
var loot: Array[Actors.Loot] = []
var shots: Array[Actors.Shot] = []
var marks: Array[Actors.Mark] = []
var embers: Array[Actors.Ember] = []
var choices: Array[Dictionary] = []
var neighbors: Dictionary = {}


func _ready() -> void:
	rng.randomize()
	cursor = get_local_mouse_position()
	# 战场在 640 × 360 画布中绘制，每个地图格正好 21 像素。
	# 碰撞、选址、寻路和界面仍使用 1280 × 720 的逻辑坐标。
	field_pixels.name = "PixelField"
	field_pixels.size = Vector2i(640, 360)
	field_pixels.disable_3d = true
	field_pixels.snap_2d_transforms_to_pixel = true
	field_pixels.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	field_pixels.gui_disable_input = true
	add_child(field_pixels)
	field_pixels.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(.5, .5))
	field = FieldView.new()
	field.world = self
	field_pixels.add_child(field)
	field_screen.centered = false
	field_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	field_screen.scale = Vector2(2, 2)
	field_screen.texture = field_pixels.get_texture()
	add_child(field_screen)
	soundbook = Soundbook.new()
	add_child(soundbook)
	ui = Interface.new()
	ui.world = self
	add_child(ui)
	reset_run(0)
	mode = "title"
	ui.show_title()
	frame_field()


func reset_run(role: int, seed_override: int = 0) -> void:
	world_seed = seed_override if seed_override != 0 else rng.randi()
	rng.seed = world_seed
	spawning.seed = world_seed ^ 0x55b86270
	upgrade_rolls.seed = world_seed ^ 0x942b5fc1
	loot_rolls.seed = world_seed ^ 0xba3d1a95
	hunt.reset(world_seed)
	fires.clear()
	rerolls = 2
	harvest = 0
	recoil = 0.0
	skill_cd = 0.0
	shake = 0.0
	flash = 0.0
	hero = role
	time = 0.0
	level = 1
	xp = 0
	coins = 9
	xp_spent = 0
	coins_spent = 0
	total_xp = 0
	kills = 0
	device_kills = 0
	deployed = 0
	invest = 0
	load_used = 0
	loadout = PackedInt32Array([2, 1, 0, 0, 0, 0, 0, 0])
	selected_build = -1
	branch = -1
	branch_power = 0.0
	branch_steps = 0
	perks.clear()
	stats.clear()
	strikes = 0
	weapon_cd = 0.0
	thorn_cd = 0.0
	spawn_cd = 1.2
	supply_at = 42.0
	invulnerable = 0.0
	roll_timer = 0.0
	roll_rest = 0.0
	roll_direction = Vector2.ZERO
	boss_started = false
	boss_felled = false
	dawn_at = 0.0
	hint_time = 0.0
	beasts.clear()
	devices.clear()
	loot.clear()
	shots.clear()
	marks.clear()
	embers.clear()
	choices.clear()
	for cell in terrain.generate(rng):
		add_device(0, cell, true)
	player = terrain.center(Rules.CAMP + Vector2i(0, -1))
	facing = Vector2.DOWN
	movement = Vector2.ZERO
	hp = max_hp()
	terrain.prepare_path(player)


func start(role: int) -> void:
	reset_run(role)
	mode = "play"
	opening_pack()
	ui.show_run()
	sound("camp")
	frame_field()


func opening_pack() -> void:
	# 入口附近有一小群苔鼠，玩家有时间进行第一笔交易。
	for offset: Vector2i in [Vector2i(-6, 1), Vector2i(-2, 5), Vector2i(2, 6), Vector2i(6, -1), Vector2i(1, -6)]:
		var cell := Rules.CAMP + offset
		if not terrain.blocked(cell):
			spawn_beast(0, terrain.center(cell))


func title() -> void:
	mode = "title"
	selected_build = -1
	ui.show_title()


func _process(delta: float) -> void:
	ambience += delta
	if mode == "play":
		shake = maxf(0, shake - 22.0 * delta)
	frame_field()
	ui.queue_redraw()


func camera_center(view: Vector2) -> Vector2:
	var space := view * .5 - Vector2(183, 154)
	return player.clamp(space, Vector2(Rules.MAP * Rules.CELL) - space)


func _input(event: InputEvent) -> void:
	# 鼠标事件已由根视口换算到界面坐标，预览、下单和维护共用同一格。
	if event is InputEventMouse:
		cursor = event.position


func pointer_cell() -> Vector2i:
	return terrain.cell_at(cursor - field.position)


func frame_field() -> void:
	field_screen.visible = mode != "title"
	if not field_screen.visible:
		return
	var view := get_viewport_rect().size
	var focus := camera_center(view)
	var kick := Vector2(sin(ambience * 145.0), cos(ambience * 106.0)) * shake
	field.position = (view * .5 - focus + kick).snapped(Vector2(2, 2))
	field.queue_redraw()


func _physics_process(delta: float) -> void:
	if mode != "play":
		return
	var direction := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	advance(delta * (0.40 if selected_build >= 0 else 1.0), direction.limit_length())


func advance(dt: float, direction: Vector2) -> void:
	if mode != "play":
		return
	var old_phase := Rules.phase(time)
	time += dt
	skill_cd = maxf(0.0, skill_cd - dt)
	recoil = maxf(0.0, recoil - dt)
	flash = maxf(0.0, flash - dt)
	hint_time = maxf(0.0, hint_time - dt)
	invulnerable = maxf(0.0, invulnerable - dt)
	roll_rest = maxf(0.0, roll_rest - dt)
	if roll_timer > 0.0:
		roll_timer = maxf(0.0, roll_timer - dt)
		movement = roll_direction
		player = terrain.slide(player, roll_direction * 510.0 * dt, 11.0)
	else:
		movement = direction
		if movement != Vector2.ZERO:
			facing = movement
			player = terrain.slide(player, movement * float(Rules.HEROES[hero].pace) * mult("speed") * dt, 11.0)
	heal((0.50 + 0.035 * (level - 1) + bonus("regen")) * dt)
	if Rules.phase(time) != old_phase:
		sound("night")
	if boss_felled:
		tick_loot(dt)
		tick_marks(dt)
		if time >= dawn_at:
			mode = "win"
			ui.show_result(true)
		return
	if time >= supply_at:
		var payment := 4 + mini(1, Rules.phase(time))
		coins += payment
		supply_at += 42.0
		note("运来 %d 枚基建代币" % payment, 2.8)
		sound("camp")
	tick_spawns(dt)
	terrain.prepare_path(player)
	tick_beasts(dt)
	if mode != "play":
		return
	combat.tick(self, dt)
	if mode != "play":
		return
	tick_devices(dt)
	tick_loot(dt)
	for i in range(beasts.size() - 1, -1, -1):
		if beasts[i].hp <= 0.0:
			beasts.remove_at(i)
	tick_marks(dt)
	if mode != "play":
		return
	if not boss_felled and xp >= Rules.xp_required(level):
		open_level()


func tick_marks(dt: float) -> void:
	for i in range(marks.size() - 1, -1, -1):
		marks[i].time -= dt
		if marks[i].time <= 0.0:
			marks.remove_at(i)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if key == KEY_M:
			ui.toggle_audio()
			return
		if key == KEY_F11:
			ui.toggle_screen()
			return
		if mode == "title":
			ui.title_key(key)
		elif mode == "play":
			if key == KEY_E:
				if near_terminal():
					mode = "shop"
					selected_build = -1
					ui.show_shop()
					sound("camp")
				else:
					note("回到营地，在熏木终端旁按 E 交易。")
			elif key >= KEY_1 and key <= KEY_8:
				select_device(key - KEY_1)
			elif key == KEY_R:
				dismantle()
			elif key == KEY_F:
				enhance(pointer_cell())
			elif key == KEY_Q:
				combat.cast(self)
			elif key == KEY_SPACE:
				begin_roll(movement)
			elif key == KEY_ESCAPE:
				if selected_build >= 0:
					selected_build = -1
					ui.refresh()
				else:
					mode = "pause"
					ui.show_pause()
		elif mode == "shop" and key in [KEY_E, KEY_ESCAPE]:
			resume()
		elif mode == "pause" and key == KEY_ESCAPE:
			if ui.guide:
				ui.close_guide()
			else:
				resume()
		elif mode == "level" and key == KEY_R:
			reroll()
		elif mode in ["win", "loss"] and key in [KEY_ESCAPE, KEY_ENTER]:
			title()
		elif mode == "level" and key in [KEY_1, KEY_2, KEY_3]:
			pick_bonus(key - KEY_1)
	if event is InputEventMouseButton and event.pressed and mode == "play":
		if event.button_index == MOUSE_BUTTON_LEFT and selected_build >= 0:
			place_device(pointer_cell())
		elif event.button_index == MOUSE_BUTTON_RIGHT and selected_build >= 0:
			selected_build = -1
			ui.refresh()


func resume() -> void:
	mode = "play"
	if not simulation:
		ui.show_run()


func bonus(key: String) -> float:
	return stats.get(key, 0.0)


func mult(key: String) -> float:
	return 1.0 + bonus(key)


func power() -> float:
	return float(Rules.HEROES[hero].damage) * mult("attack") * mult("amp")


func attack_range() -> float:
	return float(Rules.HEROES[hero].reach) * mult("reach")


func max_hp() -> float:
	return float(Rules.HEROES[hero].hp) + bonus("hp")


func heal(amount: float) -> void:
	hp = minf(max_hp(), hp + amount)


func begin_roll(direction: Vector2) -> bool:
	if mode != "play" or roll_rest > 0.0:
		return false
	roll_direction = facing if direction.is_zero_approx() else direction.normalized()
	roll_timer = 0.23
	roll_rest = 2.4
	invulnerable = maxf(invulnerable, 0.27)
	mark("spark", player, Vector2.ZERO, 25.0, 0.25, Color("#e2d2a2"))
	if perks.has("trail"):
		var ember := Actors.Ember.new()
		ember.p = player
		ember.power = power() * (0.16 + 0.04 * float(perks.trail))
		ember.radius = 75.0 * mult("reach")
		embers.append(ember)
	sound("roll")
	return true


func hurt_player(damage: float) -> void:
	if invulnerable > 0.0 or mode != "play" or boss_felled:
		return
	var armor := bonus("armor") + float(Rules.HEROES[hero].get("armor", 0.0))
	var reduction := 100.0 / (100.0 + armor)
	var taken := maxf(1.0, damage - bonus("defense")) * reduction * (1.0 - bonus("resist"))
	hp = maxf(0.0, hp - taken)
	invulnerable = 0.62
	flash = 0.34
	shake = 4.0
	mark("number", player - Vector2(0, 26), Vector2.ZERO, 0.0, 0.58, Color("#ff987c"), "−%d" % roundi(taken))
	sound("hurt")
	if hp <= 0.0:
		mode = "loss"
		ui.show_result(false)


func note(message: String, duration: float = 2.3) -> void:
	hint = message
	hint_time = duration
	ui.refresh()


func mark(kind: String, point: Vector2, to: Vector2, radius: float, duration: float,
		color: Color, label: String = "") -> void:
	if simulation:
		return
	if marks.size() >= 200:
		marks.pop_front()
	var effect := Actors.Mark.new()
	effect.kind = kind
	effect.p = point
	effect.to = to
	effect.radius = radius
	effect.time = duration
	effect.life = duration
	effect.color = color
	effect.label = label
	marks.append(effect)


func sound(kind: String) -> void:
	soundbook.play_cue(kind)


func tick_spawns(dt: float) -> void:
	hunt.tick(self, dt)


func spawn_beast(kind: int, at: Vector2 = Vector2(-1.0, -1.0)) -> Actors.Beast:
	if at.x < 0.0:
		at = spawn_point(kind == 5)
	var data: Dictionary = Rules.ENEMIES[kind]
	var beast := Actors.Beast.new()
	var growth := Rules.enemy_growth(minf(time, Rules.NIGHT + 100.0)) if kind < 5 else 1.0
	beast.kind = kind
	beast.hp = data.hp * growth
	beast.max_hp = beast.hp
	beast.p = at
	beast.speed = data.speed * (1.0 + minf(time / Rules.NIGHT, 1.0) * 0.16)
	beast.damage = data.damage * (1.0 + (growth - 1.0) * 0.50)
	beast.radius = data.radius
	beast.xp = roundi(data.xp * (1.0 + (growth - 1.0) * 0.28))
	beast.charge_ready = spawning.randf_range(0.9, 2.5)
	beasts.append(beast)
	return beast


func spawn_point(for_boss: bool) -> Vector2:
	var view := get_viewport_rect().size
	var focus := camera_center(view)
	var outer := Rect2(focus - view * 0.5, view).grow(22.0)
	var best := player
	var best_score := -INF
	for attempt in 80:
		var angle := spawning.randf_range(0.0, TAU)
		var direction := Vector2.from_angle(angle)
		var gap := (520.0 if for_boss else 620.0) + spawning.randf_range(0.0, 225.0)
		var raw := player + direction * gap
		var cell: Vector2i = terrain.cell_at(raw).clamp(Vector2i.ONE, Rules.MAP - Vector2i(2, 2))
		var point := terrain.center(cell)
		if not terrain.clear_body(point, 18.0):
			continue
		var distance := point.distance_to(player)
		var score := distance - (500.0 if outer.has_point(point) else 0.0)
		if distance > (450.0 if for_boss else 540.0) and not outer.has_point(point):
			return point
		if score > best_score:
			best = point
			best_score = score
	return best


func tick_beasts(dt: float) -> void:
	neighbors.clear()
	for beast in beasts:
		var cell := terrain.cell_at(beast.p)
		if not neighbors.has(cell):
			neighbors[cell] = []
		neighbors[cell].append(beast)
	for beast in beasts:
		if beast.hp <= 0.0:
			continue
		beast.attack = maxf(0.0, beast.attack - dt)
		beast.flash = maxf(0.0, beast.flash - dt)
		beast.stun = maxf(0.0, beast.stun - dt)
		beast.stun_guard = maxf(0.0, beast.stun_guard - dt)
		beast.charge_ready = maxf(0.0, beast.charge_ready - dt)
		var body := minf(beast.radius * 0.72, 16.0)
		if beast.push.length_squared() > 9.0:
			beast.p = terrain.slide(beast.p, beast.push * dt, body)
			beast.push *= exp(-7.5 * dt)
		if beast.stun > 0.0:
			continue
		var offset := player - beast.p
		var distance := offset.length()
		if hunt.stomp(self, beast, distance, dt) or tick_charge(beast, distance, body, dt):
			continue
		var cell := terrain.cell_at(beast.p)
		var next := terrain.next_cell(cell)
		var to_wall: Actors.Device = terrain.walls.get(next)
		var goal := player if next == cell else terrain.center(next)
		# 接近窄口时先与本格中线对齐，避免身体卡在拐角。
		if next != cell and not terrain.clear_body(beast.p.move_toward(goal, 19.0), body):
			goal = terrain.center(cell)
		var direct := distance < 318.0 and terrain.line_blocker(beast.p, player).x == -1
		if direct and (next == cell or terrain.clear_body(beast.p.move_toward(player, minf(distance, 30.0)), body)):
			goal = player
		var repel := fire_direction(beast)
		if beast.kind == 3 and direct and distance <= 236.0 and repel.is_zero_approx():
			tick_spitter(beast, offset, distance)
			if distance > 137.0:
				continue
			goal = beast.p - offset.normalized() * 90.0
		if to_wall != null and to_wall.hp > 0.0 and beast.p.distance_to(terrain.center(next)) < 46.0:
			beast.bite_target = next
			beast.facing = beast.p.direction_to(terrain.center(next))
			if beast.attack <= 0.0:
				beast.attack = 0.86
				hurt_device(to_wall, beast.damage * (1.7 if beast.kind in [2, 5] else 1.13))
			continue
		beast.bite_target = Vector2i(-1, -1)
		if direct and distance < beast.radius + 16.0:
			if beast.attack <= 0.0:
				beast.attack = 0.78
				hurt_player(beast.damage)
			continue
		var direction := beast.p.direction_to(goal)
		if repel != Vector2.ZERO:
			direction = (repel * 1.75 + direction.orthogonal() * 0.63).normalized()
		else:
			direction = (direction + separation(beast, cell)).limit_length()
		if direction != Vector2.ZERO:
			beast.facing = direction.normalized()
			beast.p = terrain.slide(beast.p, direction * beast.speed * dt, body)
		if beast.attack <= 0.0 and distance > 55.0:
			var device: Actors.Device = devices.get(terrain.cell_at(beast.p))
			if device != null and device.kind not in [0, 1, 7] and beast.p.distance_to(terrain.center(device.cell)) < 17.0:
				beast.attack = 1.05
				hurt_device(device, beast.damage * 0.65)
		if mode == "loss":
			return


func separation(beast: Actors.Beast, cell: Vector2i) -> Vector2:
	var result := Vector2.ZERO
	for y in range(-1, 2):
		for x in range(-1, 2):
			for other: Actors.Beast in neighbors.get(cell + Vector2i(x, y), []):
				if other == beast:
					continue
				var offset := beast.p - other.p
				var space := (beast.radius + other.radius) * 0.70
				var length_sq := offset.length_squared()
				if length_sq > 0.01 and length_sq < space * space:
					result += offset.normalized() * (1.0 - sqrt(length_sq) / space)
	return result.limit_length(0.42)


func fire_direction(beast: Actors.Beast) -> Vector2:
	if beast.kind in [2, 5]:
		return Vector2.ZERO
	var repel := Vector2.ZERO
	for device in fires:
		var offset := beast.p - terrain.center(device.cell)
		if offset.length_squared() < pow(float(Rules.BUILDS[7].radius), 2.0):
			repel += Vector2.UP if offset.is_zero_approx() else offset.normalized()
	return repel.normalized()


func tick_spitter(beast: Actors.Beast, offset: Vector2, distance: float) -> void:
	beast.facing = offset.normalized()
	if beast.attack <= 0.0:
		beast.attack = 2.8
		combat.shoot(self, Combat.SPIT, beast.p, beast.facing, 222.0, beast.damage, maxf(360.0, distance + 35.0))
		mark("spark", beast.p + beast.facing * 16.0, Vector2.ZERO, 13.0, 0.31, Color("#d1dc80"))


func tick_charge(beast: Actors.Beast, distance: float, body: float, dt: float) -> bool:
	if beast.kind not in [4, 5]:
		return false
	if beast.charge > 0.0:
		beast.charge -= dt
		if beast.charge <= 0.0:
			beast.charge = -0.47 if beast.kind == 5 else -0.38
			sound("rush")
		return true
	if beast.charge < 0.0:
		var shift := beast.aim * (665.0 if beast.kind == 5 else 590.0) * dt
		var next := terrain.slide(beast.p, shift, body)
		var obstacle := terrain.line_blocker(beast.p, beast.p + beast.aim * (body + shift.length() + 4.0))
		if next.distance_to(beast.p) < shift.length() * 0.42:
			if terrain.walls.has(obstacle):
				hurt_device(terrain.walls[obstacle], beast.damage * 2.3)
			beast.charge = 0.0
		else:
			beast.p = next
			beast.charge = minf(0.0, beast.charge + dt)
		if beast.p.distance_to(player) < beast.radius + 19.0:
			hurt_player(beast.damage * 1.22)
		return true
	if beast.charge_ready <= 0.0 and distance > 52.0 and distance < (340.0 if beast.kind == 5 else 242.0):
		if terrain.line_blocker(beast.p, player).x == -1:
			beast.aim = beast.p.direction_to(player)
			beast.facing = beast.aim
			beast.charge = 1.06 if beast.kind == 5 else 0.83
			beast.charge_ready = 4.3 if beast.kind == 5 else 5.9
			return true
	return false


func on_kill(beast: Actors.Beast) -> void:
	kills += 1
	var drop := Actors.Loot.new()
	drop.p = beast.p
	drop.xp = beast.xp
	if beast.kind in [2, 3, 4] and loot_rolls.randf() < 0.055:
		drop.coins = 1
	if perks.has("harvest"):
		harvest += 1
		if harvest >= Rules.harvest_goal(perks.harvest):
			harvest = 0
			attract_all()
			drop.latch = true
	if beast.elite:
		drop.coins = 2
		drop.magnet = true
	if beast.kind == 5:
		attract_all()
		drop.latch = true
		drop.coins = 5
		boss_felled = true
		dawn_at = time + 2.4
		note("角王倒下。营火撑过了长夜。", 2.4)
		sound("level")
	loot.append(drop)
	mark("fall", beast.p, beast.facing, beast.radius, 0.43, Rules.ENEMIES[beast.kind].color)


func attract_all() -> void:
	for shard in loot:
		shard.latch = true
	mark("ring", player, Vector2.ZERO, 245.0, 0.68, Color("#9fffe6"))


func tick_loot(dt: float) -> void:
	var picked := false
	for i in range(loot.size() - 1, -1, -1):
		var drop := loot[i]
		var distance := player.distance_to(drop.p)
		if distance < 76.0 * mult("pickup"):
			drop.latch = true
		if drop.latch:
			drop.p = drop.p.move_toward(player, (270.0 + minf(distance, 240.0) * 2.2) * dt)
		if drop.p.distance_squared_to(player) < 232.0:
			xp += drop.xp
			total_xp += drop.xp
			coins += drop.coins
			if drop.magnet:
				attract_all()
				note("引萤石   ·   收集林中全部经验")
			loot.remove_at(i)
			picked = true
	if picked:
		sound("xp")


func near_terminal() -> bool:
	return player.distance_to(terrain.center(Rules.TERMINAL)) < 88.0


func construction_capacity() -> int:
	return 20 + 4 * Rules.craft_rank(invest)


func construction_multiplier() -> float:
	return 1.0 + Rules.craft_rank(invest) * Rules.CRAFT_BONUS


func buy(kind: int, pay_with_xp: bool) -> bool:
	if mode != "shop" or kind < 0 or kind >= Rules.BUILDS.size():
		return false
	var data: Dictionary = Rules.BUILDS[kind]
	if pay_with_xp:
		var price := Rules.trade_price(kind, level)
		if xp < price:
			return false
		xp -= price
		xp_spent += price
	else:
		if coins < data.coin:
			return false
		coins -= data.coin
		coins_spent += data.coin
	loadout[kind] += 1
	if not simulation:
		ui.refresh_shop()
	sound("trade")
	return true


func select_device(kind: int) -> void:
	if mode != "play" or kind < 0 or kind >= Rules.BUILDS.size():
		return
	if loadout[kind] <= 0:
		note("背囊没有%s。靠近营地终端，按 E 交易。" % Rules.BUILDS[kind].name)
		return
	selected_build = -1 if selected_build == kind else kind
	ui.refresh()


func build_error(kind: int, cell: Vector2i) -> String:
	if kind < 0 or kind >= Rules.BUILDS.size() or loadout[kind] <= 0:
		return "背囊没有这种设施。"
	if terrain.blocked(cell) or devices.has(cell) or cell == Rules.TERMINAL:
		return "此格已有设施或天然障碍。"
	if player.distance_to(terrain.center(cell)) > Rules.BUILD_REACH:
		return "离玩家太远。"
	if load_used + int(Rules.BUILDS[kind].load) > construction_capacity():
		return "营造承载已满。靠近设施按 R 拆除。"
	var point := terrain.center(cell)
	if kind == 0:
		if absf(point.x - player.x) < Rules.CELL * 0.5 + 12.0 and absf(point.y - player.y) < Rules.CELL * 0.5 + 12.0:
			return "木栅不能压住玩家。"
		for beast in beasts:
			if absf(point.x - beast.p.x) < Rules.CELL * 0.5 + 17.0 and absf(point.y - beast.p.y) < Rules.CELL * 0.5 + 17.0:
				return "猎物占着这一格。"
	return ""


func place_device(cell: Vector2i) -> bool:
	if mode != "play" or selected_build < 0:
		return false
	var error := build_error(selected_build, cell)
	if not error.is_empty():
		note(error)
		return false
	var kind := selected_build
	var before := Rules.craft_rank(invest)
	add_device(kind, cell)
	loadout[kind] -= 1
	invest += Rules.BUILDS[kind].coin
	deployed += 1
	if loadout[kind] == 0:
		selected_build = -1
	if Rules.craft_rank(invest) > before:
		note("营造工艺提升至 %d 阶 · 炮台伤害和新造设施耐久上升。" % Rules.craft_rank(invest), 3.3)
	else:
		note("%s已部署。" % Rules.BUILDS[kind].name, 1.2)
	var point := terrain.center(cell)
	mark("ring", point, Vector2.ZERO, 26.0, 0.27, Rules.BUILDS[kind].color)
	sound("trade")
	return true


func add_device(kind: int, cell: Vector2i, starter: bool = false) -> Actors.Device:
	var data: Dictionary = Rules.BUILDS[kind]
	var device := Actors.Device.new()
	device.kind = kind
	device.cell = cell
	device.max_hp = float(data.hp) * (0.78 if starter else construction_multiplier())
	device.hp = device.max_hp
	device.timer = data.period if kind in [1, 6] else 0.30
	device.starter = starter
	devices[cell] = device
	if kind == 7:
		fires.append(device)
	if kind == 0:
		terrain.walls[cell] = device
		terrain.dirty = true
	if not starter:
		load_used += data.load
	return device


func remove_device(device: Actors.Device) -> void:
	devices.erase(device.cell)
	if device.kind == 7:
		fires.erase(device)
	if device.kind == 0:
		terrain.walls.erase(device.cell)
		terrain.dirty = true
	if not device.starter:
		load_used -= Rules.BUILDS[device.kind].load


func enhance(cell: Vector2i) -> bool:
	var d: Actors.Device = devices.get(cell)
	if mode != "play" or not d or d.kind not in [2, 3, 4, 5] or d.tier >= 2:
		note("指向一座未满级的炮台、捕网或推击器，按 F 强化。")
		return false
	if terrain.center(cell).distance_to(player) > Rules.BUILD_REACH:
		note("离设施太远了。")
		return false
	var cost := 3 + 2 * d.tier
	if coins < cost:
		note("强化需要 %d 枚基建代币" % cost)
		return false
	d.tier += 1
	coins -= cost
	coins_spent += cost
	d.max_hp += 28
	d.hp = d.max_hp
	mark("ring", terrain.center(cell), Vector2.ZERO, 47, 0.33, Color("#ffce78"))
	note("%s升至 %d 级，耐久已补满" % [Rules.BUILDS[d.kind].name, d.tier + 1])
	sound("trade")
	return true


func dismantle() -> void:
	var cell := pointer_cell()
	var device: Actors.Device = devices.get(cell)
	if device == null or device.starter or player.distance_to(terrain.center(cell)) > Rules.BUILD_REACH:
		note("将鼠标指向身边自己建的设施，再按 R。")
		return
	remove_device(device)
	note("已拆除%s，腾出承载。" % Rules.BUILDS[device.kind].name)
	sound("trade")


func hurt_device(device: Actors.Device, damage: float) -> void:
	if device.hp <= 0.0:
		return
	device.hp -= damage
	mark("spark", terrain.center(device.cell), Vector2.ZERO, 14.0, 0.25, Color("#d8ab7a"))
	if device.hp <= 0.0:
		remove_device(device)
		mark("fall", terrain.center(device.cell), Vector2.UP, 21.0, 0.45, Color("#ce8e66"))


func tick_devices(dt: float) -> void:
	for device: Actors.Device in devices.values():
		var kind := device.kind
		if kind in [0, 7]:
			continue
		var point := terrain.center(device.cell)
		var data: Dictionary = Rules.BUILDS[kind]
		device.timer = maxf(0.0, device.timer - dt)
		if kind == 6:
			device.rice_ready = device.rice_ready or device.timer <= 0.0
			if device.rice_ready and hp < max_hp() - 0.1 and player.distance_squared_to(point) < 44.0 * 44.0:
				heal(data.power)
				device.rice_ready = false
				device.timer = data.period
				mark("number", player - Vector2(0, 24), Vector2.ZERO, 0.0, 0.62, Color("#b9dc8e"), "+%d" % data.power)
				sound("xp")
			continue
		if device.timer > 0.0:
			continue
		var seek := 26.0 if kind == 1 else float(data.radius)
		var target := combat.nearest(self, point, seek, kind != 1)
		if target == null:
			continue
		device.timer = data.period / (1.0 + 0.12 * device.tier)
		var before := kills
		var strength := float(data.power) * (1.0 + 0.24 * device.tier)
		match kind:
			1:
				remove_device(device)
				combat.blast(self, point, data.radius, strength, false, "blast", Color("#f8a16d"))
				sound("blast")
			2:
				mark("line", point, target.p, 3.0, 0.14, Color("#f7d698"))
				combat.hit(self, target, strength * construction_multiplier())
			3:
				mark("line", point, target.p, 2.0, 0.16, Color("#efa77e"))
				combat.blast(self, target.p, 88.0, strength * construction_multiplier(), false, "blast", Color("#ec9d69"))
				sound("blast")
			4:
				mark("net", target.p, Vector2.ZERO, 83.0, 0.49, Color("#c1d8a8"))
				for beast in beasts:
					if beast.p.distance_squared_to(target.p) < 83.0 * 83.0 and terrain.line_blocker(target.p, beast.p).x == -1:
						combat.stun(beast, strength)
			5:
				mark("ring", point, Vector2.ZERO, data.radius, 0.35, Color("#dfca9f"))
				for beast in beasts:
					if beast.hp > 0.0 and point.distance_squared_to(beast.p) <= seek * seek and terrain.line_blocker(point, beast.p).x == -1:
						beast.push += point.direction_to(beast.p) * strength * (2.3 if beast.kind == 5 else 7.5)
		device_kills += kills - before


func open_level() -> void:
	xp -= Rules.xp_required(level)
	level += 1
	heal(max_hp() * 0.20)
	mode = "level"
	Offerings.draw(self)
	if not simulation:
		ui.show_level()
	sound("level")


func reroll() -> void:
	if mode != "level" or rerolls < 1:
		return
	rerolls -= 1
	Offerings.draw(self)
	ui.show_level()
	sound("trade")


func pick_bonus(index: int) -> void:
	if mode != "level" or index < 0 or index >= choices.size():
		return
	var choice := choices[index]
	match String(choice.type):
		"stat":
			stats[choice.key] = bonus(choice.key) + choice.value
			if choice.key == "hp":
				heal(choice.value)
		"trait":
			perks[choice.key] = float(perks.get(choice.key, 0.0)) + choice.value
		"branch":
			branch = choice.key
			branch_steps += 1
			branch_power += choice.value
		"restore":
			match String(choice.key):
				"heal":
					heal(max_hp() * choice.value)
				"coins":
					coins += int(choice.value)
				"mine":
					loadout[1] += 1
	if xp >= Rules.xp_required(level):
		open_level()
	else:
		resume()
