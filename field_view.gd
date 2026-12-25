extends Node2D

const Rules = preload("res://rules.gd")
const Actors = preload("res://actors.gd")
const Combat = preload("res://combat.gd")
const Art = preload("res://glyphs.gd")
const Forest = preload("res://art/forest.gdshader")
const INK := Color("#152022")
const GOLD := Color("#ffc77b")
const MINT := Color("#8ce5cb")
const RED := Color("#ff532e")
const MAP_SIZE := Vector2(Rules.MAP * Rules.CELL)
const PROP_H := [129, 109, 122, 59, 57, 47]
const BEAST_H := [39, 38, 62, 38, 53, 120]
const DEVICE_H := [47, 24, 54, 53, 46, 45, 38, 46]

var world
var view: Rect2
var camp: Vector2
var mat := ShaderMaterial.new()
var face := SystemFont.new()
var clock := 0.0
var night := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "PingFang SC"])
	face.font_weight = 700
	camp = world.terrain.center(Rules.CAMP)
	mat.shader = Forest
	mat.set_shader_parameter("map_size", MAP_SIZE)
	mat.set_shader_parameter("camp", camp)
	var floor_plane := Sprite2D.new()
	floor_plane.material = mat
	floor_plane.centered = false
	floor_plane.z_index = -2
	floor_plane.texture = Art.GROUND
	floor_plane.region_enabled = true
	floor_plane.region_rect = Rect2(Vector2.ZERO, MAP_SIZE + Vector2(1600, 1000))
	floor_plane.position = Vector2(-800, -500)
	mat.set_shader_parameter("origin", floor_plane.position)
	add_child(floor_plane)


func _draw() -> void:
	clock = world.time
	night = smoothstep(60.0, 465.0, clock)
	view = Rect2(-position, get_viewport_rect().size).grow(150.0)
	mat.set_shader_parameter("hunter", world.player)
	mat.set_shader_parameter("night", night)
	mat.set_shader_parameter("wind", clock * .28)
	draw_grounds()
	draw_loot()
	for ember: Actors.Ember in world.embers:
		zone(ember.p, ember.radius, Color("#ff6b22"), 0.19 + sin(clock * 12.0) * .04)
		sparks(ember.p, ember.radius, 14)
	var objects: Array = []
	for cell: Vector2i in world.terrain.rocks:
		var p: Vector2 = world.terrain.center(cell)
		if view.has_point(p):
			objects.append([p.y, 0, cell])
	for d: Actors.Device in world.devices.values():
		var p: Vector2 = world.terrain.center(d.cell)
		if not view.has_point(p):
			continue
		if d.kind in [1, 6]:
			draw_device(d, p)
		else:
			if d.kind == 7:
				zone(p, Rules.BUILDS[7].radius, GOLD, 0.09)
				halo(p, 76, Color("#ff8e2288"))
			objects.append([p.y, 1, d])
	var terminal: Vector2 = world.terrain.center(Rules.TERMINAL)
	objects.append([terminal.y, 2, terminal])
	objects.append([world.player.y, 3, world.player])
	for b: Actors.Beast in world.beasts:
		if b.hp > 0.0 and view.has_point(b.p):
			draw_alert(b)
			objects.append([b.p.y, 4, b])
	objects.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for obj in objects:
		match obj[1]:
			0: draw_obstacle(obj[2])
			1: draw_device(obj[2], world.terrain.center(obj[2].cell))
			2: draw_shop(obj[2])
			3: draw_hunter(obj[2])
			4: draw_beast(obj[2])
	for b: Actors.Beast in world.beasts:
		if b.hp > 0.0 and (b.elite or b.kind == 5):
			beacon(b)
	for shot: Actors.Shot in world.shots:
		draw_projectile(shot)
	for effect: Actors.Mark in world.marks:
		draw_effect(effect)
	draw_construction()


