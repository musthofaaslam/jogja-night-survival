extends Node2D # Ganti bagian ini po!

@onready var progress_bar: ProgressBar = $ProgressBar

func _ready() -> void:
	visible = false

func inisialisasi(max_hp: int, current_hp: int) -> void:
	progress_bar.max_value = max_hp
	progress_bar.value = current_hp

func update_hp(current_hp: int) -> void:
	progress_bar.value = current_hp
	if current_hp < progress_bar.max_value:
		visible = true
	if current_hp <= 0:
		visible = false
