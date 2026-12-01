extends CanvasLayer

const Rules = preload("res://rules.gd")
const Actors = preload("res://actors.gd")
const Glyphs = preload("res://glyphs.gd")
const PAPER := Color("#f2e5c9")
const MUTED := Color("#b7b9a3")
const SAGE := Color("#bcce9f")
const GOLD := Color("#e1bc7f")
const BORDER := Color("#65735a")
const PANEL := Color("#26382f")
const DEEP := Color("#182820")
const HOT := Color("#e39a81")


class Badge extends Control:
	var kind := 0
	var tint := Color.WHITE
	var construction := false
	var scale_icon := 1.0

	func _draw() -> void:
		var midpoint := size * 0.5
		draw_circle(midpoint, minf(size.x, size.y) * 0.43, Color(tint,0.09))
		draw_arc(midpoint, minf(size.x,size.y) * 0.42, 0, TAU, 32, Color(tint,0.24), 1.0, true)
		draw_set_transform(midpoint, 0.0, Vector2.ONE * scale_icon)
		Glyphs.icon(self, kind, tint, construction)


class Compass extends Control:
	var heading := Vector2.UP

	func _draw() -> void:
		var center := size * 0.5
		var ortho := heading.orthogonal()
		draw_circle(center, 12.0, Color("#1c2d24"))
		draw_arc(center, 12.0, 0.0, TAU, 22, Color("#73876b"), 1.0, true)
		Glyphs.poly(self, [center + heading * 8.5, center - heading * 4.5 + ortho * 4.0,
			center - heading, center - heading * 4.5 - ortho * 4.0], Color("#e3c393"))


class TitleArtwork extends Control:
	var tint := Color("#d6a86e")

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#344638"))
		draw_circle(Vector2(349, 53), 34, Color("#a78f59"))
		draw_circle(Vector2(349, 53), 44, Color("#b59c6d",0.12))
		Glyphs.poly(self,[Vector2(0,108),Vector2(70,50),Vector2(115,80),Vector2(179,38),Vector2(277,96),Vector2(337,78),Vector2(446,108),Vector2(516,86),Vector2(516,147),Vector2(0,147)],Color("#4f614b"))
		Glyphs.poly(self,[Vector2(0,128),Vector2(109,83),Vector2(166,105),Vector2(224,87),Vector2(276,111),Vector2(326,103),Vector2(425,91),Vector2(516,122),Vector2(516,147),Vector2(0,147)],Color("#425743"))
		for i in range(21):
			var x := float(i * 25 + (i * 11) % 17)
			var y := float(111 + (i * 31) % 20)
			var h := float(15 + (i * 43) % 40)
			var w := h * 0.31
			Glyphs.poly(self,[Vector2(x,y-h),Vector2(x+w*0.76,y-h*0.48),Vector2(x+w*0.5,y-h*0.43),Vector2(x+w,y),Vector2(x-w,y),Vector2(x-w*0.52,y-h*0.44),Vector2(x-w*0.80,y-h*0.48)],Color("#2e4337"))
		Glyphs.poly(self,[Vector2(0,130),Vector2(116,126),Vector2(172,137),Vector2(256,127),Vector2(362,136),Vector2(442,128),Vector2(516,132),Vector2(516,147),Vector2(0,147)],Color("#263a2e"))
		for i in range(12):
			var p := Vector2(32 + i * 39, 22 + i * 19 % 86)
			draw_circle(p, 1.0 + i % 2 * 0.6, Color(tint,0.43))
		draw_circle(Vector2(254,112),17.0,Color(tint,0.15))
		draw_set_transform(Vector2(254,112),0.0,Vector2.ONE * 0.7)
		Glyphs.build_icon(self,7,tint)


var world
var root: Control
var content: Control
var font: SystemFont
var screen := ""
var focus_hero := 0
var hero_buttons: Array[Button] = []
var title_copy: Label
var title_paths: Label
var title_enter: Button
var title_glyph: Badge
var artwork: TitleArtwork
var hud_time: Label
var hud_phase: Label
var hud_wallet: Label
var hud_roll: Label
var hud_hp: Label
var hud_xp: Label
var hud_branch: Label
var hud_camp: Label
var hud_craft: Label
var compass: Compass
var health_bar: ProgressBar
var xp_bar: ProgressBar
var boss_bar: ProgressBar
var boss_name: Label
var action: Label
var toast: Label
var announcer: Label
var slots: Array[Button] = []
var quantities: Array[Label] = []
var shop_wallet: Label
var shop_xp_buttons: Array[Button] = []
var shop_coin_buttons: Array[Button] = []
var shop_counts: Array[Label] = []


