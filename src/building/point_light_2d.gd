extends PointLight2D

var target_energy = 1.0
var is_flickering = true

func _process(delta):
	if is_flickering:
		# Transisi halus ke target energy menggunakan lerp
		energy = lerp(energy, target_energy, 0.15)
		
		# Logika acak untuk menentukan kapan lampu harus drop/mati sejenak
		if randf() > 0.95: 
			# Ada peluang kecil lampu meredup parah (efek rusak)
			if randf() > 0.7:
				target_energy = randf_range(0.0, 0.2) # Mati/Redup total
			else:
				target_energy = randf_range(0.8, 1.3) # Terang normal/overvoltage
