extends RefCounted

const Rules = preload("res://rules.gd")
const INK := Color("#182720")
const BONE := Color("#e7cfa0")

static func poly(canvas: CanvasItem, points: Array, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array(points), color)


static func line(canvas: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float) -> void:
	canvas.draw_line(a, b, color, width, true)


static func icon(canvas: CanvasItem, kind: int, color: Color, building: bool = false) -> void:
	if building:
		build_icon(canvas, kind, color)
		return
	match kind:
		0:
			line(canvas, Vector2(-12, 19), Vector2(8, -11), BONE, 5.0)
			poly(canvas, [Vector2(1,-19), Vector2(17,-20), Vector2(24,-9), Vector2(15,4), Vector2(6,1), Vector2(9,-9)], color)
			line(canvas, Vector2(19,-16), Vector2(23,-9), BONE, 2.0)
		1:
			line(canvas, Vector2(-15, 17), Vector2(11, -10), color, 5.0)
			poly(canvas, [Vector2(5,-16),Vector2(22,-24),Vector2(16,-7),Vector2(8,-5)], BONE)
			line(canvas, Vector2(-2,8), Vector2(-7,2), Color("#b68864"), 4.0)
		2:
			canvas.draw_arc(Vector2(-7, 2), 21, -1.37, 1.13, 16, color, 4.0, true)
			line(canvas, Vector2(-3,-18), Vector2(2,20), BONE, 1.5)
			line(canvas, Vector2(-14,7), Vector2(17,-4), BONE, 2.0)
			poly(canvas, [Vector2(12,-9),Vector2(23,-6),Vector2(16,2)], color)
		3:
			poly(canvas, [Vector2(-10,-15),Vector2(11,-15),Vector2(9,-9),Vector2(17,-1),Vector2(16,11),Vector2(9,17),Vector2(-7,17),Vector2(-15,10),Vector2(-15,0),Vector2(-8,-9)], color)
			line(canvas, Vector2(-12,-16), Vector2(12,-16), BONE, 4.0)
			poly(canvas, [Vector2(-9,9),Vector2(-4,3),Vector2(0,9),Vector2(4,3),Vector2(10,9)], Color("#9b5348"))
			canvas.draw_circle(Vector2(0,-5), 3.0, BONE)
		4:
			canvas.draw_arc(Vector2(0,-13), 6, PI, TAU, 12, BONE, 2.0, true)
			poly(canvas, [Vector2(-11,-13),Vector2(10,-13),Vector2(12,4),Vector2(17,10),Vector2(-17,10),Vector2(-12,4)], color)
			line(canvas, Vector2(-16,10),Vector2(16,10),BONE,3.0)
			canvas.draw_circle(Vector2(0,15),4.0,color)
			line(canvas, Vector2(-22,1),Vector2(-23,8),color,2.0)
			line(canvas, Vector2(22,1),Vector2(23,8),color,2.0)


static func build_icon(canvas: CanvasItem, kind: int, color: Color) -> void:
	match kind:
		0:
			for x in [-11, 0, 11]:
				var wood := color.darkened(0.16) if x == 0 else color
				poly(canvas, [Vector2(x-4,13),Vector2(x-4,-11),Vector2(x,-16),Vector2(x+4,-10),Vector2(x+4,13)], wood)
			line(canvas,Vector2(-16,3),Vector2(16,3),BONE.darkened(0.25),2.0)
		1:
			poly(canvas,[Vector2(-15,7),Vector2(-13,-4),Vector2(-4,-9),Vector2(10,-8),Vector2(15,1),Vector2(12,9),Vector2(-7,11)],color)
			canvas.draw_arc(Vector2(7,-7),8,-2.1,-0.32,8,BONE,2.0,true)
			canvas.draw_circle(Vector2(14,-13),3.0,Color("#ffcf81"))
		2:
			canvas.draw_circle(Vector2(0,5),11.0,color.darkened(0.40))
			line(canvas,Vector2(-5,13),Vector2(5,-10),BONE,4.0)
			canvas.draw_arc(Vector2(1,0),14,-2.6,-0.10,13,color,3.0,true)
			line(canvas,Vector2(-11,-6),Vector2(15,-1),BONE,1.4)
		3:
			canvas.draw_rect(Rect2(-13,4,26,10),color.darkened(0.36))
			poly(canvas,[Vector2(-12,6),Vector2(-8,-7),Vector2(11,-16),Vector2(16,-8),Vector2(4,4)],color)
			canvas.draw_circle(Vector2(12,-12),4.0,INK)
			line(canvas,Vector2(-11,13),Vector2(-17,17),BONE.darkened(0.28),2.0)
			line(canvas,Vector2(11,13),Vector2(17,17),BONE.darkened(0.28),2.0)
		4:
			poly(canvas,[Vector2(-17,-7),Vector2(11,-14),Vector2(16,7),Vector2(-12,14)],color.darkened(0.38))
			for i in range(4):
				var x := -16.0 + 9.0 * i
				line(canvas,Vector2(x,-8-2*i),Vector2(x+5,13-2*i),color,1.7)
				var y := -7.0 + 7.0 * i
				line(canvas,Vector2(-17+i*1.5,y),Vector2(11+i*1.5,y-7),color,1.7)
		5:
			canvas.draw_circle(Vector2(0,0),11.0,color.darkened(0.32))
			for i in range(3):
				var angle := i * TAU / 3.0 - PI / 2.0
				var axis := Vector2.from_angle(angle)
				line(canvas,axis * 6,axis * 17,color,4.0)
				line(canvas,axis * 17,axis * 11 + axis.orthogonal() * 5,BONE,2.0)
		6:
			canvas.draw_rect(Rect2(-17,-4,34,17),Color("#6d7954"))
			for x in [-12,0,12]:
				line(canvas,Vector2(x,11),Vector2(x,-10),color,2.0)
				line(canvas,Vector2(x,3),Vector2(x-5,-3),BONE,2.0)
				line(canvas,Vector2(x,-2),Vector2(x+4,-8),color,2.0)
		7:
			line(canvas,Vector2(-13,13),Vector2(12,6),BONE.darkened(0.26),5.0)
			line(canvas,Vector2(13,13),Vector2(-13,6),Color("#976f50"),5.0)
			poly(canvas,[Vector2(-11,7),Vector2(-12,0),Vector2(-6,-11),Vector2(-3,-5),Vector2(4,-18),Vector2(11,-5),Vector2(12,5),Vector2(5,10),Vector2(-5,10)],color)
			poly(canvas,[Vector2(-5,6),Vector2(-2,-4),Vector2(2,0),Vector2(5,-6),Vector2(8,5),Vector2(3,8)],BONE)
