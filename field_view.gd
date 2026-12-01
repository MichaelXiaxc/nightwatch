extends Node2D

const Rules = preload("res://rules.gd")
const Actors = preload("res://actors.gd")
const Combat = preload("res://combat.gd")
const Glyphs = preload("res://glyphs.gd")
const SHADOW := Color(0.04, 0.075, 0.06, 0.43)
const IVORY := Color("#e8d9b4")
const GRASS := [Color("#394a35"), Color("#3d503a"), Color("#3c4c36"), Color("#3b4e38"), Color("#415039")]
const EARTH := [Color("#5b543a"), Color("#575239"), Color("#5c563e"), Color("#61583f"), Color("#5a533c")]
const INK := Color("#203127")
const MOSS := Color("#9ece99")

var world
var small_font: Font = ThemeDB.fallback_font


func _draw() -> void:
	if world == null:
		return
	var view := Rect2(-position, get_viewport_rect().size)
	draw_rect(view, Color("#172820"))
	draw_ground(view)
	draw_terminal()
	for ember: Actors.Ember in world.embers:
		draw_circle(ember.p, ember.radius, Color(0.95, 0.45, 0.27, 0.12))
		draw_arc(ember.p, ember.radius * 0.83, 0.0, TAU, 31, Color(0.98, 0.57, 0.37, 0.29), 1.1, true)
	for device: Actors.Device in world.devices.values():
		var point: Vector2 = world.terrain.center(device.cell)
		if view.grow(110.0).has_point(point):
			draw_device(point, device)
	for drop: Actors.Loot in world.loot:
		if view.grow(16.0).has_point(drop.p):
			draw_drop(drop)
	for beast: Actors.Beast in world.beasts:
		if beast.hp > 0.0 and view.grow(63.0).has_point(beast.p):
			draw_beast(beast)
	for shot: Actors.Shot in world.shots:
		if view.grow(32.0).has_point(shot.p):
			draw_shot(shot)
	draw_hunter()
	for mark: Actors.Mark in world.marks:
		draw_mark(mark)
	var dusk := clampf(world.time / Rules.NIGHT, 0.0, 1.0)
	draw_rect(view, Color(0.09, 0.13, 0.17, dusk * 0.21))
	if world.mode == "play" and world.selected_build >= 0:
		draw_placement(view)
	if world.mode == "play" and world.near_terminal():
		world_label(world.terrain.center(Rules.TERMINAL) + Vector2(0, 28), "E", IVORY)


func draw_ground(view: Rect2) -> void:
	var terrain = world.terrain
	var first: Vector2i = terrain.cell_at(view.position - Vector2.ONE * 55.0).clamp(Vector2i.ZERO, Rules.MAP - Vector2i.ONE)
	var last: Vector2i = terrain.cell_at(view.end + Vector2.ONE * 55.0).clamp(Vector2i.ZERO, Rules.MAP - Vector2i.ONE)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			var point: Vector2 = terrain.center(cell)
			var local := cell - Rules.CAMP
			var scramble := mix_cell(x, y)
			var camp_floor := absi(local.x) <= 3 and local.y >= -3 and local.y <= 3
			var path := absi(local.x + wrapi(local.y / 4, -1, 2)) <= 1 and local.y > 3
			var stony: bool = terrain.rocks.has(cell)
			var color: Color = EARTH[scramble % 5] if camp_floor or path else GRASS[scramble % 5]
			if y < 2 or y >= Rules.MAP.y - 2 or x < 2 or x >= Rules.MAP.x - 2:
				color = color.darkened(0.24)
			draw_rect(Rect2(point - Vector2.ONE * 21.0, Vector2.ONE * 42.0), color)
			var speck := point + Vector2((scramble >> 4) % 27 - 13, (scramble >> 8) % 25 - 12)
			if (scramble >> 2) % 4 != 0:
				draw_rect(Rect2(speck, Vector2(3.0, 2.0)), color.lightened(0.12))
				draw_rect(Rect2(speck + Vector2(7, 5), Vector2(2.0, 2.0)), color.darkened(0.13))
			if not camp_floor and not path and not stony:
				if scramble % 10 == 0:
					draw_tuft(speck, color.lightened(0.21), scramble % 3 == 0)
				elif scramble % 17 == 0:
					draw_circle(speck, 2.4, Color("#a59467"))
	for cell: Vector2i in terrain.rocks:
		if cell.x >= first.x and cell.x <= last.x and cell.y >= first.y and cell.y <= last.y:
			draw_rock(terrain.center(cell), terrain.rocks[cell], mix_cell(cell.x, cell.y))
	for i in range(12):
		var x: float = fposmod(float(i * 127) + world.ambience * (9.0 + i % 4), view.size.x + 20.0)
		var y: float = fposmod(float(i * 83) + sin(world.ambience * 0.56 + float(i)) * 21.0, view.size.y)
		var alpha := 0.20 + 0.17 * sin(world.ambience * 1.6 + float(i))
		draw_circle(view.position + Vector2(x, y), 1.2 + i % 3 * 0.5, Color(0.78, 0.83, 0.53, alpha))


