extends RefCounted

const Rules = preload("res://rules.gd")
const DIRECTIONS := [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
const UNREACHABLE := -1

var rocks: Dictionary = {}
var walls: Dictionary = {}
var distance := PackedInt32Array()
var breach_distance := PackedInt32Array()
var target := Vector2i(-1, -1)
var dirty := true


func generate(rng: RandomNumberGenerator) -> Array[Vector2i]:
	rocks.clear()
	walls.clear()
	target = Vector2i(-1, -1)
	dirty = true
	var starter: Array[Vector2i] = []
	for x in range(-4, 5):
		starter.append(Rules.CAMP + Vector2i(x, -4))
	for y in range(-3, 4):
		starter.append(Rules.CAMP + Vector2i(-4, y))
		starter.append(Rules.CAMP + Vector2i(4, y))
	for attempt in 300:
		var seed_cell := Vector2i(rng.randi_range(3, Rules.MAP.x - 4), rng.randi_range(3, Rules.MAP.y - 4))
		if seed_cell.distance_to(Rules.CAMP) < 7.0 or rocks.has(seed_cell):
			continue
		var separated := true
		for offset in DIRECTIONS:
			if rocks.has(seed_cell + offset) or rocks.has(seed_cell + offset * 2):
				separated = false
				break
		if not separated:
			continue
		rocks[seed_cell] = rng.randi_range(0, 2)
		if rng.randf() < 0.2:
			rocks[seed_cell + Vector2i.RIGHT] = rocks[seed_cell]
		if rocks.size() >= 118:
			break
	return starter


func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < Rules.MAP.x and cell.y < Rules.MAP.y


func cell_at(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / Rules.CELL), floori(point.y / Rules.CELL))


func center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * Rules.CELL


func blocked(cell: Vector2i) -> bool:
	return not inside(cell) or walls.has(cell) or rocks.has(cell)


func clear_body(point: Vector2, radius: float) -> bool:
	var first := cell_at(point - Vector2(radius, radius))
	var last := cell_at(point + Vector2(radius, radius))
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			if blocked(Vector2i(x, y)):
				return false
	return true


func slide(point: Vector2, shift: Vector2, radius: float) -> Vector2:
	var steps := maxi(1, ceili(shift.length() / 12.0))
	var step := shift / float(steps)
	for i in steps:
		var horizontal := point + Vector2(step.x, 0.0)
		if clear_body(horizontal, radius):
			point.x = horizontal.x
		var vertical := point + Vector2(0.0, step.y)
		if clear_body(vertical, radius):
			point.y = vertical.y
	return point


func line_blocker(from: Vector2, to: Vector2) -> Vector2i:
	var steps := maxi(1, ceili(from.distance_to(to) / 10.0))
	for i in range(1, steps + 1):
		var cell := cell_at(from.lerp(to, i / float(steps)))
		if blocked(cell):
			return cell
	return Vector2i(-1, -1)


func prepare_path(point: Vector2) -> void:
	var cell := cell_at(point)
	if not dirty and target == cell:
		return
	target = cell
	dirty = false
	distance = flood(false)
	breach_distance = PackedInt32Array()


func next_cell(cell: Vector2i) -> Vector2i:
	if not inside(cell):
		return cell
	if distance[index(cell)] != UNREACHABLE:
		return lower_neighbor(cell, distance)
	if breach_distance.is_empty():
		breach_distance = flood(true)
	return lower_neighbor(cell, breach_distance)


func lower_neighbor(cell: Vector2i, distances: PackedInt32Array) -> Vector2i:
	var best := cell
	var best_distance := distances[index(cell)]
	for offset in DIRECTIONS:
		var neighbor: Vector2i = cell + offset
		if not inside(neighbor):
			continue
		var candidate := distances[index(neighbor)]
		if candidate != UNREACHABLE and (best_distance == UNREACHABLE or candidate < best_distance):
			best = neighbor
			best_distance = candidate
	return best


func index(cell: Vector2i) -> int:
	return cell.y * Rules.MAP.x + cell.x


func flood(allow_walls: bool) -> PackedInt32Array:
	var distances := PackedInt32Array()
	distances.resize(Rules.MAP.x * Rules.MAP.y)
	distances.fill(UNREACHABLE)
	distances[index(target)] = 0
	var queue: Array[Vector2i] = [target]
	var read := 0
	while read < queue.size():
		var cell := queue[read]
		var next_distance := distances[index(cell)] + 1
		read += 1
		for offset in DIRECTIONS:
			var neighbor: Vector2i = cell + offset
			if not inside(neighbor) or rocks.has(neighbor) or (not allow_walls and walls.has(neighbor)):
				continue
			var slot := index(neighbor)
			if distances[slot] == UNREACHABLE:
				distances[slot] = next_distance
				queue.append(neighbor)
	return distances
