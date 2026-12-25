extends RefCounted

const Rules = preload("res://rules.gd")
const Actors = preload("res://actors.gd")
const ARROW := 0
const POT := 1
const SPIT := 2
const THORN := 3
const PIN := 4
const RETURN_ARROW := 5
const GLOW := Color("#e7cf9a")
const FLAME := Color("#ef9762")
const MOSS := Color("#a6d297")


func tick(world, dt: float) -> void:
	world.weapon_cd = maxf(0.0, world.weapon_cd - dt)
	world.thorn_cd = maxf(0.0, world.thorn_cd - dt)
	var target: Actors.Beast
	if world.weapon_cd <= 0.0:
		target = nearest(world, world.player, world.attack_range(), world.hero != 3)
		if target != null:
			attack(world, target)
	if world.perks.get("thorn", 0.0) > 0.0 and world.thorn_cd <= 0.0:
		target = nearest(world, world.player, 318.0 * world.mult("reach"), true)
		if target != null:
			var tier: float = world.perks["thorn"]
			world.thorn_cd = 5.3 / (1.0 + 0.28 * tier)
			shoot(world, THORN, world.player, world.player.direction_to(target.p),
				510.0, world.power() * (0.38 + 0.17 * tier), 330.0, 1 + floori(tier))
	tick_shots(world, dt)
	tick_embers(world, dt)


func nearest(world, point: Vector2, radius: float, visible: bool = false, excluded: Array = []) -> Actors.Beast:
	var best: Actors.Beast
	var best_distance := radius * radius
	for beast: Actors.Beast in world.beasts:
		if beast.hp <= 0.0 or beast in excluded:
			continue
		var distance := point.distance_squared_to(beast.p)
		if distance > best_distance:
			continue
		if visible and world.terrain.line_blocker(point, beast.p).x != -1:
			continue
		best_distance = distance
		best = beast
	return best


func attack(world, target: Actors.Beast) -> void:
	var hero: int = world.hero
	var size: float = world.mult("reach")
	var power: float = world.power()
	var rank: float = world.branch_power
	var mastered: bool = world.branch_steps >= Rules.BRANCH_MAX
	var aim: Vector2 = world.player.direction_to(target.p)
	if aim == Vector2.ZERO:
		aim = world.facing
	world.facing = aim
	world.strikes += 1
	world.recoil = 0.22
	world.weapon_cd = Rules.HEROES[hero].period / world.mult("haste")
	world.mark("spark", world.player + aim * 17.0, Vector2.ZERO, 13.0, 0.14, Rules.HEROES[hero].color)
	if world.strikes % 2 == 1:
		world.sound("strike")
	match hero:
		0:
			sweep(world, aim, world.attack_range(), power, 0.0, GLOW)
			if world.branch == 0 and world.strikes % (2 if mastered else 3) == 0:
				blast(world, world.player, 144.0 * size, power * Rules.branch_ratio(0, 0, rank), true, "ring", GLOW)
				if mastered:
					for b: Actors.Beast in world.beasts:
						if b.p.distance_to(world.player) <= 144.0 * size and world.terrain.line_blocker(world.player, b.p).x == -1:
							stun(b, 0.6)
			elif world.branch == 1:
				sweep(world, -aim, 100.0 * size, power * Rules.branch_ratio(0, 1, rank), -1.01 if mastered else 0.17, FLAME)
		1:
			lance(world, aim, world.attack_range(), power, world.branch == 1)
			if world.branch == 0:
				var flank := power * Rules.branch_ratio(1, 0, rank)
				lance(world, aim.rotated(-0.27), 145.0 * size, flank)
				lance(world, aim.rotated(0.27), 145.0 * size, flank)
				if mastered:
					for angle: float in [-0.57, 0.57]:
						lance(world, aim.rotated(angle), 148.0 * size, flank)
		2:
			var penetrations := 2
			if world.branch == 1:
				penetrations += 1 + floori(rank * 0.66)
			shoot(world, ARROW, world.player, aim, 648.0, power, 455.0 * size, penetrations, world.branch)
			if world.branch == 0:
				var flank := power * Rules.branch_ratio(2, 0, rank)
				shoot(world, ARROW, world.player, aim.rotated(-0.22), 620.0, flank, 411.0 * size, 2)
				shoot(world, ARROW, world.player, aim.rotated(0.22), 620.0, flank, 411.0 * size, 2)
				if mastered:
					for angle: float in [-0.44, 0.44]:
						shoot(world, ARROW, world.player, aim.rotated(angle), 620.0, flank, 411.0 * size, 2)
		3:
			var distance: float = world.player.distance_to(target.p)
			var lead: Vector2 = target.p + target.facing * minf(distance / 540.0, 0.55) * target.speed * 0.62
			lob(world, world.player, lead, power, 104.0 * size, world.branch)
		4:
			chain(world, target, power, size)