func draw_grounds() -> void:
	# 冠层延伸至地图之外，边界内仍是可走的完整格子。
	for row in 2:
		for x in range(-2, 37):
			for y: float in [-32.0 - row * 82.0, MAP_SIZE.y + 78.0 + row * 73.0]:
				var p := Vector2(72 * x + 39 * row, y + 15 * sin(x * 3.35))
				if view.has_point(p):
					Art.prop(self, posmod(x * 13 + row, 3), p, 145 + 16 * sin(x), Color("#778884"))
		for x: float in [-38.0 - row * 60.0, MAP_SIZE.x + 41.0 + row * 63.0]:
			for y in range(0, 28):
				var p := Vector2(x + 16 * sin(y * 23.0), 71 * y + row * 41)
				if view.has_point(p):
					Art.prop(self, (y * 7 + row) % 3, p, 158 + sin(y * 11.0) * 17, Color("#778884"))
	# 木桩与挂旗标出可以通行的南侧入口。
	camp_details()
	for sign_x in [-1, 1]:
		var post := camp + Vector2(sign_x * 146, 143)
		draw_line(post + Vector2(0, 5), post + Vector2(0, -83), Color("#392719"), 6, true)
		draw_line(post, post + Vector2(0, -83), Color("#b7864b"), 2, true)
		var cloth := post + Vector2(0, -79)
		var wind := Vector2(-sign_x * (38 + sin(clock * 2.5) * 4), 4 * sin(clock * 3.1))
		draw_colored_polygon(PackedVector2Array([cloth, cloth + wind, cloth + wind + Vector2(9 * sign_x, 12),
				cloth + wind + Vector2(0, 25), cloth + Vector2(0, 22)]), Color("#9f3424"))
		Art.diamond(self, cloth + wind * .38 + Vector2(0, 11), 7, GOLD)
		Art.diamond(self, cloth + wind * .38 + Vector2(0, 11), 3, Color("#9f3424"))
		draw_line(post + Vector2(0, -78), post + Vector2(0, -90), Color("#3b2716"), 5.2)
		Art.diamond(self, post + Vector2(0, -89), 8, GOLD, .6)
		var light := post - Vector2(0, 39)
		halo(light, 55, Color("#ff96358c"))
		draw_circle(light, 8, Color("#572410"))
		draw_circle(light, 6 + sin(clock * 14.0), Color("#ff7d21"))
		Art.diamond(self, light - Vector2(0,3), 8, Color("#fff7ac"), .55)
		sparks(light, 7, 3)
	for i in 45:
		var p := Vector2(fposmod(i * 311 + clock * 11, 1280), fposmod(i * 233 - clock * 5, 720)) - position
		p.x += sin(i + clock * 1.3) * 8
		draw_circle(p, 1.4 + sin(i * 83.0), Color("#fce692", (0.25 + night * .23) * (1.0 + sin(clock + i))))


func camp_details() -> void:
	if not view.grow(260).has_point(camp):
		return
	# 浅色石阶和桩影是地表装饰，不占建造格。
	for i in 37:
		var p := camp + Vector2(sin(13.7 * i) * 53 + sin(i * .114) * 24, 98 + i * 7)
		var v := Vector2(8 + 3 * sin(i), .8 + sin(i + 1) * 3)
		var n := v.orthogonal() * .48
		var slab := PackedVector2Array([p-v-n*.6, p-n*1.1, p+v-n*.7, p+v*1.2+n*.8, p-v*.6+n])
		draw_colored_polygon(slab, Color("#58452f51"))
		draw_line(p-v-n*.6, p+v-n*.7, Color("#ebcd875e"), 1.7, true)
	var seal := camp + Vector2(0, -38)
	for radius in [70,77]:
		draw_arc(seal, radius, 0, TAU, 64, Color("#5726174b"), 2.3, true)
	for i in 12:
		var dir := Vector2.from_angle(i * PI / 6)
		var tangent := dir.orthogonal()
		var at := seal + dir * 68
		draw_polyline(PackedVector2Array([at - tangent * 12, at - dir * 9, at + tangent * 12]),
				Color("#5f301c56"), 2.4, true)
		Art.diamond(self, seal + dir * 74, 3.6, Color("#f2cb826e"))
	for cell: Vector2i in world.terrain.walls:
		var base: Vector2 = world.terrain.center(cell)
		draw_line(base + Vector2(0, 6), base + Vector2(18, 23), Color("#211f1745"), 32.0, true)