func mix_cell(x: int, y: int) -> int:
	var mixed: int = ((x + 109) * 73856093) ^ ((y + 73) * 19349663) ^ (world.world_seed & 0xffff)
	return absi(mixed ^ (mixed >> 11))


func draw_tuft(point: Vector2, color: Color, flower: bool) -> void:
	Glyphs.line(self, point, point + Vector2(-5, -5), color, 1.3)
	Glyphs.line(self, point, point + Vector2(2, -8), color, 1.5)
	Glyphs.line(self, point, point + Vector2(6, -4), color.darkened(0.09), 1.5)
	if flower:
		draw_circle(point + Vector2(2, -8), 1.8, Color("#c6b271"))


func draw_rock(point: Vector2, kind: int, seed_value: int) -> void:
	draw_set_transform(point)
	draw_rect(Rect2(-17, 8, 34, 11), SHADOW)
	match kind:
		0:
			Glyphs.poly(self, [Vector2(-19,9),Vector2(-20,-1),Vector2(-10,-15),Vector2(4,-19),Vector2(15,-11),Vector2(19,5),Vector2(11,14),Vector2(-10,15)], Color("#687367"))
			Glyphs.poly(self, [Vector2(-20,-1),Vector2(-10,-15),Vector2(4,-19),Vector2(15,-11),Vector2(4,-5),Vector2(-10,0)], Color("#94967b"))
			Glyphs.poly(self, [Vector2(-10,0),Vector2(4,-5),Vector2(15,-11),Vector2(19,5),Vector2(11,14),Vector2(3,9)], Color("#536358"))
			draw_rect(Rect2(-13,-3,13,3),Color("#7d915f"))
		1:
			draw_rect(Rect2(-4,-9,8,24),Color("#785b40"))
			Glyphs.poly(self,[Vector2(-19,-1),Vector2(-12,-15),Vector2(-16,-19),Vector2(-6,-26),Vector2(3,-25),Vector2(10,-19),Vector2(14,-16),Vector2(19,-4),Vector2(15,6),Vector2(2,9),Vector2(-12,7)],Color("#263e30"))
			Glyphs.poly(self,[Vector2(-14,-13),Vector2(-6,-23),Vector2(2,-22),Vector2(11,-16),Vector2(15,-6),Vector2(4,-8),Vector2(-1,-4)],Color("#506947"))
			draw_rect(Rect2(-8,-12,9,3),Color("#667b4d"))
		2:
			Glyphs.poly(self,[Vector2(-20,5),Vector2(-18,-7),Vector2(-10,-5),Vector2(-7,-15),Vector2(2,-17),Vector2(10,-8),Vector2(17,-11),Vector2(20,1),Vector2(15,13),Vector2(-8,15)],Color("#3f6249"))
			Glyphs.poly(self,[Vector2(-18,-7),Vector2(-10,-5),Vector2(-7,-15),Vector2(2,-17),Vector2(10,-8),Vector2(2,-3),Vector2(-8,3)],Color("#72905c"))
			for x in [-11,4,12]:
				draw_circle(Vector2(x, (seed_value + x) % 7 - 4), 2.1, Color("#c3836f"))
	draw_set_transform(Vector2.ZERO)