func sweep(world, aim: Vector2, reach: float, power: float, dot_limit: float, color: Color) -> void:
	world.mark("swing" if dot_limit >= -1.0 else "ring", world.player, aim, reach, 0.23, color)
	for beast: Actors.Beast in world.beasts:
		var offset: Vector2 = beast.p - world.player
		if offset.length_squared() > pow(reach + beast.radius * 0.45, 2.0):
			continue
		if not offset.is_zero_approx() and offset.normalized().dot(aim) < dot_limit:
			continue
		if world.terrain.line_blocker(world.player, beast.p).x == -1:
			hit(world, beast, power, true)


func lance(world, aim: Vector2, reach: float, power: float, momentum: bool = false) -> void:
	var origin: Vector2 = world.player
	var end := origin + aim * reach
	world.mark("line", origin + aim * 18.0, end, 4.0, 0.19, GLOW)
	var ordered: Array[Actors.Beast] = []
	for beast: Actors.Beast in world.beasts:
		var offset := beast.p - origin
		var forward := offset.dot(aim)
		if beast.hp > 0.0 and forward > -5.0 and forward <= reach and absf(aim.cross(offset)) < 16.0 + beast.radius * 0.65:
			if world.terrain.line_blocker(origin, beast.p).x == -1:
				ordered.append(beast)
	if momentum:
		ordered.sort_custom(func(a: Actors.Beast, b: Actors.Beast) -> bool:
			return origin.distance_squared_to(a.p) < origin.distance_squared_to(b.p))
	for i in ordered.size():
		var beast := ordered[i]
		if momentum:
			var growth: float = Rules.branch_ratio(1, 1, world.branch_power)
			hit(world, beast, power * (1.0 + growth * mini(i, 5)), true)
			beast.push += aim * (80.0 + world.branch_power * 16.0)
		else:
			hit(world, beast, power, true)

	if momentum and world.branch_steps == Rules.BRANCH_MAX and not ordered.is_empty():
		blast(world, ordered.back().p, 63.0, power * 0.72, true, "blast", GLOW, false)


func chain(world, first: Actors.Beast, power: float, size: float) -> void:
	var jumps := 3
	var decay := 0.69
	var rank: float = world.branch_power
	if world.branch == 0:
		jumps += 1 + floori(rank * 0.7)
		decay = Rules.branch_ratio(4, 0, rank)
	elif world.branch == 1:
		power *= Rules.branch_ratio(4, 1, rank)
	var original_power := power
	var mastered: bool = world.branch_steps == Rules.BRANCH_MAX
	var used: Array[Actors.Beast] = []
	var beast := first
	var previous: Vector2 = world.player
	for i in jumps:
		world.mark("chain", previous, beast.p, 3.0, 0.22, Color("#a5ead7"))
		hit(world, beast, power, true)
		if world.branch == 1:
			stun(beast, 0.25 + 0.125 * rank)
			if mastered:
				blast(world, beast.p, 57.0, power * 0.34, true, "ring", MOSS, false)
		used.append(beast)
		previous = beast.p
		power *= decay
		beast = nearest(world, previous, 131.0 * size, true, used)
		if beast == null:
			break

	if world.branch == 0 and mastered and first.hp > 0:
		world.mark("chain", previous, first.p, 4.0, 0.4, Color("#ddfff0"))
		hit(world, first, original_power * 0.85, true, false)


func hit(world, beast: Actors.Beast, base: float, player_damage: bool = false, allows_traits: bool = true) -> void:
	if beast.hp <= 0.0:
		return
	var crit: bool = player_damage and world.rng.randf() < 0.05 + world.bonus("crit")
	var damage := base
	if crit:
		damage *= 1.55 + world.bonus("crit_damage")
	var actual := minf(damage, beast.hp)
	beast.hp -= damage
	beast.flash = 0.11
	if player_damage or beast.hp <= 0.0 or beast.kind == 5:
		if crit:
			world.shake = maxf(1.9, world.shake)
		world.mark("number", beast.p - Vector2(0, beast.radius + 9), Vector2.ZERO, 0.0, 0.52,
			Color("#ffe2a2") if crit else Color("#e8d6b9"), str(roundi(damage)) + ("!" if crit else ""))
	if player_damage:
		world.heal(actual * world.bonus("leech") * (0.22 if beast.kind == 5 else 1.0))
	if beast.hp <= 0.0:
		world.on_kill(beast)
		if player_damage:
			world.skill_cd = maxf(0.0, world.skill_cd - Rules.SKILL_REFUND)
		if player_damage and allows_traits:
			world.heal(float(Rules.HEROES[world.hero].get("recover", 0.0)))
		if player_damage and allows_traits and world.perks.get("burst", 0.0) > 0.0:
			var grade: float = world.perks["burst"]
			blast(world, beast.p, (65.0 + 12.0 * grade) * world.mult("reach"),
				world.power() * (0.17 + 0.12 * grade), true, "ring", MOSS, false)
	var bounce: float = world.perks.get("bounce", 0.0)
	if player_damage and allows_traits and bounce > 0.0:
		var other := nearest(world, beast.p, (83.0 + bounce * 13.0) * world.mult("reach"), true, [beast])
		if other != null:
			world.mark("chain", beast.p, other.p, 2.0, 0.17, MOSS)
			hit(world, other, base * (0.16 + bounce * 0.13), true, false)


