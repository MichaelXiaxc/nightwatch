extends SceneTree

const Scene = preload("res://nightwatch.tscn")
const Rules = preload("res://rules.gd")
const Game = preload("res://game.gd")
const Combat = preload("res://combat.gd")
const START_SEED := 13954
var failures: Array[String] = []
var game: Game


func _initialize() -> void:
	call_deferred("verify")


func check(condition: bool, explanation: String) -> void:
	if not condition:
		failures.append(explanation)
		printerr(explanation)


func verify() -> void:
	game = Scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	check(game.mode == "title" and game.ui.hero_buttons.size() == 5, "Main scene opens with five role buttons")
	verify_paths()
	verify_leveling()
	verify_building()
	verify_monsters()
	if "--balance" in OS.get_cmdline_user_args():
		for hero in Rules.HEROES.size():
			for plan in ["hunt", "camp", "trade"]:
				profile(hero, plan)
				await process_frame
	print("Nightwatch smoke: ", "PASS" if failures.is_empty() else "FAIL", " (", failures.size(), " errors)")
	quit(0 if failures.is_empty() else 1)


func reset(role: int = 0) -> void:
	game.reset_run(role, START_SEED)
	game.mode = "play"
	game.ui.show_run()


func verify_paths() -> void:
	reset()
	check(game.terrain.walls.size() == 23, "Camp starts with three destructible sides")
	check(game.terrain.rocks.size() >= 100, "Seeded world contains natural obstacles")
	var entry := Rules.CAMP + Vector2i(0, -5)
	var next := game.terrain.next_cell(entry)
	check(not game.terrain.walls.has(next) and next != entry, "Open camp can be routed around without hitting a wall")
	for x in range(-3,4):
		game.add_device(0, Rules.CAMP + Vector2i(x,3))
	game.terrain.prepare_path(game.player)
	next = game.terrain.next_cell(entry)
	check(game.terrain.walls.has(next), "Closed camp falls back to a breakable wall")
	var beast := game.spawn_beast(2, game.terrain.center(entry))
	var hp: float = game.terrain.walls[next].hp
	game.tick_beasts(0.016)
	check(game.terrain.walls[next].hp < hp and beast.bite_target == next, "An obstructed enemy actually attacks the wall")
	game.hurt_device(game.terrain.walls[next], 1000.0)
	game.terrain.prepare_path(game.player)
	check(not game.terrain.blocked(next), "Destroyed wall immediately releases its tile")


func verify_leveling() -> void:
	check(Rules.xp_required(14) - Rules.xp_required(13) > Rules.xp_required(5) - Rules.xp_required(4), "XP requirements accelerate")
	check(Rules.rarity_weights(20)[4] > Rules.rarity_weights(2)[4], "Higher levels increase legendary probability")
	for role in Rules.HEROES.size():
		game.ui.show_title()
		game.ui.hero_buttons[role].emit_signal("pressed")
		game.ui.title_enter.emit_signal("pressed")
		check(game.mode == "play" and game.hero == role, "Title role %d starts through its button" % role)
		for path in range(2):
			reset(role)
			game.level = 2
			game.xp = Rules.xp_required(game.level)
			game.advance(0.016, Vector2.ZERO)
			check(game.mode == "level" and game.choices.size() == 3, "Level opens three choices")
			check(not String(game.choices[path]["desc"]).is_empty(), "Upgrade cards have an effect description")
			game.pick_bonus(path)
			check(game.branch == path and game.branch_power > 0.0, "Role %d can pick path %d" % [role, path])
			var target := game.spawn_beast(2, game.player + Vector2(0, 70))
			for step in range(42):
				game.combat.tick(game, 1.0 / 60.0)
			check(target.hp < target.max_hp, "Role %d path %d lands its weapon hit" % [role, path])
	reset()
	var target := game.spawn_beast(0, game.player + Vector2(0,55))
	game.combat.hit(game, target, 100.0, true)
	check(game.loot.size() == 1 and game.loot[0].xp == 6, "Kill generates difficulty-based experience on the ground")
	for step in range(14):
		game.tick_loot(1.0/60.0)
	check(game.xp == 6 and game.loot.is_empty(), "XP attracts and deposits within the pickup radius")