func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","PingFang SC","Noto Sans CJK SC","WenQuanYi Micro Hei","Arial"])
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)


func panel_style(background: Color, edge: Color, radius: int = 9, width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = edge
	style.set_corner_radius_all(radius)
	style.set_border_width_all(width)
	style.anti_aliasing = true
	style.content_margin_left = 9.0
	style.content_margin_right = 9.0
	return style


func set_at(node: Control, rect: Rect2, parent: Control) -> void:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size


func new_layer(next_screen: String, shaded: bool = false) -> void:
	if is_instance_valid(content):
		root.remove_child(content)
		content.queue_free()
	screen = next_screen
	content = Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if shaded:
		var shade := ColorRect.new()
		shade.color = Color(0.045, 0.084, 0.062, 0.84)
		shade.mouse_filter = Control.MOUSE_FILTER_STOP
		content.add_child(shade)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func box(parent: Control, rect: Rect2, background: Color = PANEL, edge: Color = BORDER,
		radius: int = 9, interactive: bool = false) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",panel_style(background,edge,radius))
	set_at(panel,rect,parent)
	return panel


func label(parent: Control, rect: Rect2, value: String, font_size: int = 18, color: Color = PAPER,
		alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, wrapped: bool = false) -> Label:
	var item := Label.new()
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.text = value
	item.horizontal_alignment = alignment
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.add_theme_font_override("font",font)
	item.add_theme_font_size_override("font_size",font_size)
	item.add_theme_color_override("font_color",color)
	if wrapped:
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	set_at(item,rect,parent)
	return item


func styled_button(parent: Control, rect: Rect2, value: String, callback: Callable,
		highlight: Color = SAGE, font_size: int = 17) -> Button:
	var button := Button.new()
	button.text = value
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font",font)
	button.add_theme_font_size_override("font_size",font_size)
	for state in ["normal","hover","pressed"]:
		button.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color",PAPER)
	button.add_theme_color_override("font_disabled_color",MUTED.darkened(0.23))
	button.add_theme_stylebox_override("normal", panel_style(Color("#304338"),Color("#67775c")))
	button.add_theme_stylebox_override("hover", panel_style(Color("#3d5444"),highlight))
	button.add_theme_stylebox_override("pressed", panel_style(Color("#425744"),highlight,9,2))
	button.add_theme_stylebox_override("disabled", panel_style(Color("#25382e"),Color("#445749")))
	set_at(button,rect,parent)
	button.pressed.connect(callback)
	return button


func badge(parent: Control, rect: Rect2, kind: int, tint: Color, construction: bool, icon_scale: float) -> Badge:
	var icon := Badge.new()
	icon.kind = kind
	icon.tint = tint
	icon.construction = construction
	icon.scale_icon = icon_scale
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_at(icon,rect,parent)
	return icon


func bar(parent: Control, rect: Rect2, tint: Color) -> ProgressBar:
	var progress := ProgressBar.new()
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.show_percentage = false
	progress.add_theme_stylebox_override("background",panel_style(Color("#14251d"),Color("#4e6351"),4,1))
	progress.add_theme_stylebox_override("fill",panel_style(tint,tint,4,0))
	set_at(progress,rect,parent)
	return progress


func show_title() -> void:
	new_layer("title", true)
	var left := box(content, Rect2(43,35,551,650), Color("#23382e"))
	label(left,Rect2(21,17,509,29),"暮山林地  /  守夜营地",15,GOLD)
	label(left,Rect2(19,44,509,79),"苔火守夜",60,PAPER)
	label(left,Rect2(23,129,502,41),"暮色落下，兽群循着营火而来。",22,SAGE)
	artwork = TitleArtwork.new()
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_at(artwork,Rect2(17,186,516,147),left)
	var detail := box(left,Rect2(17,346,516,189),Color("#1e2e26"),Color("#4b6250"))
	title_glyph = badge(detail,Rect2(10,8,70,66),0,GOLD,false,1.07)
	title_copy = label(detail,Rect2(86,9,412,72),"",16,PAPER,HORIZONTAL_ALIGNMENT_LEFT,true)
	title_paths = label(detail,Rect2(18,83,480,95),"",15,SAGE,HORIZONTAL_ALIGNMENT_LEFT,true)
	title_enter = styled_button(left,Rect2(17,550,516,47),"",func() -> void: world.start(focus_hero),GOLD,19)
	label(left,Rect2(17,605,516,25),"WASD 移动   ·   空格闪避   ·   自动攻击   ·   E 交易",14,MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	var right := box(content,Rect2(615,35,622,650), Color("#23382e"))
	label(right,Rect2(24,14,566,46),"选择守夜人",28,PAPER)
	label(right,Rect2(24,62,566,28),"守至第八分钟，击败暮山角王。",16,SAGE)
	hero_buttons.clear()
	for i in Rules.HEROES.size():
		var data: Dictionary = Rules.HEROES[i]
		var selector := styled_button(right,Rect2(24,104+i*99,574,85),"",choose_hero.bind(i),data.color)
		badge(selector,Rect2(11,8,69,68),i,data.color,false,0.95)
		label(selector,Rect2(93,8,445,33),data.name,22,PAPER)
		label(selector,Rect2(94,43,433,25),"%s  /  %s" % [data.style,data.weapon],15,data.color)
		hero_buttons.append(selector)
	choose_hero(focus_hero)


func choose_hero(role: int) -> void:
	focus_hero = role
	var data: Dictionary = Rules.HEROES[role]
	title_copy.text = "%s\n%s" % [data.weapon, data.desc]
	title_paths.text = "%s  ·  %s\n%s  ·  %s" % [data.branches[0][0], data.branches[0][1], data.branches[1][0], data.branches[1][1]]
	title_enter.text = "以%s入夜   ›" % data.name
	title_glyph.kind = role
	title_glyph.tint = data.color
	title_glyph.queue_redraw()
	artwork.tint = data.color
	artwork.queue_redraw()
	for i in hero_buttons.size():
		var active := i == role
		hero_buttons[i].add_theme_stylebox_override("normal", panel_style(Color("#3a5140") if active else Color("#2b4034"),
			data.color if active else Color("#536a55"),9,2 if active else 1))


func show_run() -> void:
	if screen == "play":
		refresh()
		return
	new_layer("play")
	var left := box(content, Rect2(20,17,329,107), Color("#21332a",0.96))
	hud_hp = label(left,Rect2(13,5,302,24),"",15,PAPER)
	health_bar = bar(left,Rect2(13,33,301,8),Color("#d88171"))
	hud_xp = label(left,Rect2(13,45,302,22),"",14,SAGE)
	xp_bar = bar(left,Rect2(13,72,301,7),Color("#a5c99a"))
	hud_branch = label(left,Rect2(13,82,302,19),"",12,MUTED)
	var middle := box(content,Rect2(504,17,272,83), Color("#21332a",0.96))
	hud_time = label(middle,Rect2(8,4,256,39),"",29,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	hud_phase = label(middle,Rect2(8,47,256,22),"",14,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	var right := box(content,Rect2(944,17,316,84),Color("#21332a",0.96))
	hud_wallet = label(right,Rect2(12,6,292,30),"",16,GOLD)
	compass = Compass.new()
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_at(compass,Rect2(11,43,27,27),right)
	hud_camp = label(right,Rect2(46,40,260,32),"",15,SAGE)
	boss_name = label(content,Rect2(432,104,416,25),"暮山角王",16,HOT,HORIZONTAL_ALIGNMENT_CENTER)
	boss_bar = bar(content,Rect2(475,132,330,8),HOT)
	announcer = label(content,Rect2(402,151,476,54),"",26,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	announcer.add_theme_color_override("font_outline_color",DEEP)
	announcer.add_theme_constant_override("outline_size",8)
	toast = label(content,Rect2(260,538,760,30),"",17,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	toast.add_theme_color_override("font_outline_color",DEEP)
	toast.add_theme_constant_override("outline_size",7)
	action = label(content,Rect2(260,579,760,29),"",15,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	action.add_theme_color_override("font_outline_color",DEEP)
	action.add_theme_constant_override("outline_size",8)
	var bag := box(content,Rect2(177,619,926,87),Color("#23372e",0.96),BORDER,9,true)
	hud_craft = label(bag,Rect2(12,3,902,22),"",13,MUTED)
	hud_roll = label(bag,Rect2(718,3,196,22),"",13,SAGE,HORIZONTAL_ALIGNMENT_RIGHT)
	slots.clear()
	quantities.clear()
	for i in Rules.BUILDS.size():
		var info: Dictionary = Rules.BUILDS[i]
		var tile := styled_button(bag,Rect2(11+i*114,27,106,50),"",func() -> void: world.select_device(i),info.color)
		badge(tile,Rect2(4,4,36,40),i,info.color,true,0.68)
		label(tile,Rect2(39,5,65,23),info.short,14,PAPER)
		var quantity := label(tile,Rect2(40,28,61,16),"",11,SAGE)
		slots.append(tile)
		quantities.append(quantity)
	refresh()


func refresh() -> void:
	if screen != "play":
		return
	var info: Dictionary = Rules.HEROES[world.hero]
	hud_hp.text = "%s    生命  %d / %d" % [info.name,ceili(world.hp),roundi(world.max_hp())]
	health_bar.max_value = world.max_hp()
	health_bar.value = world.hp
	hud_xp.text = "等级 %d    经验  %d / %d" % [world.level,world.xp,Rules.xp_required(world.level)]
	xp_bar.max_value = Rules.xp_required(world.level)
	xp_bar.value = world.xp
	var path: String = "等级 3 解锁武器分支" if world.branch < 0 else "%s · %d/%d" % [info.branches[world.branch][0],world.branch_steps,Rules.BRANCH_MAX]
	hud_branch.text = "%s   /   %s" % [info.weapon,path]
	hud_time.text = time_text(world.time)
	hud_phase.text = Rules.PHASE_NAMES[Rules.phase(world.time)]
	hud_wallet.text = "基建代币 %d     /     已击杀 %d" % [world.coins,world.kills]
	var camp: Vector2 = world.terrain.center(Rules.TERMINAL)
	hud_camp.text = "E  打开营地终端" if world.near_terminal() else "营地远近  %d 格" % ceili(world.player.distance_to(camp) / Rules.CELL)
	compass.heading = world.player.direction_to(camp) if world.player != camp else Vector2.UP
	compass.queue_redraw()
	hud_craft.text = "部署背囊    1–8 选设施        营造工艺 %d 阶     承载 %d / %d" % [Rules.craft_rank(world.invest),world.load_used,world.construction_capacity()]
	hud_roll.text = "空格闪避   %.1f 秒" % world.roll_rest if world.roll_rest > 0.0 else "空格闪避   可用"
	var boss: Actors.Beast
	if world.boss_started:
		for beast: Actors.Beast in world.beasts:
			if beast.kind == 5:
				boss = beast
				break
	boss_name.visible = boss != null
	boss_bar.visible = boss != null
	if boss != null:
		boss_bar.max_value = boss.max_hp
		boss_bar.value = boss.hp
	announcer.visible = world.phase_message_time > 0.0
	announcer.text = Rules.PHASE_NAMES[Rules.phase(world.time)]
	toast.text = world.hint if world.hint_time > 0.0 else ""
	if world.selected_build >= 0:
		action.text = "%s   ·   左键部署   /   右键取消" % Rules.BUILDS[world.selected_build].name
	elif world.time < 17.0:
		action.text = "WASD 移动   ·   空格闪避   ·   E 在营地交易"
	else:
		action.text = ""
	for i in slots.size():
		quantities[i].text = "%d   ×%d" % [i+1,world.loadout[i]]
		var selected: bool = i == world.selected_build
		var color: Color = Rules.BUILDS[i].color if selected else Color("#546c59")
		slots[i].add_theme_stylebox_override("normal",panel_style(Color("#465743") if selected else Color("#2a4034"),color,7,2 if selected else 1))
		quantities[i].modulate.a = 0.57 if world.loadout[i] == 0 else 1.0


func overlay_shell(kind: String, heading: String, subtitle: String, width: float, height: float) -> Panel:
	new_layer(kind, true)
	var panel := box(content,Rect2((1280.0 - width) * 0.5,(720.0 - height) * 0.5,width,height),Color("#263b30"),Color("#78846a"),12,true)
	label(panel,Rect2(25,12,width-50,46),heading,31,PAPER)
	label(panel,Rect2(26,62,width-52,31),subtitle,15,SAGE)
	return panel


func show_shop() -> void:
	var panel := overlay_shell("shop","营地交易","支付经验会推迟下次升级。买入的设施先放入部署背囊。",1090.0,646.0)
	shop_wallet = label(panel,Rect2(571,18,469,36),"",17,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	shop_xp_buttons.clear()
	shop_coin_buttons.clear()
	shop_counts.clear()
	for i in Rules.BUILDS.size():
		var item: Dictionary = Rules.BUILDS[i]
		var card := box(panel, Rect2(24+(i%2)*525,103+(i/2)*120,517,111), Color("#20352a"),Color("#576d56"))
		badge(card,Rect2(8,10,66,66),i,item.color,true,1.06)
		label(card,Rect2(81,7,299,28),item.name,20,PAPER)
		label(card,Rect2(82,36,413,26),item.desc,14,MUTED)
		var count := label(card,Rect2(326,9,175,27),"",14,SAGE,HORIZONTAL_ALIGNMENT_RIGHT)
		shop_counts.append(count)
		shop_xp_buttons.append(styled_button(card,Rect2(81,68,153,32),"%d 经验" % item.xp,func() -> void: world.buy(i,true),SAGE,14))
		shop_coin_buttons.append(styled_button(card,Rect2(246,68,171,32),"%d 基建代币" % item.coin,func() -> void: world.buy(i,false),GOLD,14))
	label(panel,Rect2(25,589,726,36),"1–8 选设施 · 左键部署 · 右键取消 · 指向自建部署物按 R 拆除",14,MUTED)
	styled_button(panel,Rect2(851,589,214,36),"回到战斗   [E]",func() -> void: world.resume(),GOLD,15)
	refresh_shop()


func refresh_shop() -> void:
	if screen != "shop":
		return
	shop_wallet.text = "当前经验 %d  /  基建代币 %d" % [world.xp,world.coins]
	for i in Rules.BUILDS.size():
		shop_xp_buttons[i].disabled = world.xp < Rules.BUILDS[i].xp
		shop_coin_buttons[i].disabled = world.coins < Rules.BUILDS[i].coin
		shop_counts[i].text = "背囊 ×%d" % world.loadout[i]


func show_level() -> void:
	var text := "升级回复 20% 最大生命。选一项成长后继续战斗。"
	if world.level >= 3 and world.branch < 0:
		text = "升级回复 20% 最大生命。选一个分支开启专精，或先提升属性。"
	var panel := overlay_shell("level","等级 %d  /  获得成长" % world.level,text,1048.0,418.0)
	for i in world.choices.size():
		var option: Dictionary = world.choices[i]
		var tint: Color = Rules.RARITY_COLORS[option.grade]
		var card := box(panel,Rect2(24+i*336,108,328,282),Color("#20352a"),tint,10)
		var tag: String = {"stat":"通用数值","trait":"通用特性","branch":"角色专精","restore":"通用补给"}[option.type]
		label(card,Rect2(17,13,294,30),"%s   /   %s" % [Rules.RARITIES[option.grade],tag],15,tint)
		label(card,Rect2(17,51,294,51),option.name,26,PAPER)
		var description := label(card,Rect2(17,102,294,108),"",16,SAGE,HORIZONTAL_ALIGNMENT_LEFT,true)
		description.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		description.text = String(option["desc"])
		styled_button(card,Rect2(17,225,294,39),"选择   [%d]" % [i+1],func() -> void: world.pick_bonus(i),tint,16)


func show_pause() -> void:
	var panel := overlay_shell("pause","守夜暂停","%s · %s · 等级 %d" % [Rules.HEROES[world.hero].name,time_text(world.time),world.level],526.0,322.0)
	label(panel,Rect2(26,101,474,53),"WASD 移动，空格闪避，E 交易，1–8 选择部署物。\n左键放置，右键取消，指向部署物按 R 拆除。",15,MUTED)
	styled_button(panel,Rect2(26,171,474,51),"继续战斗  [Esc]",func() -> void: world.resume(),GOLD)
	styled_button(panel,Rect2(26,236,474,51),"结束本局，返回选人",func() -> void: world.title(),SAGE)


func show_result(won: bool) -> void:
	var heading := "晨光回到营地" if won else "营火熄灭了"
	var subtitle := "暮山角王倒下，你守住了这个长夜。" if won else "这一次，兽群赢了。"
	var panel := overlay_shell("result",heading,subtitle,624.0,435.0)
	var tally := box(panel,Rect2(24,107,576,208),Color("#20352a"),Color("#566c55"))
	label(tally,Rect2(15,8,540,40),"%s     /     存活 %s" % [Rules.HEROES[world.hero].name,time_text(world.time)],22,PAPER)
	label(tally,Rect2(15,62,540,31),"等级 %d    /    击杀 %d    /    设施击杀 %d" % [world.level,world.kills,world.device_kills],17,SAGE)
	label(tally,Rect2(15,108,540,31),"部署 %d    /    拾取经验 %d    /    工艺 %d 阶" % [world.deployed,world.total_xp,Rules.craft_rank(world.invest)],17,SAGE)
	label(tally,Rect2(15,154,540,31),"交易共用去 %d 经验与 %d 基建代币" % [world.xp_spent,world.coins_spent],15,MUTED)
	styled_button(panel,Rect2(24,343,282,53),"同一角色再战",func() -> void: world.start(world.hero),GOLD)
	styled_button(panel,Rect2(318,343,282,53),"返回选人",func() -> void: world.title(),SAGE)


func time_text(seconds: float) -> String:
	var whole := floori(seconds)
	return "%02d:%02d" % [whole / 60, whole % 60]