func stun(beast: Actors.Beast, duration: float) -> void:
	if beast.hp <= 0.0 or beast.stun_guard > 0.0 or beast.charge < 0.0:
		return
	beast.stun = duration * (0.28 if beast.kind == 5 else 1.0)
	beast.stun_guard = beast.stun + 0.85


func blast(world, point: Vector2, radius: float, power: float, player_damage: bool, effect: String,
		color: Color, allows_traits: bool = true) -> void:
	world.mark(effect, point, Vector2.ZERO, radius, 0.32, color)
	for beast: Actors.Beast in world.beasts:
		if beast.hp > 0.0 and point.distance_squared_to(beast.p) <= radius * radius:
			if world.terrain.line_blocker(point, beast.p).x == -1:
				hit(world, beast, power, player_damage, allows_traits)


func shoot(world, kind: int, point: Vector2, direction: Vector2, speed: float, damage: float,
		reach: float, penetrations: int = 1, branch: int = -1) -> void:
	var shot := Actors.Shot.new()
	shot.kind = kind
	shot.p = point
	shot.origin = point
	shot.velocity = direction * speed
	shot.damage = damage
	shot.remaining = reach / speed
	shot.hits = penetrations
	shot.branch = branch
	world.shots.append(shot)


func lob(world, from: Vector2, to: Vector2, damage: float, radius: float, branch: int) -> void:
	var shot := Actors.Shot.new()
	shot.kind = POT
	shot.origin = from
	shot.p = from
	shot.target = to
	shot.damage = damage
	shot.radius = radius
	shot.remaining = clampf(from.distance_to(to) / 510.0, 0.22, 0.68)
	shot.branch = branch
	world.shots.append(shot)


func tick_shots(world, dt: float) -> void:
	for i in range(world.shots.size() - 1, -1, -1):
		var shot: Actors.Shot = world.shots[i]
		var next := shot.p + shot.velocity * dt
		if shot.kind == POT:
			shot.remaining -= dt
			shot.age += dt
			shot.p = shot.origin.lerp(shot.target, clampf(shot.age / (shot.age + shot.remaining), 0.0, 1.0))
			if shot.remaining <= 0.0:
				world.shots.remove_at(i)
				pot_impact(world, shot)
			continue
		var blocker: Vector2i = world.terrain.line_blocker(shot.p, next)
		if blocker.x != -1:
			if shot.kind == SPIT and world.terrain.walls.has(blocker):
				world.hurt_device(world.terrain.walls[blocker], shot.damage)
			end_flight(world, shot, i)
			continue
		if shot.kind == SPIT:
			if Geometry2D.get_closest_point_to_segment(world.player, shot.p, next).distance_to(world.player) <= 17.0:
				world.hurt_player(shot.damage)
				shot.remaining = 0.0
		else:
			for beast: Actors.Beast in world.beasts:
				if beast.hp <= 0.0 or beast in shot.hit:
					continue
				if Geometry2D.get_closest_point_to_segment(beast.p, shot.p, next).distance_squared_to(beast.p) > pow(beast.radius + 4.0, 2.0):
					continue
				shot.hit.append(beast)
				var multiplier := 1.0
				if shot.branch == 1 and beast.kind in [2, 5]:
					multiplier += Rules.branch_ratio(2, 1, world.branch_power)
				hit(world, beast, shot.damage * multiplier, true, shot.kind == ARROW)
				if shot.kind == PIN:
					stun(beast, 1.0)
				shot.hits -= 1
				if shot.hits <= 0:
					shot.remaining = 0.0
					break
		shot.p = next
		shot.remaining -= dt
		if shot.remaining <= 0.0:
			end_flight(world, shot, i)


func end_flight(world, shot: Actors.Shot, index: int) -> void:
	world.shots.remove_at(index)
	if shot.kind == ARROW and shot.branch == 1 and world.branch_steps == Rules.BRANCH_MAX:
		var length := shot.p.distance_to(shot.origin)
		if length > 1.0:
			shoot(world, RETURN_ARROW, shot.p, shot.p.direction_to(shot.origin), 670.0,
				shot.damage * 0.68, length, 8)


