extends RefCounted

const ATLAS = preload("res://art/sprites.png")
const TREES = preload("res://art/flora.png")
const FACES = preload("res://art/hunters.png")
const LANDSCAPE = preload("res://art/valley.png")
const GROUND = preload("res://art/earth.png")

# 素材保留整张图集；独立裁切框避免错切相邻武器、鹿角与弓弦。
const FRAMES := [
	Rect2(0, 6, 280, 280), Rect2(316, 6, 241, 285), Rect2(585, 6, 239, 276),
	Rect2(865, 4, 240, 281), Rect2(1139, 0, 263, 285),
	Rect2(0, 309, 280, 241), Rect2(284, 313, 270, 218), Rect2(557, 296, 287, 258),
	Rect2(844, 343, 269, 188), Rect2(1116, 287, 286, 268),
	Rect2(12, 565, 247, 260), Rect2(301, 619, 241, 175), Rect2(558, 569, 270, 268),
	Rect2(847, 567, 258, 258), Rect2(1115, 557, 287, 270), Rect2(0, 842, 276, 277),
	Rect2(280, 843, 286, 268), Rect2(569, 841, 260, 263), Rect2(835, 840, 282, 270),
	Rect2(1119, 831, 283, 291)
]
const WOODLAND := [
	Rect2(50, 6, 411, 500), Rect2(513, 13, 501, 484), Rect2(1026, 5, 509, 498),
	Rect2(9, 561, 483, 400), Rect2(520, 544, 483, 431), Rect2(1027, 547, 504, 413)
]
const FACE_X := [2, 357, 711, 1070, 1424]
const FACE_Y := [267, 287, 289, 286, 284]


static func portrait(c: CanvasItem, id: int, dest: Rect2, tint: Color = Color.WHITE) -> void:
	var crop := Vector2(346.0, 346.0 * dest.size.y / dest.size.x)
	var source := Rect2(FACE_X[id], maxf(0, FACE_Y[id] - crop.y * 0.49), crop.x, crop.y)
	c.draw_texture_rect_region(FACES, dest, source, tint)


static func sprite(c: CanvasItem, id: int, feet: Vector2, height: float, flip: bool = false,
		tint: Color = Color.WHITE, angle: float = 0.0, stretch: float = 1.0) -> void:
	var source: Rect2 = FRAMES[id]
	var size := Vector2(height * source.size.x / source.size.y * stretch, height)
	c.draw_set_transform(feet, angle, Vector2(-1 if flip else 1, 1))
	c.draw_texture_rect_region(ATLAS, Rect2(-size.x * 0.5, -size.y, size.x, size.y), source, tint)
	c.draw_set_transform(Vector2.ZERO)


static func prop(c: CanvasItem, id: int, feet: Vector2, height: float, tint: Color = Color.WHITE) -> void:
	var source: Rect2 = WOODLAND[id]
	var width := height * source.size.x / source.size.y
	c.draw_texture_rect_region(TREES, Rect2(feet - Vector2(width * .5, height), Vector2(width, height)), source, tint)


static func shadow(c: CanvasItem, point: Vector2, width: float, opacity: float = 0.42) -> void:
	c.draw_set_transform(point, 0, Vector2(1, 0.38))
	c.draw_circle(Vector2.ZERO, width * 1.24, Color(0.02, 0.024, 0.02, opacity * 0.41), true, -1, true)
	c.draw_circle(Vector2.ZERO, width, Color(0.02, 0.024, 0.02, opacity), true, -1, true)
	c.draw_set_transform(Vector2.ZERO)


static func diamond(c: CanvasItem, p: Vector2, radius: float, col: Color, aspect: float = 1.0) -> void:
	var x := Vector2.RIGHT * radius * aspect
	var y := Vector2.DOWN * radius
	c.draw_colored_polygon(PackedVector2Array([p-y, p+x, p+y, p-x]), col)
