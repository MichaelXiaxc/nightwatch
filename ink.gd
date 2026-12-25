extends Control

const Rules = preload("res://rules.gd")
const Art = preload("res://glyphs.gd")
const Actors = preload("res://actors.gd")
const CANVAS := Rect2(0, 0, 1280, 720)
const BLACK := Color("#0b1020")
const PAPER := Color("#fff3cf")
const GOLD := Color("#ffcb65")
const DIM := Color("#d2c8ae")
const RULE := Color("#98714b")
const MOSS := Color("#78e6bd")
const VERMILION := Color("#b33a20")
const EMBER := Color("#ff9b56")
const PIXEL = preload("res://art/font/unifont.otf")

var world
var body: Font = PIXEL
var bold := FontVariation.new()
var ink := FontVariation.new()
var buttons: Dictionary = {}
var shade := GradientTexture2D.new()


func _ready() -> void:
	size = CANVAS.size
	bold.base_font = PIXEL
	bold.spacing_glyph = 1
	ink.base_font = PIXEL
	ink.spacing_glyph = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	shade.fill_to = Vector2(1, 0)
	shade.width = 64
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


# 汉字占 16 × 16，拉丁字符占半格。所有字号都按整倍数绘制。
func writing(s: String, x: float, y: float, px: int = 16, color: Color = PAPER,
		width: float = -1, font: Font = null, outline: int = 0, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if font == null:
		font = body
	if width < 0:
		align = HORIZONTAL_ALIGNMENT_LEFT
	var size_px := 16 if px < 25 else (32 if px < 40 else 48)
	if width > 0 and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > width:
		font = body
		if size_px > 16 and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > width:
			size_px -= 16
	var at := Vector2(x, y + (font.get_ascent(size_px) - font.get_descent(size_px)) * .5).round()
	if outline > 0:
		var offset := 1 if size_px == 16 else 2
		for dir: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2(1, 2)]:
			draw_string(font, at + dir * offset, s, align, width, size_px, Color(BLACK, color.a))
	if px >= 19:
		draw_string(font, at + Vector2(1, 2), s, align, width, size_px, Color(BLACK, color.a * .86))
	if px >= 25:
		draw_string(font, at + Vector2.RIGHT, s, align, width, size_px, color)
	draw_string(font, at, s, align, width, size_px, color)