func draw_terminal() -> void:
	var point: Vector2 = world.terrain.center(Rules.TERMINAL)
	draw_set_transform(point)
	draw_circle(Vector2.ZERO, 29.0, Color(0.83, 0.67, 0.37, 0.12))
	draw_arc(Vector2.ZERO, 28.0, 0, TAU, 24, Color("#9f8860"), 1.0, true)
	draw_rect(Rect2(-16, -6, 36, 23), SHADOW)
	Glyphs.poly(self, [Vector2(-18,12),Vector2(-16,-11),Vector2(-8,-20),Vector2(11,-19),Vector2(17,-10),Vector2(18,12)], Color("#b0a384"))
	draw_rect(Rect2(-15, 3, 30, 9), Color("#736c56"))
	draw_rect(Rect2(-12, -8, 24, 11),Color("#3b4735"))
	var pulse := 0.74 + sin(world.ambience * 3.1) * 0.16
	draw_circle(Vector2(0, -4), 4.5, Color(1.0, 0.78, 0.37, pulse))
	Glyphs.line(self, Vector2(-7,-13), Vector2(6,-13), Color("#e6cb92"), 2.0)
	draw_set_transform(Vector2.ZERO)


func draw_device(point: Vector2, device: Actors.Device) -> void:
	var color: Color = Rules.BUILDS[device.kind].color
	draw_set_transform(point)
	if device.kind == 0:
		draw_rect(Rect2(-21, -21, 42, 42), Color("#57513b"))
		draw_rect(Rect2(-21, 8, 42, 13), SHADOW)
		for i in range(4):
			var x := -19.0 + i * 10.0
			var y := -18.0 + (i % 2) * 3.0
			var wood := color.darkened(0.25 + 0.09 * (i % 2))
			Glyphs.poly(self,[Vector2(x,14),Vector2(x,y),Vector2(x+4,y-5),Vector2(x+8,y-1),Vector2(x+8,14)],wood)
			draw_rect(Rect2(x + 1, y, 2, 23), wood.lightened(0.20))
		draw_rect(Rect2(-20, 1, 40, 4), Color("#69513a"))
		draw_rect(Rect2(-20, 1, 40, 1), Color("#9b7850"))
	else:
		draw_circle(Vector2(0, 7), 19.0, SHADOW)
		if device.kind == 7:
			var flicker: float = (sin(world.ambience * 7.0) + 1.0) * 0.025
			draw_circle(Vector2.ZERO, 100.0, Color(0.92, 0.57, 0.28, 0.035 + flicker))
			draw_arc(Vector2.ZERO, 101.0, 0.0, TAU, 41, Color(0.96, 0.67, 0.37, 0.17), 1.0, true)
		elif device.kind == 1:
			var armed := device.timer <= 0.0
			draw_arc(Vector2.ZERO, 19, -PI / 2, -PI / 2 + TAU * (1.0 - device.timer / 5.0), 22,
				Color("#ffc194") if armed else Color("#a9af82"), 1.5, true)
			if not armed:
				color = color.darkened(0.38)
		else:
			draw_circle(Vector2.ZERO, 19.0, Color("#514938"))
			draw_arc(Vector2.ZERO, 18.5, 0.0, TAU, 20, color.darkened(0.5), 1.0, true)
		Glyphs.build_icon(self, device.kind, color)
		if device.rice_ready:
			draw_circle(Vector2(7,-10),8.0,Color(0.86,0.90,0.55,0.18))
			Glyphs.poly(self,[Vector2(3,-10),Vector2(7,-14),Vector2(11,-11),Vector2(8,-7)],Color("#eef0ad"))
	if device.hp > 0.0 and device.hp < device.max_hp:
		draw_rect(Rect2(-14,-27,28,3), INK)
		draw_rect(Rect2(-14,-27,28 * device.hp / device.max_hp,3), Color("#d5aa75"))
	draw_set_transform(Vector2.ZERO)


func draw_drop(drop: Actors.Loot) -> void:
	var point := drop.p + Vector2(0, -2.0 + sin(world.ambience * 4.5 + drop.p.x * 0.07) * 2.4)
	var tint := Color("#e7cd83") if drop.coins > 0 else Color("#8fdcaa")
	var size := 6.0 if drop.xp > 12 else 4.8
	draw_circle(point, size * 2.0, Color(tint, 0.12))
	Glyphs.poly(self, [point + Vector2(0,-size), point + Vector2(size * 0.8,0), point + Vector2(0,size), point + Vector2(-size * 0.8,0)], tint.darkened(0.13))
	Glyphs.line(self, point + Vector2(-size * 0.72,0), point + Vector2(0,-size), tint.lightened(0.38), 1.4)