func pot_impact(world, shot: Actors.Shot) -> void:
	var point := shot.p
	var cell: Vector2i = world.terrain.cell_at(point)
	if world.terrain.blocked(cell):
		# A lob can cross cover, but it cannot originate an explosion inside a solid cell.
		point = world.terrain.slide(shot.origin, shot.target - shot.origin, 4.0)
	blast(world, point, shot.radius, shot.damage, true, "blast", FLAME)
	if shot.branch in [0, -2]:
		var ember := Actors.Ember.new()
		ember.p = point
		ember.radius = shot.radius * (0.64 + world.branch_power * 0.05)
		ember.power = shot.damage * Rules.branch_ratio(3, 0, world.branch_power)
		if world.branch_steps == Rules.BRANCH_MAX and world.branch == 0:
			ember.life = 4.8
			ember.radius *= 1.3
		world.embers.append(ember)
	elif shot.branch == 1:
		var side := shot.origin.direction_to(point).orthogonal() * shot.radius * 0.72
		var offsets := [side, -side]
		if world.branch_steps == Rules.BRANCH_MAX:
			offsets.append_array([side.orthogonal(), -side.orthogonal()])
		for offset: Vector2 in offsets:
			lob(world, point, point + offset, shot.damage * Rules.branch_ratio(3, 1, world.branch_power), shot.radius * 0.62, -1)


func tick_embers(world, dt: float) -> void:
	for i in range(world.embers.size() - 1, -1, -1):
		var ember: Actors.Ember = world.embers[i]
		ember.life -= dt
		ember.timer -= dt
		if ember.life <= 0.0:
			world.embers.remove_at(i)
		elif ember.timer <= 0.0:
			ember.timer += 0.55
			blast(world, ember.p, ember.radius, ember.power, true, "ring", FLAME, false)


# 绝技以人物面板为基准，额外攻击只触发一层弹射和尸爆。
func cast(w) -> bool:
	if w.mode != "play" or w.skill_cd > 0.0 or w.boss_felled:
		return false
	var origin: Vector2 = w.player
	var size: float = w.mult("reach")
	var range_limit: float = [185.0, 312.0, 465.0, 415.0, 332.0][w.hero] * size
	var target := nearest(w, origin, range_limit, w.hero not in [3, 4])
	if not target and w.hero != 4:
		w.note("绝技范围内还没有猎物", 0.9)
		return false
	var aim: Vector2 = origin.direction_to(target.p) if target else w.facing
	if aim.is_zero_approx():
		aim = w.facing
	w.facing = aim
	w.recoil = 0.22
	w.shake = 3.0
	w.skill_cd = Rules.SKILLS[w.hero][1]
	w.sound("blast" if w.hero in [0, 3] else "camp")
	var strength: float = w.power()
	w.mark("number", origin - Vector2(0, 49), Vector2.ZERO, 0.0, 0.84, GLOW, Rules.SKILLS[w.hero][0])
	match w.hero:
		0:
			blast(w, origin, range_limit, strength * 2.4, true, "blast", FLAME)
			for b: Actors.Beast in w.beasts:
				if b.p.distance_to(origin) <= range_limit and w.terrain.line_blocker(origin, b.p).x == -1:
					stun(b, 1.1)
					b.push += origin.direction_to(b.p) * (100.0 if b.kind == 5 else 520.0)
		1:
			w.invulnerable = maxf(w.invulnerable, 1.0)
			for i in range(-2, 3):
				lance(w, aim.rotated(i * 0.24), range_limit, strength * 0.88)
		2:
			for i in range(-4, 5):
				shoot(w, PIN, origin, aim.rotated(i * 0.14), 694.0, strength, range_limit, 5)
		3:
			for i in 6:
				var landing := target.p if i == 0 else target.p + Vector2.from_angle(i * TAU / 5.0) * 83.0
				lob(w, origin, landing, strength * 1.25, 78.0 * size, -2)
		4:
			w.mark("ring", origin, Vector2.ZERO, range_limit, 0.68, Color("#7af2dc"))
			for b: Actors.Beast in w.beasts:
				if b.p.distance_to(origin) <= range_limit:
					stun(b, 2.0)
					w.mark("chain", origin, b.p, 2.0, 0.4, Color("#a5ead7"))
					hit(w, b, strength * 1.4, true, false)
			for i in range(w.shots.size() - 1, -1, -1):
				if w.shots[i].kind == SPIT and w.shots[i].p.distance_to(origin) < range_limit:
					w.shots.remove_at(i)
	var relay: float = w.perks.get("relay", 0.0)
	if relay > 0:
		for d: Actors.Device in w.devices.values():
			var p: Vector2 = w.terrain.center(d.cell)
			if d.kind in [2, 3, 4, 5] and origin.distance_to(p) <= 315:
				d.timer = 0.0
				blast(w, p, 96.0, strength * (0.45 + 0.18 * relay), true, "ring", MOSS, false)
	return true
