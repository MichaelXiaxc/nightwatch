extends Control

const Rules = preload("res://rules.gd")
const Art = preload("res://glyphs.gd")
const Actors = preload("res://actors.gd")
const CANVAS := Rect2(0, 0, 1280, 720)
const BLACK := Color("#081417")
const PAPER := Color("#ffedc8")
const GOLD := Color("#f7c579")
const DIM := Color("#c7bda6")
const RULE := Color("#95764e")
const MOSS := Color("#95dcc2")
const VERMILION := Color("#b44425")
const EMBER := Color("#ff925c")

var world
var body := SystemFont.new()
var bold := SystemFont.new()
var ink := SystemFont.new()
var brush := SystemFont.new()
var buttons: Dictionary = {}
var shade := GradientTexture2D.new()


func _ready() -> void:
	size = CANVAS.size
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "PingFang SC", "WenQuanYi Zen Hei"])
	bold.font_names = body.font_names
	bold.font_weight = 700
	ink.font_names = PackedStringArray(["STKaiti", "KaiTi", "STSong", "Songti SC", "Noto Serif CJK SC", "SimSun"])
	ink.font_weight = 700
	brush.font_names = PackedStringArray(["STXingkai", "STXinwei", "KaiTi", "Noto Serif CJK SC", "SimSun"])
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	shade.fill_to = Vector2(1, 0)
	shade.width = 512
	shade.height = 2


func clear_controls() -> void:
	buttons.clear()
	for n in get_children():
		remove_child(n)
		n.queue_free()
	queue_redraw()


func action(id: String, box: Rect2, callback: Callable) -> Button:
	# 原生按钮负责鼠标捕获、悬停与键盘焦点。画面使用同一套笔触和裁切坐标。
	var b := Button.new()
	b.position = box.position
	b.size = box.size
	b.focus_mode = FOCUS_NONE
	b.self_modulate = Color.TRANSPARENT
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.pressed.connect(callback)
	buttons[id] = b
	add_child(b)
	return b


func hot(id: String) -> bool:
	return buttons.has(id) and buttons[id].is_hovered() and not buttons[id].disabled


func writing(s: String, x: float, y: float, px: int = 16, color: Color = PAPER,
		width: float = -1, font: Font = null, outline: int = 0, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if font == null:
		font = body
	if width < 0:
		align = HORIZONTAL_ALIGNMENT_LEFT
	var at := Vector2(x, y + (font.get_ascent(px) - font.get_descent(px)) * .5).round()
	if outline:
		draw_string_outline(font, at, s, align, width, px, outline, Color(BLACK, .76))
	draw_string(font, at, s, align, width, px, color)


func lines(s: String, box: Rect2, px: int, col: Color, spacing: float, center: bool = false) -> void:
	var y := box.position.y
	for segment in s.split("\n"):
		var row := ""
		for glyph in segment:
			if body.get_string_size(row + glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > box.size.x and not row.is_empty():
				writing(row, box.position.x, y, px, col, box.size.x if center else -1)
				row = ""
				y += spacing
			row += glyph
		writing(row, box.position.x, y, px, col, box.size.x if center else -1)
		y += spacing


func frame(box: Rect2, fill: Color = Color("#0f1d1df5"), edge: Color = RULE, cut: float = 7) -> void:
	var a := box.position
	var b := box.end
	var pts := PackedVector2Array([a + Vector2(cut, 0), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut),
		b - Vector2(0, cut), b - Vector2(cut, 0), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), a + Vector2(0, cut)])
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, edge, 1.2, true)


func trim(box: Rect2, color: Color, length: float = 16.0) -> void:
	for dir in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at: Vector2 = box.get_center() + box.size * .5 * dir
		draw_line(at, at - Vector2(length * dir.x, 0), color, 2)
		draw_line(at, at - Vector2(0, length * dir.y), color, 2)


func line_mark(x: float, y: float, length: float, color: Color = RULE) -> void:
	draw_line(Vector2(x, y), Vector2(x + length, y), color, 1, true)
	Art.diamond(self, Vector2(x, y), 3.4, color)
	Art.diamond(self, Vector2(x + length, y), 3.4, color)


func keycap(key: String, x: float, y: float, width: float = 27, col: Color = GOLD) -> void:
	frame(Rect2(x, y - 12, width, 24), Color("#142022e5"), Color(col, .76), 3)
	writing(key, x, y, 14, col, width, bold)


func button_face(id: String, caption: String, primary: bool = false, px: int = 19, col: Color = PAPER) -> void:
	var b: Button = buttons[id]
	var box := b.get_rect()
	var hi := hot(id)
	var fill := Color("#273330") if hi else Color("#142424f5")
	if primary:
		fill = Color("#ce5328") if hi else VERMILION
	var line := GOLD if hi or primary else RULE
	if b.disabled:
		line = Color("#55594d")
		fill = Color("#192423")
		col = Color("#868c7e")
	frame(box, fill, line, minf(7, box.size.y * .17))
	if primary:
		frame(box.grow(-4), Color.TRANSPARENT, Color(GOLD, .47), 5)
		Art.diamond(self, Vector2(box.position.x + 21, box.get_center().y), 5, GOLD)
		Art.diamond(self, Vector2(box.end.x - 21, box.get_center().y), 5, GOLD)
	writing(caption, box.position.x, box.get_center().y, px, col, box.size.x, ink if px > 18 else bold)


func meter(box: Rect2, progress: float, col: Color) -> void:
	draw_rect(box, Color("#020b0ddc"))
	var fill := box.grow(-2)
	fill.size.x *= clampf(progress, 0, 1)
	draw_rect(fill, col)
	if fill.size.x > 1:
		draw_line(fill.position, fill.position + Vector2(fill.size.x, 0), Color("#ffefbb80"), 1.4)


func backdrop() -> void:
	draw_rect(CANVAS, Color("#040b10c9"))


func heading(title: String, y: float, width: float = 430) -> void:
	writing(title, 0, y, 43, PAPER, 1280, ink, 4)
	var offset := ink.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 43).x * .5 + 34
	for sign_x in [-1, 1]:
		var start: float = 640 + offset * sign_x
		line_mark(start, y, (width - offset) * sign_x)
		Art.diamond(self, Vector2(start - sign_x * 11, y), 7, GOLD, .67)


func clock_text(time: float) -> String:
	return "%02d:%02d" % [int(time) / 60, int(time) % 60]