func draw_loot() -> void:
	for drop: Actors.Loot in world.loot:
		if not view.has_point(drop.p):
			continue
		var p := drop.p - Vector2(0, 6 + sin(clock * 4.6 + drop.p.x) * 2)
		var size := 6.0 if drop.xp <= 9 else 8.0
		var color := MINT if drop.xp <= 9 else Color("#79c4ff")
		if drop.coins > 0:
			color = GOLD
		if drop.magnet:
			color = Color("#ffc6ff")
			size = 11
			draw_arc(p, 14 + 3 * sin(clock * 5), 0, TAU, 24, color, 1.6, true)
		Art.shadow(self, drop.p + Vector2(0, 3), size)
		draw_circle(p, size * 1.52, Color(color, .21))
		Art.diamond(self, p, size + 1.5, INK, .72)
		Art.diamond(self, p, size, color, .72)
		Art.diamond(self, p - Vector2.ONE, size * .53, Color("#f6ffe3"), .55)


func draw_obstacle(cell: Vector2i) -> void:
	var p: Vector2 = world.terrain.center(cell)
	var kind: int = world.terrain.rocks[cell]
	var h: float = PROP_H[kind] * (1 + sin(cell.y * 6.7 + cell.x * 8.4) * .17)
	var tint := Color.WHITE.lerp(Color("#818fa4"), night * .64)
	if absf(p.x - world.player.x) < h * .52 and p.y > world.player.y and p.y - world.player.y < h:
		tint.a = .35
	Art.shadow(self, p, 25 + h * .11)
	Art.prop(self, kind, p + Vector2(0, 20), h, tint)


func draw_shop(p: Vector2) -> void:
	halo(p, 79 + 4 * sin(clock * 5), Color("#e99c3655"))
	Art.shadow(self, p + Vector2(0, 9), 36)
	var behind: bool = absf(world.player.x - p.x) < 49 and world.player.y > p.y - 61 and world.player.y < p.y
	Art.sprite(self, 18, p + Vector2(0, 18), 74, false, Color(Color.WHITE, .42 if behind else 1.0))
	sparks(p + Vector2(-28, -18), 9, 3)
	if world.mode == "play" and world.selected_build < 0:
		var tag := "E  交易" if world.near_terminal() else "交易终端"
		label(p + Vector2(0, 37), tag, 15, GOLD)


func draw_device(d: Actors.Device, p: Vector2) -> void:
	var kind := d.kind
	var h: float = DEVICE_H[kind]
	var offset := 20 if kind == 0 else 14
	Art.shadow(self, p + Vector2(0, 9), 22)
	var tint := Color.WHITE.lerp(Color("#9194ae"), night * .39)
	if kind == 0:
		var wear := sin(p.x * .43 + p.y * .14)
		h += 2.5 * wear
		tint *= Color.WHITE.darkened(.08 * (1.0 + wear))
	if kind == 1 and d.timer > 0.0:
		tint = Color("#aba9a2")
	if kind not in [1, 6] and absf(p.x - world.player.x) < 33 and p.y - world.player.y < h - 6 and p.y > world.player.y:
		tint.a = .45
	var jolt := .0
	if kind in [2, 3, 4, 5]:
		var rate: float = Rules.BUILDS[kind].period / (1.0 + .12 * d.tier)
		jolt = maxf(0, 1 - (rate - d.timer) * 6.0)
	Art.sprite(self, 10 + kind, p + Vector2(0, offset), h - jolt * 7, kind == 0 and d.cell.x > Rules.CAMP.x, tint)
	if kind == 1:
		if d.timer > 0:
			label(p + Vector2(0, -18), str(ceili(d.timer)), 14, GOLD)
		else:
			draw_circle(p - Vector2(0, 4), 3 + sin(clock * 7), GOLD)
	elif kind == 6 and d.rice_ready:
		Art.diamond(self, p + Vector2(0, -32), 13, INK)
		label(p + Vector2(0, -33), "米", 14, Color("#ddff94"))
	elif kind == 7:
		sparks(p, 18, 8)
	if d.hp < d.max_hp:
		bar(p - Vector2(0, h - offset + 5), 31, d.hp / d.max_hp, GOLD)
	for i in d.tier:
		Art.diamond(self, p + Vector2(i * 9 - 5, 14), 5, INK)
		Art.diamond(self, p + Vector2(i * 9 - 5, 14), 3.5, GOLD)


