extends Area2D

@export_range(0.0, 600.0, 1.0, "or_greater") var speed: float = 180.0

@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var body_shape: CircleShape2D = collision.shape as CircleShape2D


func _physics_process(delta: float) -> void:
	var direction: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if direction.is_zero_approx():
		return

	# 当前场景没有相机，视口范围就是玩家移动所用的世界坐标范围。
	var bounds: Rect2 = get_viewport_rect().grow(-body_shape.radius)
	var target_position: Vector2 = global_position + direction * speed * delta
	global_position = target_position.clamp(bounds.position, bounds.end)