func draw_hunter() -> void:
	var point: Vector2 = world.player
	var face: Vector2 = world.facing
	var tint: Color = Rules.HEROES[world.hero].color
	draw_circle(point, 24.0, Color(tint, 0.08))
	draw_arc(point, 19.0, 0.0, TAU, 30, Color(tint, 0.46), 1.0, true)
	var bob := sin(world.ambience * 17.0) * 1.8 if world.movement != Vector2.ZERO else 0.0
	draw_set_transform(point, face.angle() + PI * 0.5)
	draw_circle(Vector2(0,6),15.0,SHADOW)
	Glyphs.line(self,Vector2(-5,7),Vector2(-7,13+bob),Color("#473b31"),5.2)
	Glyphs.line(self,Vector2(5,7),Vector2(7,13-bob),Color("#473b31"),5.2)
	var cloth := Color("#fff0c9") if world.invulnerable > 0.1 and int(world.ambience * 22.0) % 2 == 0 else tint
	Glyphs.poly(self,[Vector2(-13,7),Vector2(-9,-8),Vector2(8,-9),Vector2(14,9),Vector2(6,16),Vector2(-5,13)],cloth.darkened(0.24))
	Glyphs.poly(self,[Vector2(-11,-3),Vector2(-8,-13),Vector2(0,-18),Vector2(8,-14),Vector2(11,-3),Vector2(8,4),Vector2(-7,3)],cloth)
	draw_rect(Rect2(-6,-11,12,6),Color("#443830"))
	draw_rect(Rect2(-4,-10,8,3),Color("#dbab83"))
	Glyphs.line(self,Vector2(11,9),Vector2(21,-7),IVORY,3.0)
	if world.hero == 0:
		Glyphs.poly(self,[Vector2(16,-10),Vector2(23,-13),Vector2(26,-7),Vector2(23,-3),Vector2(18,-5)],tint)
	elif world.hero == 1:
		Glyphs.line(self,Vector2(20,-5),Vector2(24,-19),tint,2.0)
	else:
		draw_circle(Vector2(20,-9),4.0,tint)
	draw_set_transform(Vector2.ZERO)