func draw_hunter(p: Vector2) -> void:
	var moving: bool = world.movement != Vector2.ZERO
	var stride := sin(clock * 18.0) if moving else 0.0
	var bounce := absf(stride) * 4.0 + sin(clock * 3.8)
	var recoil: float = sin(world.recoil / .22 * PI)
	var angle: float = stride * .06 + recoil * world.facing.x * .14
	if world.roll_timer > 0:
		angle += TAU * world.roll_timer / .23 * signf(world.roll_direction.x + .01)
	Art.shadow(self, p + Vector2(0, 8), 21)
	draw_set_transform(p + Vector2(0, 6), 0, Vector2(1, .55))
	draw_arc(Vector2.ZERO, 24, 0, TAU, 38, Color("#ffdb8d"), 2, true)
	draw_set_transform(Vector2.ZERO)
	var tint := Color.WHITE
	if world.invulnerable > 0:
		tint = Color(1.5, 1.35, 1.1, .78 + sin(clock * 35.0) * .2)
		draw_arc(p, 31, -PI, PI, 46, GOLD, 1.8, true)
	var feet := p + Vector2(0, 15 - bounce) + Vector2(world.facing) * recoil * 6
	if world.roll_timer > 0:
		feet += (Vector2.DOWN.rotated(angle) - Vector2.DOWN) * 25
	Art.sprite(self, world.hero, feet, 67 - 4.0 * recoil, world.facing.x < 0, tint, angle, 1.0 + .06 * recoil)
	var pin := p - Vector2(0, 66 + bounce)
	draw_colored_polygon(PackedVector2Array([pin + Vector2(-6, 0), pin + Vector2(6, 0), pin + Vector2(0, 8)]), GOLD)


func draw_alert(b: Actors.Beast) -> void:
	if b.charge > 0.0:
		var boss := b.kind == 5
		var end := b.p + b.aim * (312.0 if boss else 224.0)
		var r := b.radius + 15
		var progress := 1.0 - b.charge / (1.06 if boss else .83)
		draw_line(b.p, end, Color(RED, .19 + progress * .22), r * 2.0)
		var side := b.aim.orthogonal() * r
		for edge: Vector2 in [side, -side]:
			draw_line(b.p + edge, end + edge, RED, 2, true)
		draw_dashed_line(b.p, end, Color("#ffc790"), 2, 8)
		zone(end, r, RED, .19)
		zone(b.p, r + 7, RED, .15)
		draw_arc(b.p, r + 7, -PI/2, -PI/2 + TAU * progress, 48, GOLD, 5, true)
	if b.windup > 0:
		var radius: float = world.hunt.stomp_radius(b)
		zone(b.p, radius, RED, .23)
		draw_arc(b.p, radius * (1.0 - b.windup / 1.25), 0, TAU, 64, Color("#ffb886"), 4, true)


func draw_beast(b: Actors.Beast) -> void:
	var h: float = BEAST_H[b.kind] * (1.24 if b.elite else 1.0)
	var active := b.stun <= 0.0 and b.charge <= 0.0 and b.windup <= 0.0
	var walk := sin(clock * b.speed * .149 + b.p.x * .043) if active else 0.0
	var tint := Color.WHITE.lerp(Color("#ababcf"), night * .28)
	if b.charge > 0 or b.enraged:
		tint = Color(1.5, .7, .55)
	if b.stun > 0.0:
		tint = Color("#94e3e6")
	if b.flash > 0:
		tint = Color(1.9, 1.65, 1.42)
	Art.shadow(self, b.p + Vector2(0, b.radius * .32), b.radius * 1.22)
	if b.elite:
		draw_arc(b.p, b.radius + 9, 0, TAU, 28, Color("#ffb84a"), 2)
	if b.charge < 0:
		draw_line(b.p, b.p - b.aim * 48, Color(RED, .43), 24)
	var p := b.p + Vector2(0, b.radius * .8 - absf(walk) * 3)
	Art.sprite(self, 19 if b.kind == 5 else 5 + b.kind, p, h, b.facing.x < 0, tint,
		walk * .054 + b.flash * .8, 1.0 + .05 * walk)
	if b.hp < b.max_hp or b.elite or b.kind == 5:
		bar(p - Vector2(0, h + 6), h * .78, b.hp / b.max_hp, Color("#ff6947") if not b.elite else GOLD)
	if b.stun > 0 or b.elite:
		label(p - Vector2(0, h + 18), "缚" if b.stun > 0 else "精英", 13, MINT if b.stun > 0 else GOLD)


