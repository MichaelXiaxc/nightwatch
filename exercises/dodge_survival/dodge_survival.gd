extends Node2D

@onready var player: Area2D = $Player
@onready var player_spawn: Marker2D = $PlayerSpawn


func _ready() -> void:
	player.global_position = player_spawn.global_position
