extends RefCounted

const ATLAS = preload("res://art/sprites.png")
const TREES = preload("res://art/flora.png")
const FACES = preload("res://art/hunters.png")
const LANDSCAPE = preload("res://art/valley.png")
const GROUND = preload("res://art/earth.png")

# 素材保留整张图集；独立裁切框避免错切相邻武器、鹿角与弓弦。
const FRAMES := [
	Rect2(6, 8, 294, 300), Rect2(300, 10, 250, 300), Rect2(562, 26, 263, 282),
	Rect2(850, 18, 253, 292), Rect2(1122, 0, 280, 310),
	Rect2(0, 347, 278, 205), Rect2(281, 347, 240, 205), Rect2(524, 321, 316, 242),
	Rect2(847, 364, 240, 191), Rect2(1089, 314, 313, 249),
	Rect2(23, 583, 224, 226), Rect2(288, 636, 204, 155), Rect2(522, 589, 303, 236),
	Rect2(824, 572, 248, 251), Rect2(1084, 588, 318, 224), Rect2(19, 841, 224, 272),
	Rect2(263, 861, 261, 255), Rect2(538, 860, 247, 256), Rect2(788, 840, 280, 274),
	Rect2(1081, 819, 318, 303)
]
const WOODLAND := [
	Rect2(17, 5, 457, 533), Rect2(476, 39, 522, 494), Rect2(1001, 16, 532, 518),
	Rect2(14, 618, 464, 378), Rect2(509, 599, 473, 401), Rect2(1018, 635, 499, 348)
]
const FACE_X := [3, 358, 713, 1068, 1423]
const FACE_Y := [320, 336, 349, 328, 351]


static func portrait(c: CanvasItem, id: int, dest: Rect2, tint: Color = Color.WHITE) -> void:
	var crop := Vector2(348.0, 348.0 * dest.size.y / dest.size.x)
	var source := Rect2(FACE_X[id], maxf(0, FACE_Y[id] - crop.y * 0.49), crop.x, crop.y)
	c.draw_texture_rect_region(FACES, dest, source, tint)


static func sprite(c: CanvasItem, id: int, feet: Vector2, height: float, flip: bool = false,
		tint: Color = Color.WHITE, angle: float = 0.0, stretch: float = 1.0) -> void:
	var source: Rect2 = FRAMES[id]
	# 像素角色行走只位移，翻滚按八个角度切帧，避免每帧重采样导致轮廓跳动。
	var size := Vector2(height * source.size.x / source.size.y * stretch, height).round()
	var turn := snappedf(angle, PI / 4)
	c.draw_set_transform(feet.round(), turn, Vector2(-1 if flip else 1, 1))
	c.draw_texture_rect_region(ATLAS, Rect2(roundf(-size.x * 0.5), -size.y, size.x, size.y), source, tint)
	c.draw_set_transform(Vector2.ZERO)


static func prop(c: CanvasItem, id: int, feet: Vector2, height: float, tint: Color = Color.WHITE) -> void:
	var source: Rect2 = WOODLAND[id]
	var width := height * source.size.x / source.size.y
	c.draw_texture_rect_region(TREES, Rect2(feet - Vector2(width * .5, height), Vector2(width, height)), source, tint)


static func shadow(c: CanvasItem, point: Vector2, width: float, opacity: float = 0.42) -> void:
	var radius := maxf(4, snappedf(width, 2))
	var center := point.snapped(Vector2(2, 2))
	var rows := maxi(1, roundi(radius * .16))
	for y in range(-rows, rows + 1):
		var t := y / (rows + .3)
		var half := snappedf(radius * sqrt(1 - t * t), 2.0)
		c.draw_rect(Rect2(center.x - half, center.y + y * 2, half * 2, 2), Color("#11162b", opacity))


static func diamond(c: CanvasItem, p: Vector2, radius: float, col: Color, aspect: float = 1.0) -> void:
	var step := 2 if radius >= 5 else 1
	var count := maxi(1, roundi(radius / step))
	var origin := p.round()
	for row in range(1-count, count):
		var half := maxi(1, roundi((count - absi(row)) * aspect)) * step
		c.draw_rect(Rect2(origin.x - half, origin.y + row * step - 1, half * 2, step), col)
