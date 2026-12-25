extends RefCounted

const Rules = preload("res://rules.gd")
const Actors = preload("res://actors.gd")
const Combat = preload("res://combat.gd")

# 将兽潮与普通怪物的计时拆开。每一局使用独立随机序列，
# 升级洗牌、暴击与掉落不会改变下一波方位。
var wave := 0
var side := 0
var next_wave := Rules.WAVE_PERIOD
var pending := 0
var cadence := 0.0
var alerted := false
var rng := RandomNumberGenerator.new()
var boss: Actors.Beast


func reset(seed_value: int) -> void:
	rng.seed = seed_value ^ 0x6ae89c
	wave = 0
	side = rng.randi_range(0, 7)
	next_wave = Rules.WAVE_PERIOD
	pending = 0
	cadence = 0.0
	alerted = false
	boss = null


func tick(w, dt: float) -> void:
	if w.time >= Rules.NIGHT and not w.boss_started:
		w.boss_started = true
		boss = w.spawn_beast(5, approach(w))
		w.note("暮山角王已现身   ·   躲开踏地与放射毒刺", 4.0)
	if not w.boss_started:
		if w.time + 12.0 >= next_wave and not alerted:
			alerted = true
			w.sound("night")
			w.note("%s面传来兽吼   ·   趁现在布置防线" % Rules.DIRECTIONS[side])
		if w.time >= next_wave:
			wave += 1
			next_wave += Rules.WAVE_PERIOD
			pending = 5 + wave
			cadence = 0.0
			var lead: Actors.Beast = w.spawn_beast([1, 2, 3, 4][(wave - 1) % 4], approach(w))
			lead.elite = true
			lead.hp *= 3.0
			lead.max_hp = lead.hp
			lead.damage *= 1.25
			lead.xp *= 3
			w.note("第 %d 波   ·   %s面精英携带代币与引萤石" % [wave, Rules.DIRECTIONS[side]], 3.0)
		if pending > 0:
			cadence -= dt
			if cadence <= 0:
				cadence += 0.34
				if w.beasts.size() < 180:
					w.spawn_beast(Rules.enemy_kind(w.time, rng), approach(w))
				pending -= 1
				if pending == 0:
					side = (side + rng.randi_range(2, 6)) % 8
					alerted = false
	w.spawn_cd -= dt
	if w.spawn_cd <= 0.0 and w.beasts.size() < 180:
		w.spawn_cd = Rules.spawn_period(w.time)
		w.spawn_beast(Rules.enemy_kind(w.time, w.spawning))
		if w.time > 78.0 and rng.randf() < 0.14 + 0.15 * minf(w.time / Rules.NIGHT, 1.0):
			w.spawn_beast(Rules.enemy_kind(w.time, w.spawning))


func approach(w) -> Vector2:
	# 玩家走到地图边缘时，兽潮仍从预报的营地方向入场。
	var camp: Vector2 = w.terrain.center(Rules.CAMP)
	for attempt in 22:
		var angle := side * PI / 4.0 + rng.randf_range(-0.32, 0.32)
		var p := camp + Vector2.UP.rotated(angle) * rng.randf_range(510, 810)
		if w.terrain.clear_body(p, 17.0) and p.distance_to(w.player) > 295:
			return p
	return w.spawn_point(true)


func stomp(w, beast: Actors.Beast, distance: float, dt: float) -> bool:
	if beast.kind != 5 or beast.charge != 0:
		return false
	if not beast.enraged and beast.hp <= beast.max_hp * 0.5:
		beast.enraged = true
		beast.speed *= 1.2
		beast.stomp_cd = 0.0
		w.note("角王狂怒   ·   踏地范围扩大，毒刺更密集")
		w.sound("night")
	beast.stomp_cd -= dt
	if beast.windup > 0.0:
		beast.windup -= dt
		if beast.windup <= 0.0:
			beast.windup = 0.0
			beast.stomp_cd = 5.0 if beast.enraged else 7.5
			var radius := stomp_radius(beast)
			w.mark("blast", beast.p, Vector2.ZERO, radius, 0.5, Color("#ff7046"))
			w.shake = 6.0
			w.sound("blast")
			if distance <= radius:
				w.hurt_player(beast.damage * 1.25)
			for d: Actors.Device in w.devices.values():
				if d.kind != 1 and beast.p.distance_to(w.terrain.center(d.cell)) <= radius:
					w.hurt_device(d, 32.0)
			var count := 15 if beast.enraged else 10
			for i in count:
				w.combat.shoot(w, Combat.SPIT, beast.p, Vector2.from_angle(i * TAU / count + w.time),
					177.0, beast.damage * 0.58, 540.0)
		return true
	if beast.stomp_cd <= 0 and distance < 315.0:
		beast.windup = 1.25
		return true
	return false


func stomp_radius(beast: Actors.Beast) -> float:
	return 164.0 if beast.enraged else 122.0