func verify_building() -> void:
	reset()
	game.player = game.terrain.center(Rules.TERMINAL)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	game._unhandled_input(key)
	check(game.mode == "shop", "E opens the physical terminal")
	game.xp = 31
	game.ui.shop_xp_buttons[0].emit_signal("pressed")
	game.ui.shop_coin_buttons[2].emit_signal("pressed")
	check(game.xp == 13 and game.coins == 3 and game.loadout[0] == 3 and game.loadout[2] == 1, "Shop UI charges both currencies and puts purchases in the bag")
	check(not game.buy(3, true) and game.xp == 13, "Unaffordable purchase leaves currency intact")
	game._unhandled_input(key)
	game.ui.slots[2].emit_signal("pressed")
	var tile := Rules.TERMINAL + Vector2i(1, 0)
	check(game.selected_build == 2 and game.place_device(tile), "HUD selects a device and legal placement succeeds")
	check(game.devices.has(tile) and game.load_used == 3 and game.loadout[2] == 0, "Placement consumes inventory and reserves load")
	check(not game.place_device(tile), "An occupied tile cannot consume a second item")
	var tester := game.spawn_beast(2, game.terrain.center(tile + Vector2i(0,1)))
	game.tick_devices(0.42)
	check(tester.hp < tester.max_hp, "Single-target turret fires")
	game.remove_device(game.devices[tile])
	check(game.load_used == 0 and not game.devices.has(tile), "Removal restores deployment capacity")
	for kind in range(1, Rules.BUILDS.size()):
		reset()
		var at := Rules.CAMP + Vector2i(0,1)
		var device := game.add_device(kind,at)
		var p := game.terrain.center(at)
		var subject := game.spawn_beast(0, p + Vector2(20,0))
		var second := game.spawn_beast(0, p + Vector2(42,14))
		if kind == 6:
			game.player = p
			game.hp = 40.0
		if kind == 1:
			game.tick_devices(4.99)
			check(subject.hp == subject.max_hp and game.devices.has(at), "Mine does not arm before five seconds")
		game.tick_devices(13.01 if kind == 6 else 0.5)
		match kind:
			1:
				check(subject.hp <= 0.0 and second.hp <= 0.0 and not game.devices.has(at), "Mine explodes once and damages an area")
			2:
				check(subject.hp < subject.max_hp and second.hp == second.max_hp, "Ballista hits a single target")
			3:
				check(subject.hp < subject.max_hp and second.hp < second.max_hp, "Pot turret splashes both targets")
			4:
				check(subject.stun > 0.0 and second.stun > 0.0, "Net applies area control")
			5:
				check(subject.push.length() > 0.0 and second.push.length() > 0.0, "Pusher applies area displacement")
			6:
				check(is_equal_approx(game.hp,67.0) and not device.rice_ready, "Rice is collected in range and heals")
			7:
				check(game.fire_direction(subject).dot(Vector2.RIGHT) > 0.9, "Fire repels ordinary beasts")


func verify_monsters() -> void:
	reset()
	check(Rules.ENEMIES[0].speed < Rules.ENEMIES[1].speed and Rules.ENEMIES[2].hp > Rules.ENEMIES[1].hp,
		"Initial enemies span slow, fast and heavy profiles")
	var spitter := game.spawn_beast(3, game.player + Vector2(70,0))
	game.tick_beasts(0.02)
	check(not game.shots.is_empty() and game.shots[0].kind == Combat.SPIT, "Spitter attacks with a projectile")
	game.beasts.erase(spitter)
	var charger := game.spawn_beast(4, game.player + Vector2(75,0))
	charger.charge_ready = 0.0
	game.tick_beasts(0.016)
	check(charger.charge > 0.0 and charger.aim.dot(Vector2.LEFT) > 0.9, "Charger telegraphs a locked direction")
	var initial := charger.p
	for step in range(56):
		game.tick_beasts(1.0/60.0)
	check(charger.charge < 0.0 and charger.p != initial, "Charger commits after its warning")
	game.time = Rules.NIGHT - 0.01
	game.advance(0.02, Vector2.ZERO)
	var boss: Variant
	for beast in game.beasts:
		if beast.kind == 5:
			boss = beast
	check(game.boss_started and boss != null, "Final hunt spawns at eight minutes")
	if boss != null:
		game.combat.hit(game, boss, 9999.0)
		check(game.loot.back().xp == 110, "Horned king drops harvestable experience")
		game.advance(2.41, Vector2.ZERO)
		check(game.mode == "win", "Defeating the horned king wins the run")
	reset()
	var before_roll := game.player
	check(game.begin_roll(Vector2.DOWN) and not game.begin_roll(Vector2.DOWN), "Roll starts with a cooldown")
	var health_before := game.hp
	game.hurt_player(100.0)
	game.advance(0.15, Vector2.ZERO)
	check(game.hp == health_before and game.player.y > before_roll.y, "Roll grants brief invulnerability and moves")
	reset()
	game.hurt_player(9999.0)
	check(game.mode == "loss", "Zero health opens the defeat result")


