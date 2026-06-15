extends CanvasLayer

# --- PANEL & CONTAINER UTAMA PO (MENGGUNAKAN SCENE UNIQUE NAME) ---
@onready var intro_panel: PanelContainer = %IntroPanel
@onready var loading_panel: Control = %LoadingPanel
@onready var game_over_panel: Control = %GameOverPanel
@onready var victory_panel: Control = %VictoryPanel
# --- TEXT LABELS STATISTIK AKHIR ---
@onready var info_menang_label: Label = %LabelInfoMenang
@onready var info_kalah_label: Label = %LabelInfoKalah

# --- TOMBOL MENU UTAMA PO ---
@onready var button_mulai_game: Button = %ButtonMulaiGame
@onready var button_keluar_game: Button = %ButtonKeluarGame

# --- HUD UTAMA SAAT GAMEPLAY ---
@onready var hud_utama: PanelContainer = $HUDUtama

# --- BARIS STATUS & PROMPT HUD UTAMA ---
@onready var bar_darah: ProgressBar = $HUDUtama/KolomUtama/BarisDarah/BarDarah
@onready var bar_vest: ProgressBar = $HUDUtama/KolomUtama/BarisVest/BarVest
@onready var bar_stamina: ProgressBar = $HUDUtama/KolomUtama/BarisStamina/BarStamina
@onready var bar_baterai: ProgressBar = $HUDUtama/KolomUtama/BarisBaterai/BarBaterai
@onready var label_amunisi: Label = $HUDUtama/KolomUtama/BungkusTeks/KolomTeks/LabelAmunisi
@onready var label_jam_malam: Label = $HUDUtama/KolomUtama/BungkusTeks/KolomTeks/LabelJamMalam

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Amankan status jeda engine di awal frame
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	# --- LOGIKA SAKELAR RESTART PO ---
	if SaveSystem.sedang_restart:
		print("DEBUG UI: Mendeteksi proses RESTART. Melompati Intro Panel...")
		if intro_panel: intro_panel.visible = false
		if game_over_panel: game_over_panel.visible = false
		if victory_panel: victory_panel.visible = false
		if hud_utama: hud_utama.visible = false
		
		# Matikan sakelarnya lagi agar tidak mengunci saat game benar-benar di-close nanti po
		SaveSystem.sedang_restart = false 
		
		# LANGSUNG LEMPAR PLAYER KE UTALASAN LOADING SCREEN PO!
		_on_mulai_game_pressed()
		
	else:
		# KONDISI NORMAL: Game baru pertama kali dibuka po
		print("DEBUG UI: Game dibuka pertama kali. Menampilkan Intro Panel.")
		AudioManager.putar_bgm_menu() # <--- NYALAKAN BGM MENU PO!
		if intro_panel: intro_panel.visible = true
		if loading_panel: loading_panel.visible = false
		if game_over_panel: game_over_panel.visible = false
		if victory_panel: victory_panel.visible = false
		if hud_utama: hud_utama.visible = false
	
	# --- Sisa kode penyambungan sinyal bawahmu tetap sama po ---
	if button_mulai_game and not button_mulai_game.pressed.is_connected(_on_mulai_game_pressed):
		button_mulai_game.pressed.connect(_on_mulai_game_pressed)
	if button_keluar_game and not button_keluar_game.pressed.is_connected(_on_keluar_pressed):
		button_keluar_game.pressed.connect(_on_keluar_pressed)
		
	_sambungkan_tombol_manual()

	if not EventBus.game_over.is_connected(tampilkan_game_over):
		EventBus.game_over.connect(tampilkan_game_over)
	if not EventBus.game_victory.is_connected(tampilkan_menang):
		EventBus.game_victory.connect(tampilkan_menang)
		
func _sambungkan_tombol_manual() -> void:
	# Amankan penyambungan tombol dengan mengecek is_connected terlebih dahulu po
	if game_over_panel:
		var btn_restart = game_over_panel.get_node_or_null("KolomKalah/TombolKalahBaris/ButtonRestartKalah")
		if btn_restart and not btn_restart.pressed.is_connected(_on_restart_pressed):
			btn_restart.pressed.connect(_on_restart_pressed)
			
		var btn_keluar = game_over_panel.get_node_or_null("KolomKalah/TombolKalahBaris/ButtonKeluarKalah")
		if btn_keluar and not btn_keluar.pressed.is_connected(_on_keluar_pressed):
			btn_keluar.pressed.connect(_on_keluar_pressed)
			
	if victory_panel:
		var btn_restart_m = victory_panel.get_node_or_null("KolomMenang/TombolMenangBaris/ButtonRestartMenang")
		if btn_restart_m and not btn_restart_m.pressed.is_connected(_on_restart_pressed):
			btn_restart_m.pressed.connect(_on_restart_pressed)
			
		var btn_keluar_m = victory_panel.get_node_or_null("KolomMenang/TombolMenangBaris/ButtonKeluarMenang")
		if btn_keluar_m and not btn_keluar_m.pressed.is_connected(_on_keluar_pressed):
			btn_keluar_m.pressed.connect(_on_keluar_pressed)