func draw_beast(beast: Actors.Beast) -> void:
	var point := beast.p
	var radius := beast.radius
	if beast.charge > 0.0:
		var red := Color("#ef8e71")
		var max_time := 1.06 if beast.kind == 5 else 0.83
		var progress := 1.0 - beast.charge / max_time
		var tip := point + beast.aim * (293.0 if beast.kind == 5 else 225.0)
		var width := beast.aim.orthogonal() * (26.0 if beast.kind == 5 else 17.0)
		Glyphs.poly(self, [point - width,point + width,tip + width,tip - width], Color(red, 0.14 + progress * 0.11))
		Glyphs.line(self, point, tip, Color(red, 0.46), 1.5)
		draw_circle(tip, 20.0, Color(red, 0.15))
		draw_arc(tip, 20.0, 0, TAU, 25, Color(red, 0.65), 1.7, true)
		draw_arc(point, radius + 12, 0, TAU, 30, Color(red, 0.63), 1.4, true)
		draw_arc(point, radius + 12, -PI / 2.0, -PI / 2.0 + progress * TAU, 28, red, 3.4, true)
	var color: Color = Rules.ENEMIES[beast.kind].color
	if beast.flash > 0.0:
		color = color.lightened(0.62)
	draw_circle(point + Vector2(1, 7), radius * 0.92, SHADOW)
	draw_set_transform(point, beast.facing.angle() + PI * 0.5, Vector2.ONE * radius / 15.0)
	for offset in [Vector2(-9,-4),Vector2(9,-4),Vector2(-7,9),Vector2(7,9)]:
		draw_circle(offset, 4.2, color.darkened(0.30))
	Glyphs.poly(self,[Vector2(-10,9),Vector2(-11,-6),Vector2(-6,-12),Vector2(6,-12),Vector2(11,-6),Vector2(10,8),Vector2(5,12),Vector2(-5,12)],color)
	Glyphs.poly(self,[Vector2(-7,-5),Vector2(-5,-14),Vector2(5,-14),Vector2(8,-5),Vector2(3,1),Vector2(-4,1)],color.lightened(0.13))
	if beast.kind in [0, 1]:
		draw_circle(Vector2(-7,-10),4.0,color.darkened(0.20))
		draw_circle(Vector2(7,-10),4.0,color.darkened(0.20))
		if beast.kind == 1:
			for y in [2,6,9]:
				Glyphs.line(self,Vector2(-6,y+2),Vector2(5,y),IVORY.darkened(0.18),1.4)
		else:
			Glyphs.line(self,Vector2(0,10),Vector2(4,18),color.darkened(0.09),2.1)
	elif beast.kind in [2, 5]:
		for x in [-1,1]:
			Glyphs.poly(self,[Vector2(x * 4,-9),Vector2(x * 13,-9),Vector2(x * 14,-19),Vector2(x * 8,-15)],IVORY.darkened(0.08))
		Glyphs.poly(self,[Vector2(0,-4),Vector2(7,3),Vector2(4,10),Vector2(-5,10),Vector2(-8,4)],color.darkened(0.30))
		Glyphs.line(self,Vector2(-4,1),Vector2(5,7),color.lightened(0.16),1.3)
	elif beast.kind == 3:
		draw_circle(Vector2(-8,1),5.0,Color("#7b9558"))
		draw_circle(Vector2(8,1),5.0,Color("#7b9558"))
		draw_rect(Rect2(-5,-15,10,3),Color("#d5d88b"))
	else:
		Glyphs.poly(self,[Vector2(-4,-1),Vector2(0,-7),Vector2(6,0),Vector2(5,9),Vector2(0,13),Vector2(-5,7)],color.darkened(0.38))
		Glyphs.line(self,Vector2(8,-9),Vector2(10,-16),IVORY,2)
		Glyphs.line(self,Vector2(-8,-9),Vector2(-10,-16),IVORY,2)
	draw_rect(Rect2(-5,-9,2,2),Color("#ffdf9c"))
	draw_rect(Rect2(3,-9,2,2),Color("#ffdf9c"))
	draw_set_transform(Vector2.ZERO)
	if beast.stun > 0.0:
		draw_arc(point, radius + 5.0, 0, TAU, 24, Color("#c1dca1"), 1.8, true)
	if beast.hp < beast.max_hp and beast.kind >= 2:
		var width := 33.0 if beast.kind < 5 else 66.0
		var start := point - Vector2(width * 0.5, radius + 10.0)
		draw_rect(Rect2(start, Vector2(width, 3)), INK)
		draw_rect(Rect2(start, Vector2(width * beast.hp / beast.max_hp, 3)), Color("#da9875"))


func draw_shot(shot: Actors.Shot) -> void:
	var point := shot.p
	match shot.kind:
		Combat.POT:
			draw_circle(point, 6.0, SHADOW)
			var progress := shot.age / (shot.age + shot.remaining)
			var air := point - Vector2(0, sin(progress * PI) * 31.0)
			draw_circle(air, 8.0, Color(0.92,0.52,0.27,0.23))
			draw_circle(air, 4.8, Color("#ed9b68"))
		Combat.SPIT:
			Glyphs.line(self, point - shot.velocity.normalized() * 13.0, point, Color("#779457"), 5.0)
			draw_circle(point, 5.2, Color("#d5d889"))
		_:
			var color := Color("#acd387") if shot.kind == Combat.THORN else IVORY
			Glyphs.line(self, point - shot.velocity.normalized() * 16.0, point, color, 2.8)
			draw_circle(point, 2.7, color.lightened(0.30))