func beacon(b: Actors.Beast) -> void:
	var inner := Rect2(-position + Vector2(107, 129), get_viewport_rect().size - Vector2(214, 248))
	if inner.has_point(b.p):
		return
	var v := b.p - inner.get_center()
	var k := maxf(absf(2 * v.x / inner.size.x), absf(2 * v.y / inner.size.y))
	var p := inner.get_center() + v / k
	var dir := v.normalized()
	Art.diamond(self, p, 14, INK)
	Art.diamond(self, p, 11, RED)
	Art.diamond(self, p, 6, GOLD)
	draw_colored_polygon(PackedVector2Array([p + dir * 24, p + dir.rotated(.49) * 15, p + dir.rotated(-.49) * 15]), GOLD)
	label(p + Vector2(0, 24), "角王" if b.kind == 5 else "精英", 14, GOLD)


func draw_projectile(s: Actors.Shot) -> void:
	if s.kind == Combat.POT:
		var t := s.age / (s.age + maxf(s.remaining, .001))
		var p := s.p - Vector2(0, sin(t * PI) * 76)
		Art.shadow(self, s.p, 9)
		draw_arc(s.target, 11, 0, TAU, 18, GOLD, 1.6, true)
		draw_circle(p, 10, INK)
		draw_circle(p, 8, Color("#cc592a"))
		draw_circle(p - Vector2(1, 6), 4, GOLD)
		sparks(p, 7, 3)
	elif s.kind == Combat.SPIT:
		draw_line(s.p, s.p - s.velocity.normalized() * 23, Color("#ee502f96"), 8, true)
		draw_circle(s.p, 10, Color("#79211f"))
		draw_circle(s.p, 8, RED)
		draw_circle(s.p, 5, Color("#fff6ae"))
	else:
		var dir := s.velocity.normalized()
		var color := MINT if s.kind in [Combat.PIN, Combat.THORN] else GOLD
		draw_line(s.p - dir * 30, s.p, INK, 5, true)
		draw_line(s.p - dir * 24, s.p, color, 2.4, true)
		for side in [-1, 1]:
			draw_line(s.p, s.p - dir.rotated(.47 * side) * 9, color, 2, true)