func _process(_delta: float) -> void:
	# 1. UPDATE DATA STATUS PLAYER
	var daftar_player = get_tree().get_nodes_in_group("Player")
	if daftar_player.size() > 0:
		var player = daftar_player[0]
		if is_instance_valid(player):
			if bar_darah: bar_darah.value = player.current_hp 
			if bar_vest: bar_vest.value = player.current_armor
			if bar_stamina: bar_stamina.value = player.current_stamina
			if bar_baterai: bar_baterai.value = player.current_baterai
			
			# Format amunisi batu ketapel
			if label_amunisi: 
				label_amunisi.text = "Amunisi: %d" % player.current_amunisi

	# 2. UPDATE JAM MALAM
	var main_node = get_tree().current_scene
	if main_node and "current_hour" in main_node:
		var total_menit = main_node.current_hour * 60.0
		var jam = int(total_menit / 60)
		var menit = int(total_menit) % 60
		
		if label_jam_malam:
			label_jam_malam.text = "Jam: %02d:%02d WIB" % [jam, menit]           

func _on_mulai_game_pressed() -> void:
	AudioManager.putar_bgm_gameplay() # <--- NYALAKAN BGM MENU PO!

	print("DEBUG UI: Memulai Ronda Malam...")
	if intro_panel: intro_panel.visible = false
	if loading_panel: loading_panel.visible = true
	
	# Cari label di dalam loading panel po (misal namanya LabelLoading)
	var label_load = loading_panel.find_child("LabelLoading", true, false) as Label
	
	# Efek teks loading berganti secara dramatis khas Jogja Night Survival po
	if label_load: label_load.text = "Menyiapkan ketapel dan batu..."
	await get_tree().create_timer(0.7).timeout
	
	if label_load: label_load.text = "Mengisi daya baterai senter..."
	await get_tree().create_timer(0.8).timeout
	
	if label_load: label_load.text = "Memasuki Jam Malam Jogja. Hati-hati klitih!"
	await get_tree().create_timer(0.5).timeout
	
	# Tutup loading, buka gameplay po!
	if loading_panel: loading_panel.visible = false
	if hud_utama: hud_utama.visible = true
	
	# Bebaskan pause engine agar Player & spawner langsung aktif bekerja
	get_tree().paused = false
	print("DEBUG UI: Game Dimulai!")
	
func tampilkan_game_over(statistik: Dictionary) -> void:
	if hud_utama: hud_utama.visible = false
	if victory_panel: victory_panel.visible = false 
	if game_over_panel: game_over_panel.visible = true
	
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true
	
	var tewas = statistik.get("klitih_tewas", 0)
	var keluar = statistik.get("peluru_keluar", 0)
	var kena = statistik.get("peluru_kena", 0)
	var jam_mati = statistik.get("jam_terakhir", "00:00")
	var akurasi: float = 0.0
	if keluar > 0: akurasi = (float(kena) / float(keluar)) * 100.0
	if tewas > SaveSystem.rekor_kill: SaveSystem.simpan_game(tewas, akurasi)
	var pangkat_sekarang = SaveSystem.dapatkan_pangkat_lokal()
	if info_kalah_label:
		info_kalah_label.text = ("PANGKAT: " + pangkat_sekarang + "\n\n" + "Bertahan Hingga Jam: " + jam_mati + " WIB\n" + "Klitih Ditumbangkan: " + str(tewas) + " Orang\n" + "Akurasi Tembakan: %.1f" % akurasi + "%\n\n" + "--- REKOR TERTINGGI KAMU ---\n" + "High Score Kill: " + str(SaveSystem.rekor_kill) + " Klitih\n" + "Akurasi Rekor: %.1f" % SaveSystem.rekor_akurasi + "%")

func tampilkan_menang(statistik: Dictionary) -> void:
	if hud_utama: hud_utama.visible = false
	if game_over_panel: game_over_panel.visible = false
	if victory_panel: victory_panel.visible = true
	
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true
	
	var tewas = statistik.get("klitih_tewas", 0)
	var keluar = statistik.get("peluru_keluar", 0)
	var kena = statistik.get("peluru_kena", 0)
	var akurasi: float = 0.0
	if keluar > 0: akurasi = (float(kena) / float(keluar)) * 100.0
	if tewas > SaveSystem.rekor_kill: SaveSystem.simpan_game(tewas, akurasi)
	var pangkat_sekarang = SaveSystem.dapatkan_pangkat_lokal()
	if info_menang_label:
		info_menang_label.text = ("PANGKAT: " + pangkat_sekarang + "\n\n" + "Klitih Ditumbangkan: " + str(tewas) + " Orang\n" + "Peluru Ditembak: " + str(keluar) + " Butir\n" + "Akurasi Tembakan: %.1f" % akurasi + "%\n\n" + "--- REKOR TERTINGGI KAMU ---\n" + "High Score Kill: " + str(SaveSystem.rekor_kill) + " Klitih\n" + "Akurasi Rekor: %.1f" % SaveSystem.rekor_akurasi + "%")

func _on_restart_pressed() -> void:
	print("DEBUG UI: Menyiapkan siklus restart game...")
	
	# Nyalakan sakelar di Autoload sebelum scene dihancurkan po!
	SaveSystem.sedang_restart = true 
	
	get_tree().paused = false
	get_tree().reload_current_scene()
func _on_keluar_pressed() -> void:
	print("DEBUG UI: Player memilih keluar dari game. Sampai jumpa!")
	get_tree().quit()