func lines(s: String, box: Rect2, px: int, col: Color, spacing: float, center: bool = false) -> void:
	var y := box.position.y
	for segment in s.split("\n"):
		var row := ""
		var line_width := box.size.x
		var text_width := body.get_string_size(segment, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if text_width > line_width and text_width < line_width * 1.4:
			line_width = ceilf(text_width * .59)
		for glyph in segment:
			if body.get_string_size(row + glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > line_width and not row.is_empty():
				writing(row, box.position.x, y, px, col, box.size.x if center else -1)
				row = ""
				y += spacing
			row += glyph
		writing(row, box.position.x, y, px, col, box.size.x if center else -1)
		y += spacing


func frame(box: Rect2, fill: Color = Color("#101e29fc"), edge: Color = RULE, cut: float = 7) -> void:
	var unit := 2.0 if cut <= 4.0 else 3.0
	var r := Rect2(box.position.round(), box.size.round())
	if fill.a > 0:
		pixel_box(Rect2(r.position + Vector2(0, 3), r.size).grow(2), BLACK, unit)
		pixel_box(r, edge, unit)
		pixel_box(r.grow(-2), fill, unit)
		var inside := r.grow(-3)
		draw_rect(Rect2(inside.position + Vector2(unit * 2, 0), Vector2(inside.size.x - unit * 4, 2)), Color(edge.lightened(.17), .22))
		draw_rect(Rect2(inside.position.x + unit*2, inside.end.y - 3, inside.size.x - unit*4, 3), Color(BLACK, .44))
	else:
		draw_rect(r, edge, false, 2)


func pixel_box(r: Rect2, c: Color, u: float) -> void:
	draw_rect(Rect2(r.position.x, r.position.y + u*2, r.size.x, r.size.y - u*4), c)
	for side in [false, true]:
		var y := r.end.y - u*2 if side else r.position.y
		draw_rect(Rect2(r.position.x + u*2, y + (u if side else 0.0), r.size.x - u*4, u), c)
		draw_rect(Rect2(r.position.x + u, y + (0.0 if side else u), r.size.x - u*2, u), c)


func trim(box: Rect2, color: Color, length: float = 16.0) -> void:
	for dir: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := (box.get_center() + box.size * .5 * dir).round()
		draw_line(at - Vector2(3 * dir.x, 0), at - Vector2(length * dir.x, 0), color, 4)
		draw_line(at - Vector2(0, 3 * dir.y), at - Vector2(0, length * dir.y), color, 4)
		draw_rect(Rect2(at - dir * 3 - Vector2(2, 2), Vector2(4, 4)), color)


func line_mark(x: float, y: float, length: float, color: Color = RULE) -> void:
	draw_line(Vector2(x, y), Vector2(x + length, y), color, 2, false)
	Art.diamond(self, Vector2(x, y), 3.4, color)
	Art.diamond(self, Vector2(x + length, y), 3.4, color)


func keycap(key: String, x: float, y: float, width: float = 27, col: Color = GOLD) -> void:
	frame(Rect2(x, y - 12, width, 24), Color("#142022e5"), Color(col, .76), 3)
	writing(key, x, y, 14, col, width, bold)


func button_face(id: String, caption: String, primary: bool = false, px: int = 19, col: Color = PAPER) -> void:
	var b: Button = buttons[id]
	var box := b.get_rect()
	var hi := hot(id)
	var fill := Color("#29414b") if hi else Color("#142330f5")
	if primary:
		fill = Color("#ec5b27") if hi else Color("#c34a22")
	var line := GOLD if hi or primary else RULE
	if b.disabled:
		line = Color("#55594d")
		fill = Color("#192423")
		col = Color("#868c7e")
	frame(box, fill, line, minf(7, box.size.y * .17))
	if primary:
		var top := box.position + Vector2(8, 4)
		draw_rect(Rect2(top, Vector2(box.size.x - 16, 4)), Color("#ff9251"))
		draw_rect(Rect2(top.x, box.end.y - 9, box.size.x - 16, 5), Color("#812a23"))
		Art.diamond(self, Vector2(box.position.x + 21, box.get_center().y), 5, GOLD)
		Art.diamond(self, Vector2(box.end.x - 21, box.get_center().y), 5, GOLD)
	writing(caption, box.position.x, box.get_center().y, px, col, box.size.x, ink if px > 18 else bold)


func meter(box: Rect2, progress: float, col: Color) -> void:
	draw_rect(box, Color("#020b0ddc"))
	var fill := box.grow(-2)
	fill.size.x *= clampf(progress, 0, 1)
	draw_rect(fill, col)
	if fill.size.x > 1:
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, 2)), Color("#ffefbb86"))
		if fill.size.y >= 8:
			draw_rect(Rect2(fill.position.x, fill.end.y - 3, fill.size.x, 3), Color(BLACK,.24))


func backdrop() -> void:
	draw_rect(CANVAS, Color("#040b10c9"))


func heading(title: String, y: float, width: float = 430) -> void:
	writing(title, 0, y, 43, PAPER, 1280, ink, 4)
	var offset := ink.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * .5 + 34
	for sign_x in [-1, 1]:
		var start: float = 640 + offset * sign_x
		line_mark(start, y, (width - offset) * sign_x)
		Art.diamond(self, Vector2(start - sign_x * 11, y), 7, GOLD, .67)


func clock_text(time: float) -> String:
	return "%02d:%02d" % [int(time) / 60, int(time) % 60]
