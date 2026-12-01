extends RefCounted

const Rules = preload("res://rules.gd")
const Actors = preload("res://actors.gd")
const ARROW := 0
const POT := 1
const SPIT := 2
const THORN := 3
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
	var aim: Vector2 = world.player.direction_to(target.p)
	if aim == Vector2.ZERO:
		aim = world.facing
	world.facing = aim
	world.strikes += 1
	world.weapon_cd = Rules.HEROES[hero].period / world.mult("haste")
	world.mark("spark", world.player + aim * 17.0, Vector2.ZERO, 13.0, 0.14, Rules.HEROES[hero].color)
	if world.strikes % 2 == 1:
		world.sound("strike")
	match hero:
		0:
			sweep(world, aim, 123.0 * size, power, 0.0, GLOW)
			if world.branch == 0 and world.strikes % 3 == 0:
				blast(world, world.player, 144.0 * size, power * (0.52 + 0.16 * rank), true, "ring", GLOW)
			elif world.branch == 1:
				sweep(world, -aim, 100.0 * size, power * (0.43 + 0.14 * rank), 0.17, FLAME)
		1:
			lance(world, aim, 172.0 * size, power, world.branch == 1)
			if world.branch == 0:
				var flank := power * (0.30 + 0.12 * rank)
				lance(world, aim.rotated(-0.27), 145.0 * size, flank)
				lance(world, aim.rotated(0.27), 145.0 * size, flank)
		2:
			var penetrations := 2
			if world.branch == 1:
				penetrations += 1 + floori(rank * 0.66)
			shoot(world, ARROW, world.player, aim, 648.0, power, 455.0 * size, penetrations, world.branch)
			if world.branch == 0:
				var flank := power * (0.38 + 0.12 * rank)
				shoot(world, ARROW, world.player, aim.rotated(-0.22), 620.0, flank, 411.0 * size, 2)
				shoot(world, ARROW, world.player, aim.rotated(0.22), 620.0, flank, 411.0 * size, 2)
		3:
			var distance: float = world.player.distance_to(target.p)
			var lead: Vector2 = target.p + target.facing * minf(distance / 540.0, 0.55) * target.speed * 0.62
			lob(world, world.player, lead, power, 104.0 * size, world.branch)
		4:
			chain(world, target, power, size)


func sweep(world, aim: Vector2, reach: float, power: float, dot_limit: float, color: Color) -> void:
	world.mark("swing", world.player, aim, reach, 0.23, color)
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
			var growth: float = 0.12 + 0.065 * world.branch_power
			hit(world, beast, power * (1.0 + growth * mini(i, 5)), true)
			beast.push += aim * (80.0 + world.branch_power * 16.0)
		else:
			hit(world, beast, power, true)


func chain(world, first: Actors.Beast, power: float, size: float) -> void:
	var jumps := 3
	var decay := 0.69
	var rank: float = world.branch_power
	if world.branch == 0:
		jumps += 1 + floori(rank * 0.7)
		decay = minf(0.95, 0.74 + rank * 0.028)
	elif world.branch == 1:
		power *= 1.12 + rank * 0.115
	var used: Array[Actors.Beast] = []
	var beast := first
	var previous: Vector2 = world.player
	for i in jumps:
		world.mark("chain", previous, beast.p, 3.0, 0.22, Color("#a5ead7"))
		hit(world, beast, power, true)
		if world.branch == 1:
			stun(beast, 0.25 + 0.125 * rank)
		used.append(beast)
		previous = beast.p
		power *= decay
		beast = nearest(world, previous, 131.0 * size, true, used)
		if beast == null:
			break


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
	if crit or beast.hp <= 0.0 or beast.kind == 5:
		world.mark("number", beast.p - Vector2(0, beast.radius + 9), Vector2.ZERO, 0.0, 0.52,
			Color("#ffe2a2") if crit else Color("#e8d6b9"), str(roundi(damage)))
	if player_damage:
		world.heal(actual * world.bonus("leech") * (0.22 if beast.kind == 5 else 1.0))
	if beast.hp <= 0.0:
		world.on_kill(beast)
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
			world.shots.remove_at(i)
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
					multiplier += 0.26 + world.branch_power * 0.16
				hit(world, beast, shot.damage * multiplier, true, shot.kind == ARROW)
				shot.hits -= 1
				if shot.hits <= 0:
					shot.remaining = 0.0
					break
		shot.p = next
		shot.remaining -= dt
		if shot.remaining <= 0.0:
			world.shots.remove_at(i)


func pot_impact(world, shot: Actors.Shot) -> void:
	var point := shot.p
	var cell: Vector2i = world.terrain.cell_at(point)
	if world.terrain.blocked(cell):
		# A lob can cross cover, but it cannot originate an explosion inside a solid cell.
		point = world.terrain.slide(shot.origin, shot.target - shot.origin, 4.0)
	blast(world, point, shot.radius, shot.damage, true, "blast", FLAME)
	if shot.branch == 0:
		var ember := Actors.Ember.new()
		ember.p = point
		ember.radius = shot.radius * (0.64 + world.branch_power * 0.05)
		ember.power = shot.damage * (0.11 + world.branch_power * 0.033)
		world.embers.append(ember)
	elif shot.branch == 1:
		var side := shot.origin.direction_to(point).orthogonal() * shot.radius * 0.72
		for offset: Vector2 in [side, -side]:
			lob(world, point, point + offset, shot.damage * (0.31 + world.branch_power * 0.09), shot.radius * 0.62, -1)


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
