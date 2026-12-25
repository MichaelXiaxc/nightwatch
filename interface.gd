extends "res://ink.gd"

var hero_buttons: Array[Button] = []
var title_enter: Button
var slots: Array[Button] = []
var shop_xp_buttons: Array[Button] = []
var shop_coin_buttons: Array[Button] = []
var selected := 0
var guide := false
var guide_selection := 0


func _draw() -> void:
	match world.mode:
		"title": draw_title()
		"play": draw_hud()
		"shop": draw_shop()
		"pause": draw_pause()
		"level": draw_level()
		"win", "loss": draw_result()
	if guide:
		draw_guide()


func refresh() -> void:
	queue_redraw()


func toggle_audio() -> void:
	world.soundbook.muted = not world.soundbook.muted
	AudioServer.set_bus_mute(0, world.soundbook.muted)
	if not world.soundbook.muted:
		world.sound("trade")


func toggle_screen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func choose(id: int) -> void:
	selected = posmod(id, 5)
	world.sound("trade")


func title_key(key: Key) -> void:
	if guide:
		if key in [KEY_H, KEY_ESCAPE, KEY_ENTER]:
			close_guide()
		return
	if key in [KEY_LEFT, KEY_A]:
		choose(selected - 1)
	elif key in [KEY_RIGHT, KEY_D]:
		choose(selected + 1)
	elif key >= KEY_1 and key <= KEY_5:
		choose(key - KEY_1)
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		world.start(selected)
	elif key == KEY_H:
		open_guide()


func show_title() -> void:
	clear_controls()
	guide = false
	selected = world.hero
	hero_buttons.clear()
	for i in 5:
		hero_buttons.append(action("hero%d" % i, Rect2(62 + i * 153, 454, 139, 195), choose.bind(i)))
	title_enter = action("enter", Rect2(905, 555, 307, 76), func(): world.start(selected))
	action("guide", Rect2(1041, 29, 113, 38), open_guide)
	action("mute", Rect2(1166, 29, 65, 38), toggle_audio)


func open_guide() -> void:
	guide_selection = selected
	guide = true
	clear_controls()
	action("back", Rect2(523, 582, 234, 54), close_guide)


func close_guide() -> void:
	guide = false
	if world.mode == "pause":
		show_pause()
	else:
		show_title()
		selected = guide_selection


