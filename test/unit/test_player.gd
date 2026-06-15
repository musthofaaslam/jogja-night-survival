extends "res://addons/gut/test.gd"

var PlayerScene = preload("res://src/actors/player/player.tscn")

func test_player_exists():
	var player = PlayerScene.instantiate()
	add_child(player) # Pakai fungsi standar Godot
	
	assert_not_null(player, "Player harus berhasil dibuat")
	
	player.queue_free() # Hapus manual setelah tes
