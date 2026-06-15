extends Node

var bgm_menu: AudioStreamPlayer
var bgm_gameplay: AudioStreamPlayer
var bgm_klimaks: AudioStreamPlayer

# Target volume maksimal masing-masing track dalam dB po
var volume_target_menu: float = -10.0
var volume_target_gameplay: float = -.60
var volume_target_klimaks: float = -4.0

# Durasi transisi perpindahan musik (dalam detik) po
var durasi_transisi: float = 1.5 

var tween_menu: Tween
var tween_gameplay: Tween
var tween_klimaks: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS 
	
	bgm_menu = AudioStreamPlayer.new()
	bgm_gameplay = AudioStreamPlayer.new()
	bgm_klimaks = AudioStreamPlayer.new()
	
	add_child(bgm_menu)
	add_child(bgm_gameplay)
	add_child(bgm_klimaks)
	
	# --- LOADING STREAM AUDIO PO ---
	bgm_menu.stream = load("res://audio/bgm_menu_mencekam.mp3")
	bgm_gameplay.stream = load("res://audio/bgm_ronda_malam.mp3")
	bgm_klimaks.stream = load("res://audio/bgm_jam_tiga_klimaks.mp3")
	
	# Setel di awal ke -80 dB (kondisi sunyi senyap total po)
	bgm_menu.volume_db = -80.0
	bgm_gameplay.volume_db = -80.0
	bgm_klimaks.volume_db = -80.0

func putar_bgm_menu() -> void:
	# Fade out gameplay & klimaks, Fade in menu po
	_jalankan_fade_out(bgm_gameplay, tween_gameplay)
	_jalankan_fade_out(bgm_klimaks, tween_klimaks)
	_jalankan_fade_in(bgm_menu, tween_menu, volume_target_menu)

func putar_bgm_gameplay() -> void:
	# Fade out menu & klimaks, Fade in gameplay po
	_jalankan_fade_out(bgm_menu, tween_menu)
	_jalankan_fade_out(bgm_klimaks, tween_klimaks)
	_jalankan_fade_in(bgm_gameplay, tween_gameplay, volume_target_gameplay)

func putar_bgm_klimaks() -> void:
	# Fade out menu & gameplay, Fade in klimaks po
	_jalankan_fade_out(bgm_menu, tween_menu)
	_jalankan_fade_out(bgm_gameplay, tween_gameplay)
	_jalankan_fade_in(bgm_klimaks, tween_klimaks, volume_target_klimaks)

func matikan_semua_musik() -> void:
	if tween_menu: tween_menu.kill()
	if tween_gameplay: tween_gameplay.kill()
	if tween_klimaks: tween_klimaks.kill()
	bgm_menu.stop()
	bgm_gameplay.stop()
	bgm_klimaks.stop()

# --- FUNGSI MESIN UTAMA CROSSFADE PO ---

func _jalankan_fade_in(player: AudioStreamPlayer, tween: Tween, target_vol: float) -> void:
	if tween: tween.kill() # Hentikan transisi sebelumnya jika ada po
	
	if not player.playing:
		player.volume_db = -80.0 # Mulai dari sunyi total po
		player.play()
		
	tween = create_tween().set_parallel(true)
	tween.tween_property(player, "volume_db", target_vol, durasi_transisi)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_OUT)

func _jalankan_fade_out(player: AudioStreamPlayer, tween: Tween) -> void:
	if not player.playing: return
	if tween: tween.kill()
	
	tween = create_tween().set_parallel(true)
	tween.tween_property(player, "volume_db", -80.0, durasi_transisi)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN)
	
	# Setelah volumenya habis (-80 dB), otomatis matikan tombol play po
	tween.chain().tween_callback(player.stop)
