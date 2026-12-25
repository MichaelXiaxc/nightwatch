extends RefCounted


class Beast:
	var kind: int
	var p: Vector2
	var hp: float
	var max_hp: float
	var speed: float
	var damage: float
	var xp: int
	var radius: float
	var attack := 0.0
	var flash := 0.0
	var stun := 0.0
	var stun_guard := 0.0
	var charge := 0.0
	var charge_ready := 3.0
	var aim := Vector2.DOWN
	var facing := Vector2.DOWN
	var push := Vector2.ZERO
	var elite := false
	var stomp_cd := 4.0
	var windup := 0.0
	var enraged := false
	var bite_target := Vector2i(-1, -1)


class Device:
	var kind: int
	var cell: Vector2i
	var hp: float
	var max_hp: float
	var timer: float
	var tier := 0
	var starter := false
	var rice_ready := false


class Loot:
	var p: Vector2
	var xp := 0
	var coins := 0
	var latch := false
	var magnet := false


class Shot:
	var kind: int
	var p: Vector2
	var origin: Vector2
	var target: Vector2
	var velocity: Vector2
	var damage: float
	var remaining: float
	var age := 0.0
	var radius := 0.0
	var hits := 1
	var branch := -1
	var hit: Array[Beast] = []


class Mark:
	var kind: String
	var p: Vector2
	var to: Vector2
	var radius: float
	var time: float
	var life: float
	var color: Color
	var label := ""


class Ember:
	var p: Vector2
	var radius: float
	var power: float
	var life := 2.8
	var timer := 0.0