func draw_mark(mark: Actors.Mark) -> void:
	var alpha := clampf(mark.time / mark.life, 0.0, 1.0)
	var color := Color(mark.color, alpha)
	var p := mark.p
	var r := mark.radius
	match mark.kind:
		"number":
			var size := 17 if mark.label.begins_with("−") else 14
			var spot := p - Vector2(mark.label.length() * 3.3, (1.0 - alpha) * 23.0)
			draw_string_outline(small_font, spot, mark.label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0.10,0.15,0.12,alpha))
			draw_string(small_font, spot, mark.label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		"ring", "blast":
			var spread := r * (0.30 + (1.0 - alpha) * 0.70)
			draw_circle(p, spread, Color(color, alpha * 0.17))
			draw_arc(p, spread, 0, TAU, 46, Color(color, alpha * 0.82), 2.8, true)
			if mark.kind == "blast":
				draw_arc(p, spread * 0.67, 0, TAU, 27, Color("#ecd5a1", alpha * 0.7), 2.0, true)
		"line":
			Glyphs.line(self,p,mark.to,color,r)
		"swing":
			var angle := mark.to.angle()
			var points := PackedVector2Array([p])
			for i in range(17):
				points.append(p + Vector2.from_angle(angle - 1.34 + i * 2.68 / 16.0) * r * (0.90 + 0.12 * (1.0 - alpha)))
			draw_colored_polygon(points, Color(color, 0.28 * alpha))
			draw_arc(p, r * (0.90 + 0.12 * (1.0 - alpha)), angle - 1.34, angle + 1.34, 21, color, 2.8, true)
		"chain":
			var offset := p.direction_to(mark.to).orthogonal() * (8.0 + 6.0 * sin(world.ambience * 45.0))
			var path := PackedVector2Array([p, p.lerp(mark.to, 0.27) + offset, p.lerp(mark.to, 0.56) - offset, p.lerp(mark.to, 0.73) + offset * 0.5, mark.to])
			draw_polyline(path, Color(color, alpha * 0.27), r + 5.0, true)
			draw_polyline(path, color, r, true)
		"net":
			draw_circle(p, r, Color(color, alpha * 0.08))
			draw_arc(p, r, 0, TAU, 35, color, 1.1, true)
			for i in range(-3,4):
				var length := sqrt(maxf(0.0, r * r - pow(i * r / 4.0, 2.0)))
				Glyphs.line(self, p + Vector2(i*r/4.0,-length), p + Vector2(i*r/4.0,length), Color(color, alpha * 0.49), 1.0)
				Glyphs.line(self, p + Vector2(-length,i*r/4.0), p + Vector2(length,i*r/4.0), Color(color, alpha * 0.49), 1.0)
		_:
			for i in range(6):
				var direction := Vector2.from_angle(i * TAU / 6.0 + p.x * 0.11)
				draw_circle(p + direction * r * (1.0 - alpha), maxf(0.5, 3.2 * alpha), color)


func world_label(point: Vector2, text: String, color: Color) -> void:
	draw_rect(Rect2(point - Vector2(12, 1),Vector2(24,20)),Color("#293a2d"))
	draw_rect(Rect2(point - Vector2(12, 1),Vector2(24,20)),Color("#a59169"),false)
	draw_string(small_font,point + Vector2(-4,14),text,HORIZONTAL_ALIGNMENT_LEFT,-1,13,color)


func draw_placement(view: Rect2) -> void:
	var terrain = world.terrain
	var cell: Vector2i = terrain.cell_at(get_local_mouse_position())
	var valid: bool = world.build_error(world.selected_build, cell).is_empty()
	var color := Color("#bce1af") if valid else Color("#f0947b")
	var center: Vector2 = terrain.center(cell)
	var bounds := Rect2(center - Vector2.ONE * 21.0, Vector2.ONE * 42.0)
	var a: Vector2i = terrain.cell_at(view.position)
	var b: Vector2i = terrain.cell_at(view.end) + Vector2i.ONE
	var grid := Color(0.71,0.79,0.58,0.18)
	for x in range(a.x,b.x):
		draw_line(Vector2(x * 42.0, view.position.y),Vector2(x * 42.0, view.end.y),grid)
	for y in range(a.y,b.y):
		draw_line(Vector2(view.position.x, y * 42.0),Vector2(view.end.x, y * 42.0),grid)
	draw_arc(world.player, Rules.BUILD_REACH, 0.0, TAU, 64, Color("#aebe9b",0.26), 1.4, true)
	draw_rect(bounds,Color(color,0.22))
	draw_rect(bounds,color,false,2.0)
	draw_set_transform(center)
	Glyphs.build_icon(self, world.selected_build, color)
	draw_set_transform(Vector2.ZERO)
	var reach: float = Rules.BUILDS[world.selected_build].radius
	if reach > 0.0:
		draw_arc(center, reach, 0.0, TAU, 46, Color(color,0.56), 1.1, true)