func profile(hero: int, plan: String) -> void:
	reset(hero)
	# Advance the actual rules on a deterministic route without wall-clock waiting.
	var target := game.player
	var decision_at := 0.0
	var used_xp := false
	var orders := [2, 3, 6, 1, 4, 5, 7, 2, 3, 0, 0]
	var planned := 0
	var reserved := PackedVector2Array([Vector2(-2,2),Vector2(2,2),Vector2(1,1),Vector2(0,5),Vector2(-1,2),
		Vector2(0,3),Vector2(-3,1),Vector2(-3,5),Vector2(3,5),Vector2(-2,4),Vector2(2,4)])
	var anchor := game.terrain.center(Rules.TERMINAL)
	while game.mode in ["play","level"] and game.time < 555.0:
		if game.mode == "level":
			var best := 0
			var best_score := -1.0
			for i in game.choices.size():
				var option := game.choices[i]
				var priority := 4.0 if option.type == "branch" else 1.0
				if option.key in ["attack","haste","amp","burst"]:
					priority = 3.6
				elif option.key in ["reach","regen","leech","armor"]:
					priority = 2.5
				var score: float = priority + option.grade * 0.67
				if score > best_score:
					best_score = score
					best = i
			game.pick_bonus(best)
		if game.time >= decision_at:
			decision_at = game.time + 0.25
			var threat := game.combat.nearest(game,game.player,210.0,true)
			var shard_distance := 320.0
			target = anchor + Vector2.from_angle(game.time * 0.16) * (253.0 if plan == "hunt" else 135.0)
			if threat != null and threat.p.distance_to(game.player) < (83.0 if hero < 2 else 113.0):
				target = game.player + threat.p.direction_to(game.player) * 130.0
			else:
				for drop in game.loot:
					var distance := game.player.distance_to(drop.p)
					if distance < shard_distance and game.terrain.line_blocker(game.player, drop.p).x == -1:
						if plan == "hunt" or drop.p.distance_to(anchor) < 302.0:
							shard_distance = distance
							target = drop.p
				if hero < 2 and shard_distance > 130.0:
					var caster := game.combat.nearest(game,game.player,310.0,true)
					if caster != null and caster.kind == 3:
						target = caster.p
			if plan != "hunt" and game.hp < game.max_hp() * 0.7:
				for device in game.devices.values():
					if device.kind == 6 and device.rice_ready:
						target = game.terrain.center(device.cell)
						break
			if plan != "hunt" and planned < orders.size():
				var kind: int = orders[planned]
				var bill: Dictionary = Rules.BUILDS[kind]
				var wants_xp: bool = plan == "trade" and not used_xp and game.coins < bill.coin and game.xp >= bill.xp
				if game.coins >= bill.coin or wants_xp:
					if game.near_terminal():
						game.mode = "shop"
						var purchased := game.buy(kind, wants_xp)
						game.mode = "play"
						if purchased:
							used_xp = used_xp or wants_xp
							var tile := Rules.TERMINAL + Vector2i(reserved[planned])
							game.selected_build = kind
							game.place_device(tile)
							game.selected_build = -1
							planned += 1
					elif threat == null:
						target = anchor
			for beast in game.beasts:
				if beast.charge <= 0.0:
					continue
				var relative := game.player - beast.p
				var depth := relative.dot(beast.aim)
				var side := beast.aim.cross(relative)
				if depth > -10.0 and depth < 320.0 and absf(side) < 50.0:
					var escape := beast.aim.orthogonal() * (1.0 if side >= 0.0 else -1.0)
					if not game.terrain.clear_body(game.player + escape * 48.0, 12.0):
						escape = -escape
					target = game.player + escape * 90.0
					if beast.charge < 0.32:
						game.begin_roll(escape)
					break
		var shift := profile_direction(target)
		if game.roll_rest <= 0.0 and shift != Vector2.ZERO:
			var danger := game.combat.nearest(game,game.player,44.0,true)
			if danger != null and shift.dot(danger.p.direction_to(game.player)) > 0.15:
				game.begin_roll(shift)
		game.advance(1.0/28.0,shift)
	print("Balance %s %-5s %s %5.1fs Lv%02d HP %3d kills %3d/%3d XP %4d spent %3d builds %2d" %
		[Rules.HEROES[hero].name,plan,game.mode,game.time,game.level,roundi(game.hp),game.kills,game.device_kills,
		game.total_xp,game.xp_spent,game.deployed])


func profile_direction(target: Vector2) -> Vector2:
	if game.player.distance_to(target) < 11.0:
		return Vector2.ZERO
	var straight := game.player.direction_to(target)
	for turn in [0.0, 0.60, -0.60, 1.09, -1.09, 1.48, -1.48]:
		var option := straight.rotated(turn)
		if game.terrain.clear_body(game.player + option * 23.0,11.0):
			return option
	return Vector2.ZERO