func draw_effect(m: Actors.Mark) -> void:
	var fade := clampf(m.time / m.life, 0, 1)
	var t := 1.0 - fade
	var col := Color(m.color, fade)
	var p := m.p
	var r := m.radius
	match m.kind:
		"number":
			label(p - Vector2(0, 13 + 32 * t), m.label, 19 if m.label.ends_with("!") else 16,
				Color(m.color, minf(1, 2.5 * fade)))
		"swing":
			var angle := m.to.angle() + (t - .5) * .75
			for i in 5:
				draw_arc(p, r * (.55 + i * .1 + t * .08), angle - 1.52, angle + 1.52, 32,
					Color(m.color, fade * (.18 + .15 * i)), 2.8 if i == 4 else 8, true)
			draw_arc(p, r * (.95 + t * .08), angle - 1.32, angle + 1.32, 28, Color("#fff8e5", fade), 3, true)
		"line", "chain":
			var line := PackedVector2Array([p])
			if m.kind == "chain":
				for i in range(1, 7):
					line.append(p.lerp(m.to, i / 7.0) + p.direction_to(m.to).orthogonal() * 8 * sin(i * 13.7 + clock * 48))
			line.append(m.to)
			draw_polyline(line, Color(col, fade * .3), r * 3.1, true)
			draw_polyline(line, col, r, true)
			draw_polyline(line, Color("#fff5c3", fade), 1.3, true)
		"ring", "blast", "net":
			var radius := r * (1 - fade * fade * .9)
			draw_circle(p, radius, Color(m.color, fade * .17))
			draw_arc(p, radius, 0, TAU, 56, col, 1 + fade * 4, true)
			if m.kind == "blast":
				draw_arc(p, radius * .74, 0, TAU, 40, Color("#ffd599", fade), 6, true)
				for i in 13:
					var dir := Vector2.from_angle(TAU * i / 13)
					draw_line(p + dir * radius * .83, p + dir * radius * (1.12 + sin(i)*.12), col, 3.2, true)
			if m.kind == "net":
				for i in 5:
					var axis := Vector2.from_angle(PI * i / 5)
					draw_line(p + axis * radius, p - axis * radius, col, 1.7, true)
					draw_arc(p, radius * i * .2, 0, TAU, 10, col, 1.2, true)
		_:
			for i in 8:
				var shift := Vector2.from_angle(i * TAU / 8 + p.x) * r * (1.5 + .42 * sin(i))
				draw_line(p + shift * t * .6, p + shift * t, col, 1 + 3 * fade, true)


func draw_construction() -> void:
	if world.mode != "play":
		return
	var mouse := get_local_mouse_position()
	var cell: Vector2i = world.terrain.cell_at(mouse)
	var kind: int = world.selected_build
	var p: Vector2 = world.terrain.center(cell)
	var col := MINT
	if kind >= 0:
		var diff := Vector2.ONE * Rules.CELL
		for y in range(-8, 9):
			for x in range(-8, 9):
				var location: Vector2i = world.terrain.cell_at(world.player) + Vector2i(x, y)
				var center: Vector2 = world.terrain.center(location)
				if center.distance_to(world.player) < Rules.BUILD_REACH and world.terrain.inside(location):
					draw_rect(Rect2(center - diff/2, diff), Color("#fff3bd34"), false, 1)
		if world.build_error(kind, cell) != "":
			col = RED
		draw_rect(Rect2(p - diff/2, diff), Color(col, .31))
		draw_rect(Rect2(p - diff/2, diff), col, false, 2)
		Art.sprite(self, kind + 10, p + Vector2(0, 16), DEVICE_H[kind], false, Color(col, .83))
	else:
		var d: Actors.Device = world.devices.get(cell)
		if d == null or d.starter:
			return
		kind = d.kind
	var radius: float = Rules.BUILDS[kind].radius
	if radius > 0:
		zone(p, radius, col, .065)


func label(p: Vector2, content: String, size: int, color: Color) -> void:
	var at := (p + Vector2(-170, size * .38)).round()
	draw_string_outline(face, at, content, HORIZONTAL_ALIGNMENT_CENTER, 340, size, 5, Color(INK, color.a))
	draw_string(face, at, content, HORIZONTAL_ALIGNMENT_CENTER, 340, size, color)


func bar(p: Vector2, width: float, ratio: float, col: Color) -> void:
	var at := (p - Vector2(width * .5, 0)).round()
	draw_rect(Rect2(at - Vector2.ONE, Vector2(width + 2, 6)), INK)
	draw_rect(Rect2(at, Vector2(width * clampf(ratio, 0, 1), 4)), col)


func zone(p: Vector2, r: float, col: Color, opacity: float) -> void:
	draw_circle(p, r, Color(col, opacity))
	draw_arc(p, r, 0, TAU, 64, Color(col, .86), 1.8, true)


func sparks(p: Vector2, r: float, count: int) -> void:
	for i in count:
		var t := fposmod(i * .37 + clock * 1.13, 1.0)
		var loc := p + Vector2(sin(i * 37.2 + t) * r * .9, -r * t * 2.65)
		draw_circle(loc, (1.0 - t) * 3, Color(GOLD, 1.0 - t))


func halo(p: Vector2, r: float, col: Color) -> void:
	for i in range(1, 9):
		draw_circle(p, r * (i * .125), Color(col, col.a * .13))