# 四字题名用 6 倍字模逐色套印，阴影用整格台阶。
func wordmark() -> void:
	var start := Vector2(58, 171)
	for i in 4:
		var ch := "苔火守夜"[i]
		var p := start + Vector2(i * 108, 0)
		var face := Color("#ffebaf") if i != 1 else Color("#ffba4e")
		var side := Color("#c07a40") if i != 1 else Color("#d74a27")
		for offset: Vector2 in [Vector2(-5, 0), Vector2(0, -5), Vector2(9, 2), Vector2(0, 8), Vector2(8, 9)]:
			draw_string(PIXEL, p + offset, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, BLACK)
		for offset: Vector2 in [Vector2(3, 5), Vector2(0, 5), Vector2(3, 3)]:
			draw_string(PIXEL, p + offset, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, side)
		draw_string(PIXEL, p - Vector2(0, 1), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, Color("#fff7ce"))
		draw_string(PIXEL, p + Vector2(3, 0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, face)
		draw_string(PIXEL, p, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, face)
	frame(Rect2(506, 106, 30, 54), Color("#a33527"), Color("#ffac57"), 3)
	writing("苍", 506, 123, 16, PAPER, 30)
	writing("岭", 506, 143, 16, PAPER, 30)


func draw_title() -> void:
	draw_texture_rect(Art.LANDSCAPE, CANVAS, false)
	draw_texture_rect(shade, Rect2(0, 0, 780, 720), false, Color("#050e1db2"))
	draw_set_transform(Vector2(0,720), -PI/2)
	draw_texture_rect(shade, Rect2(0, 0, 232, 1280), false, Color("#050d19ed"))
	draw_set_transform(Vector2.ZERO)
	var t: float = world.ambience
	for i in 37:
		var age := fposmod(t * .23 + i * .167, 1.0)
		var p := Vector2(1045 + sin(i * 27.0) * 40 + age * 105, 475 - age * 212)
		p.x += sin(t + i) * 12
		draw_rect(Rect2(p.snapped(Vector2(3, 3)), Vector2(3, 3 if i % 2 else 6)), Color(GOLD, (1.0 - age) * .91))
	# 题签与落款
	Art.diamond(self, Vector2(75, 65), 12, GOLD, .77)
	Art.diamond(self, Vector2(75, 65), 7, BLACK, .65)
	Art.diamond(self, Vector2(75, 65), 3.4, GOLD, .56)
	writing("N I G H T W A T C H", 99, 64, 15, GOLD, -1, bold)
	line_mark(286, 65, 182, Color("#b88751"))
	wordmark()
	writing("守住八分钟的长夜，猎杀暮山角王。", 67, 225, 16, PAPER, -1, ink, 2)
	var role: Dictionary = Rules.HEROES[selected]
	var skill: Array = Rules.SKILLS[selected]
	var color: Color = role.color
	line_mark(68, 261, 418)
	writing(role.name, 65, 308, 32, PAPER, -1, ink, 3)
	writing(role.style, 218, 308, 16, color, -1, bold, 2)
	writing(" /  " + role.weapon, 317, 308, 16, DIM, -1, body, 3)
	writing(role.desc, 68, 355, 16, Color("#f3e6ce"), -1, body, 3)
	keycap("Q", 68, 404)
	writing(skill[0], 106, 404, 16, GOLD, -1, bold, 2)
	writing(skill[2], 154, 404, 16, PAPER, -1, body, 3)
	if guide:
		return
	for i in 5:
		var box := hero_buttons[i].get_rect()
		var on := i == selected
		var over := hot("hero%d" % i)
		var raised := 10.0 if on else (4.0 if over else 0.0)
		box.position.y -= raised
		draw_rect(box.grow(3), BLACK)
		var rect := box.grow(-3)
		rect.size.y -= 34.0
		Art.portrait(self, i, rect, Color.WHITE if on or over else Color("#d1d2d5"))
		var strip := Rect2(box.position.x + 2, box.end.y - 38, box.size.x - 4, 36)
		draw_rect(strip, Color("#9d391d") if on else Color("#132234"))
		writing(Rules.HEROES[i].name, box.position.x, strip.get_center().y, 19, PAPER if on else DIM, box.size.x, ink)
		draw_rect(box, GOLD if on or over else RULE, false, 3 if on else 2)
		var tag := box.position + Vector2(15, 16)
		Art.diamond(self, tag, 15.5, BLACK)
		writing(str(i+1), tag.x - 10, tag.y, 13, GOLD, 20, bold)
		if on:
			trim(box.grow(4), GOLD)
			Art.diamond(self, Vector2(box.get_center().x, box.end.y), 7, GOLD)
			var cursor := Vector2(box.get_center().x, box.position.y - 18 + 2 * (int(t * 3) % 2)).round()
			for row in 4:
				draw_rect(Rect2(cursor + Vector2(row * 3 - 11, row * 3), Vector2(22 - row * 6, 3)), GOLD)
	writing("选择猎人", 64, 681, 15, PAPER, -1, bold)
	writing("1 – 5   /   A  D   切换", 151, 681, 14, DIM)
	line_mark(364, 682, 443)
	if not guide:
		button_face("enter", "开始守夜", true, 34)
		writing("按 Enter 出发", 905, 664, 15, PAPER, 307)
		button_face("guide", "狩猎手册", false, 16)
		var p := Vector2(1197, 48)
		frame(buttons.mute.get_rect(), Color("#142330f5"), GOLD if hot("mute") else RULE)
		draw_rect(Rect2(p-Vector2(13,4), Vector2(8,8)), PAPER)
		for step in 4:
			draw_rect(Rect2(p + Vector2(-8 + step * 2, -4 - step * 2), Vector2(2,8 + step * 4)), PAPER)
		if world.soundbook.muted:
			draw_line(p + Vector2(4, -5), p + Vector2(13, 5), PAPER, 2, true)
			draw_line(p + Vector2(4, 5), p + Vector2(13, -5), PAPER, 2, true)
		else:
			for r in [6, 11]:
				draw_arc(p, r, -.77, .77, 12, PAPER, 2, false)


func draw_guide() -> void:
	backdrop()
	frame(Rect2(170, 65, 940, 593))
	trim(Rect2(182, 77, 916, 569), GOLD, 23)
	heading("狩猎手册", 130, 380)
	var rows := [
		["WASD", "移动", "武器自动瞄准。靠近萤石吸取经验，升级时从三项馈赠中选择。"],
		["空格", "翻滚", "短暂无敌。赤鬃獠锁定方向后，横向闪出红色冲撞带。"],
		["Q", "绝技", "亲手击杀使绝技冷却缩短 0.32 秒。三级可选流派，专精第五阶觉醒。"],
		["E", "交易", "在营地红帐前，用基建代币或当前经验采购。交易、升级时暂停时间。"],
		["1 – 8", "布防", "左键放置，右键取消。选址时减速。留出通道，诱敌经过火力密集区。"],
		["F / R", "工事", "指向设施，F 强化炮台或控场器械，R 拆除自建设施。拆除不返还材料。"],
		["Esc", "暂停", "查看属性和专精。M 切换声音，F11 全屏。第八分钟角王现身。"]]
	for i in rows.size():
		var y := 199 + i * 52
		keycap(rows[i][0], 221, y, 71)
		writing(rows[i][1], 312, y, 20, GOLD, -1, ink)
		writing(rows[i][2], 384, y, 16, PAPER)
	button_face("back", "返回", true, 22)


func show_run() -> void:
	clear_controls()
	guide = false
	slots.clear()
	for i in 8:
		slots.append(action("slot%d" % i, Rect2(360 + i * 71, 634, 65, 68), world.select_device.bind(i)))
	action("pause", Rect2(1208, 18, 52, 43), pause)
	action("skill", Rect2(20, 632, 139, 66), func(): world.combat.cast(world))
	action("roll", Rect2(168, 632, 150, 66), func(): world.begin_roll(world.movement))


func pause() -> void:
	world.mode = "pause"
	show_pause()


func show_pause() -> void:
	clear_controls()
	guide = false
	action("resume", Rect2(748, 211, 260, 61), world.resume)
	action("guide", Rect2(748, 285, 260, 53), open_guide)
	action("mute", Rect2(748, 350, 260, 53), toggle_audio)
	action("screen", Rect2(748, 415, 260, 53), toggle_screen)
	action("quit", Rect2(748, 480, 260, 53), world.title)


func show_result(_victory: bool) -> void:
	clear_controls()
	action("retry", Rect2(406, 536, 220, 60), world.start.bind(world.hero))
	action("quit", Rect2(653, 536, 220, 60), world.title)


func show_shop() -> void:
	clear_controls()
	shop_xp_buttons.clear()
	shop_coin_buttons.clear()
	for i in 8:
		var box := shop_box(i)
		shop_xp_buttons.append(action("xp%d" % i, Rect2(box.position + Vector2(102, 73), Vector2(134, 33)), world.buy.bind(i, true)))
		shop_coin_buttons.append(action("coin%d" % i, Rect2(box.position + Vector2(247, 73), Vector2(130, 33)), world.buy.bind(i, false)))
	action("back", Rect2(996, 618, 182, 54), world.resume)
	refresh_shop()


func refresh_shop() -> void:
	if shop_xp_buttons.is_empty():
		return
	for i in 8:
		shop_xp_buttons[i].disabled = world.xp < Rules.trade_price(i, world.level)
		shop_coin_buttons[i].disabled = world.coins < Rules.BUILDS[i].coin
	queue_redraw()


func shop_box(i: int) -> Rect2:
	return Rect2(98 + 552 * (i % 2), 121 + 122 * (i / 2), 532, 115)


func show_level() -> void:
	clear_controls()
	for i in 3:
		action("card%d" % i, Rect2(125 + i * 350, 176, 330, 353), world.pick_bonus.bind(i))
	action("reroll", Rect2(516, 590, 248, 55), world.reroll).disabled = world.rerolls == 0


func draw_hud() -> void:
	var role: Dictionary = Rules.HEROES[world.hero]
	for tag: Array in world.field.labels:
		var p: Vector2 = tag[0]
		writing(tag[1], p.x - 100, p.y, tag[2], tag[3], 200, bold, 2)
	# 暗角只覆盖画面边缘，不影响读条和角色。
	for i in 4:
		var corners := [Vector2.ZERO, Vector2(1280,0), Vector2(1280,720), Vector2(0,720)]
		draw_set_transform(corners[i], i * PI / 2.0)
		draw_texture_rect(shade, Rect2(0,0,145,1280), false, Color("#09131963"))
		if world.flash > 0 or world.hp / world.max_hp() < .25:
			var alpha := maxf(world.flash * 1.85, .15 + .09 * sin(world.ambience * 5.0) if world.hp < world.max_hp() * .25 else 0)
			draw_texture_rect(shade, Rect2(0,0,175,1280), false, Color(VERMILION, alpha))
	draw_set_transform(Vector2.ZERO)
	frame(Rect2(18, 16, 330, 103), Color("#101d2af6"))
	Art.portrait(self, world.hero, Rect2(27, 25, 76, 85))
	draw_rect(Rect2(27, 25, 76, 85), GOLD, false, 1.3)
	writing(role.name, 115, 38, 20, PAPER, -1, ink)
	writing("Lv. %02d" % world.level, 259, 37, 16, GOLD, 79, bold)
	meter(Rect2(115, 55, 218, 23), world.hp / world.max_hp(), Color("#b54128"))
	writing("%d  /  %d" % [ceili(world.hp), world.max_hp()], 115, 66, 14, PAPER, 218, bold, 3)
	var goal := Rules.xp_required(world.level)
	meter(Rect2(115, 83, 218, 20), float(world.xp) / goal, Color("#377e6c"))
	writing("经验    %d  /  %d" % [world.xp, goal], 115, 93, 13, PAPER, 218, bold, 3)
	draw_clock()
	frame(Rect2(951, 18, 247, 43))
	Art.diamond(self, Vector2(969,40), 7, GOLD)
	writing("代币 %d" % world.coins, 985, 39, 16, GOLD, -1, bold)
	writing("击杀 %d" % world.kills, 1090, 39, 16, PAPER, -1, bold)
	button_face("pause", "Ⅱ", false, 21)
	draw_radar()
	for i in 2:
		var id := "skill" if i == 0 else "roll"
		var rect: Rect2 = buttons[id].get_rect()
		var timer: float = world.skill_cd if i == 0 else world.roll_rest
		var total: float = Rules.SKILLS[world.hero][1] if i == 0 else 2.4
		var ready := timer <= 0.0
		var col := GOLD if i == 0 else MOSS
		frame(rect, Color("#101d2af5"), col if ready or hot(id) else RULE)
		keycap("Q" if i == 0 else "空格", rect.position.x + 12, 661, 29 if i == 0 else 47, col)
		var name_text: String = Rules.SKILLS[world.hero][0] if i == 0 else "翻滚"
		writing(name_text if ready else "%.1f 秒" % timer, rect.end.x - 91, 660, 21 if ready else 17, col, 84, ink if ready else body)
		meter(Rect2(rect.position.x + 10, 682, rect.size.x - 20, 7), 1.0 - timer / total, col)
	var hover := -1
	for i in 8:
		var slot := slots[i].get_rect()
		var over := hot("slot%d" % i)
		var on: bool = world.selected_build == i
		var available: bool = world.loadout[i] > 0
		if over:
			hover = i
		frame(slot, Color("#563120f5") if on else Color("#101b30f8"), GOLD if on or over else RULE)
		if on:
			trim(slot, GOLD, 11)
		Art.sprite(self, 10 + i, slot.get_center() + Vector2(0, 17), 29 if i == 1 else 43,
			false, Color.WHITE if available or over else Color("#aeb7bddc"))
		writing(str(i + 1), slot.position.x + 5, slot.position.y + 10, 13, GOLD if available else DIM, -1, bold, 3)
		if available:
			var tag := slot.end - Vector2(11, 12)
			Art.diamond(self, tag, 12, BLACK)
			writing(str(world.loadout[i]), tag.x - 10, tag.y, 14, PAPER, 20, bold)
		else:
			writing(Rules.BUILDS[i].short, slot.position.x, slot.end.y - 10, 12, DIM, slot.size.x, body, 2)
	frame(Rect2(951, 633, 310, 67), Color("#101d2af6"))
	var rank := Rules.craft_rank(world.invest)
	writing("工艺 %d 阶" % rank, 970, 652, 15, GOLD, -1, bold)
	writing("承载  %d / %d" % [world.load_used, world.construction_capacity()], 1075, 652, 15, PAPER)
	meter(Rect2(971, 669, 273, 13), float(world.load_used) / world.construction_capacity(), Color("#cf9d5b"))
	var device: Actors.Device = world.devices.get(world.pointer_cell())
	if hover >= 0 or world.selected_build >= 0:
		var kind: int = hover if hover >= 0 else world.selected_build
		var data: Dictionary = Rules.BUILDS[kind]
		var msg: String = data.desc
		if world.selected_build >= 0 and hover < 0:
			var err: String = world.build_error(kind, world.pointer_cell())
			msg = err if err else "左键部署   ·   右键取消   ·   时间流速 40%"
		tip("%s   /   承载 %d" % [data.name, data.load], msg)
	elif hot("skill"):
		tip("绝技   ·   冷却 %d 秒   ·   亲手击杀减少 0.32 秒" % Rules.SKILLS[world.hero][1], Rules.SKILLS[world.hero][3])
	elif device and not device.starter and device.kind != 1:
		var desc := "R 拆除   ·   不返还材料"
		if device.kind in [2, 3, 4, 5]:
			desc = ("F 强化  %d 代币   ·   威力 +24%%   攻速 +12%%" % (3 + 2 * device.tier) if device.tier < 2 else "已强化至满级") + "    /    R 拆除"
		tip("%s   ·   耐久 %d / %d" % [Rules.BUILDS[device.kind].name, ceili(device.hp), ceili(device.max_hp)], desc)
	elif world.hint_time > 0:
		banner(world.hint)
	elif world.time < 12.0:
		banner("WASD 移动    ·    Q 绝技    ·    空格翻滚    ·    E 营地交易    ·    Esc 暂停")
	elif world.near_terminal():
		banner("E  交易终端    ·    基建代币与当前经验均可换取设施")


func draw_clock() -> void:
	frame(Rect2(494, 15, 292, 83), Color("#101d2af6"))
	writing(clock_text(world.time), 505, 41, 29, PAPER, 125, bold)
	writing(Rules.PHASE_NAMES[Rules.phase(world.time)], 630, 41, 22, GOLD, 139, ink)
	var wave: String = Rules.DIRECTIONS[world.hunt.side]
	var remaining := ceili(world.hunt.next_wave - world.time)
	if world.boss_started:
		var chief: Actors.Beast = world.hunt.boss
		if chief:
			meter(Rect2(510, 65, 260, 19), chief.hp / chief.max_hp, Color("#c7492c"))
			writing("暮山角王   %d" % maxi(0, ceili(chief.hp)), 510, 74, 14, PAPER, 260, bold, 2)
	else:
		var msg := "下一波   %s面    ·    %d 秒" % [wave, remaining]
		if world.hunt.pending > 0:
			msg = "第 %d 波    ·    %s面来袭" % [world.hunt.wave, wave]
		elif world.hunt.wave >= 7:
			msg = "角王   %s面    ·    %d 秒" % [wave, remaining]
		writing(msg, 498, 75, 15, EMBER if world.hunt.alerted else DIM, 284, bold)


func draw_radar() -> void:
	var rect := Rect2(1071, 72, 189, 142)
	frame(rect, Color("#0c1826e6"), Color(RULE, .85))
	var map := rect.grow(-9)
	var scale_map := map.size / Vector2(Rules.MAP * Rules.CELL)
	var center: Vector2 = map.get_center()
	var point: Vector2 = map.position + world.player * scale_map
	for cell: Vector2i in world.terrain.rocks:
		draw_circle(map.position + world.terrain.center(cell) * scale_map, 1.5, Color("#70795b94"))
	for d: Actors.Device in world.devices.values():
		var anchor: Vector2 = map.position + world.terrain.center(d.cell) * scale_map
		draw_rect(Rect2(anchor - Vector2.ONE, Vector2(2,2)), GOLD if d.kind == 0 else MOSS)
	Art.diamond(self, center, 4, GOLD)
	if not world.boss_started:
		var dir := Vector2.UP.rotated(world.hunt.side * PI / 4)
		draw_line(center + dir * 28, center + dir * 46, Color("#ff8858a6"), 2.0, true)
		Art.diamond(self, center + dir * 46, 5, EMBER)
	for b: Actors.Beast in world.beasts:
		var at := map.position + b.p * scale_map
		if b.elite or b.kind == 5:
			Art.diamond(self, at, 5 if b.elite else 8, EMBER)
		else:
			draw_rect(Rect2(at.round() - Vector2.ONE, Vector2(3, 3)), Color("#ff6645"))
	Art.diamond(self, point, 5, Color.WHITE)
	Art.diamond(self, point, 2, MOSS)


func tip(title: String, desc: String) -> void:
	var y := 109 if world.cursor.y > 514 and world.cursor.y < 626 else 545
	frame(Rect2(311, y, 658, 75), Color("#0d1b2af6"))
	writing(title, 311, y + 20, 18, GOLD, 658, bold)
	writing(desc, 311, y + 51, 16, PAPER, 658)


func banner(msg: String) -> void:
	var length := body.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 48
	frame(Rect2(640 - length * .5, 578, length, 36), Color("#081416e4"), Color("#987747b0"))
	writing(msg, 0, 596, 16, PAPER, 1280)


func draw_shop() -> void:
	backdrop()
	frame(Rect2(69, 36, 1142, 657), Color("#0c192afc"))
	trim(Rect2(82, 49, 1116, 631), GOLD, 24)
	Art.sprite(self, 18, Vector2(147, 112), 61)
	writing("熏木终端", 198, 80, 34, PAPER, -1, ink)
	writing("选择一种货币兑换，购买后放入背囊", 397, 82, 16, DIM)
	writing("经验   %d" % world.xp, 805, 81, 19, MOSS, 181, bold)
	writing("代币   %d" % world.coins, 997, 81, 19, GOLD, 168, bold)
	for i in 8:
		var box := shop_box(i)
		var p := box.position
		var data: Dictionary = Rules.BUILDS[i]
		frame(box, Color("#182938"), Color("#655c44"))
		Art.sprite(self, 10 + i, p + Vector2(51, 86 if i != 1 else 76), 68 if i != 1 else 43)
		writing(data.name, p.x + 102, p.y + 23, 19, GOLD, -1, ink)
		writing("承载 %d     背囊 × %d" % [data.load, world.loadout[i]], p.x + 307, p.y + 23, 14, DIM)
		writing(data.desc, p.x + 102, p.y + 52, 14, DIM)
		button_face("xp%d" % i, "%d 经验" % Rules.trade_price(i, world.level), false, 15, MOSS)
		button_face("coin%d" % i, "%d 代币" % data.coin, false, 15, GOLD)
		if hot("xp%d" % i) or hot("coin%d" % i):
			writing("兑换 +1", p.x + 414, p.y + 89, 15, GOLD)
	var rank := Rules.craft_rank(world.invest)
	var next := "工艺已满" if rank == 3 else "累计营造 %d / %d" % [world.invest, Rules.CRAFT_STEPS[rank]]
	writing("营造工艺  %d 阶     ·     %s     ·     炮台威力 +%d%%     ·     承载  %d / %d" %
			[rank, next, roundi((world.construction_multiplier() - 1) * 100), world.load_used, world.construction_capacity()], 111, 631, 16, GOLD)
	writing("经验价从 7 级起提高，代币价固定。部署累计营造，升阶增加承载、火力与新设施耐久。", 111, 661, 15, DIM)
	button_face("back", "返回  E", true, 20)


func draw_level() -> void:
	backdrop()
	heading("林间馈赠", 82, 427)
	writing("等级  %d     ·     从三项馈赠中选择一项" % world.level, 0, 134, 18, GOLD, 1280)
	for i in 3:
		var card: Dictionary = world.choices[i]
		var id := "card%d" % i
		var area: Rect2 = buttons[id].get_rect()
		if hot(id):
			area.position.y -= 6
		var x := area.position.x
		var y := area.position.y
		var col: Color = Rules.RARITY_COLORS[card.grade]
		frame(area, Color("#142539fc") if not hot(id) else Color("#204342fc"), col, 12)
		trim(area.grow(-9), Color(col, .81))
		writing(Rules.RARITIES[card.grade], x, y + 34, 17, col, 330, bold)
		for k in 5:
			Art.diamond(self, Vector2(x + 133 + 16 * k, y + 60), 5, col if k <= card.grade else Color("#45524d"))
		var center := Vector2(x + 165, y + 126)
		Art.diamond(self, center, 55, Color(col, .28))
		Art.diamond(self, center, 51, Color("#172d2c"))
		var group := "猎人专精"
		if card.type == "branch":
			Art.sprite(self, world.hero, center + Vector2(0, 35), 73)
		else:
			group = "通用特性" if card.type == "trait" else "基础属性"
			writing(card.name.left(1), x, center.y, 48, col, 330, ink)
		writing(card.name, x, y + 201, 32, PAPER, 330, ink)
		lines(card.desc, Rect2(x + 19, y + 237, 292, 75), 16, DIM, 22, true)
		keycap(str(i + 1), x + 108, y + 321, 27, col)
		writing(group, x + 147, y + 321, 16, col)
	var info := "每次升级恢复 20% 最大生命    ·    等级越高，稀有馈赠越常见"
	if world.level >= 3 and world.branch < 0:
		info = "选择一条武器路线，或先强化属性。专精升至第五阶时觉醒。"
	writing(info, 0, 562, 16, PAPER, 1280)
	button_face("reroll", "R   重掷   × %d" % world.rerolls)


func draw_pause() -> void:
	backdrop()
	frame(Rect2(205, 62, 870, 602))
	trim(Rect2(218, 75, 844, 576), GOLD)
	heading("守夜暂歇", 128, 348)
	var data: Dictionary = Rules.HEROES[world.hero]
	var spec: String = data.branches[world.branch][0] + "  " + str(world.branch_steps) + " 阶" if world.branch >= 0 else "尚未选择专精"
	writing("%s    Lv.%d    ·    %s" % [data.name, world.level, spec], 267, 198, 21, GOLD, -1, ink)
	line_mark(269, 227, 421)
	var stats := [
		["攻击", "%.1f" % world.power()], ["生命上限", "%d" % world.max_hp()],
		["攻击间隔", "%.2f 秒" % (data.period / world.mult("haste"))], ["移动速度", "%d" % (data.pace * world.mult("speed"))],
		["暴击率", "%.1f%%" % (5.0 + 100.0 * world.bonus("crit"))], ["暴击伤害", "%.1f%%" % (155 + 100 * world.bonus("crit_damage"))],
		["攻击范围", "%d" % world.attack_range()], ["拾取范围", "%d" % (76 * world.mult("pickup"))],
		["护甲", "%.1f" % (data.get("armor", 0) + world.bonus("armor"))], ["防御", "%.1f" % world.bonus("defense")],
		["生命恢复", "%.2f / 秒" % (0.5 + 0.035 * (world.level - 1) + world.bonus("regen"))], ["生命窃取", "%.1f%%" % (100 * world.bonus("leech"))],
		["最终增伤", "%.1f%%" % (100 * world.bonus("amp"))], ["最终免伤", "%.1f%%" % (100 * world.bonus("resist"))]]
	for i in stats.size():
		var x := 267 + 224 * (i % 2)
		var y := 263 + (i / 2) * 40
		writing(stats[i][0], x, y, 16, DIM)
		writing(stats[i][1], x + 94, y, 16, PAPER, -1, bold)
	line_mark(269, 539, 421)
	var traits := PackedStringArray()
	for entry in Rules.TRAITS:
		if world.perks.has(entry[0]):
			traits.append(entry[1])
	writing("特性   " + ("  ·  ".join(traits) if not traits.is_empty() else "尚未习得"), 269, 570, 14, MOSS)
	writing("本局种子   %s        守夜时间   %s" % [world.world_seed, clock_text(world.time)], 269, 612, 15, DIM)
	if not guide:
		button_face("resume", "继续守夜", true, 25)
		button_face("guide", "狩猎手册")
		button_face("mute", "开启声音   M" if world.soundbook.muted else "关闭声音   M")
		button_face("screen", "切换全屏   F11")
		button_face("quit", "结束本局并返回")


func draw_result() -> void:
	var won: bool = world.mode == "win"
	backdrop()
	frame(Rect2(305, 84, 670, 556))
	trim(Rect2(317, 96, 646, 532), GOLD)
	heading("曙光入林" if won else "营火熄灭", 160, 270)
	writing("角王伏诛，你守住了这片山林。" if won else "带上这次狩猎的经验，重返苍岭。", 0, 215, 18, GOLD, 1280)
	Art.portrait(self, world.hero, Rect2(391, 265, 159, 215))
	draw_rect(Rect2(391, 265, 159, 215), RULE, false, 2)
	var results := [["猎人", "%s   Lv.%d" % [Rules.HEROES[world.hero].name, world.level]],
		["守夜时长", clock_text(world.time)], ["总击杀", world.kills], ["设施击杀", world.device_kills],
		["部署数量", world.deployed], ["消耗经验", world.xp_spent]]
	for i in results.size():
		writing(results[i][0], 598, 278 + i * 37, 17, DIM)
		writing(str(results[i][1]), 725, 278 + i * 37, 18, PAPER, -1, bold)
	button_face("retry", "再次出发", true, 24)
	button_face("quit", "更换猎人", false, 23)
