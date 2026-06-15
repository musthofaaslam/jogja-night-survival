extends PointLight2D

var target_energy = 1.0

func _process(delta):
	# Mengubah energi secara halus menggunakan lerp
	energy = lerp(energy, target_energy, 0.05)

	# Mengganti target secara acak
	if randf() > 0.9: 
		target_energy = randf_range(0.3, 1)
