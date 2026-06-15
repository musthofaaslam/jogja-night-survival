extends Node2D

@export_category("Templates")
@export var player_template: PackedScene
@export var enemy_template: PackedScene
@export var item_template: PackedScene 

@onready var spawn_points: Node2D = $SpawnPoints
@onready var bullet_container: Node2D = $BulletContainer
@onready var enemy_spawner: Timer = $EnemySpawner
@onready var player_spawn_point: Node2D = $PlayerSpawnPoint

var item_spawner_timer: Timer
var current_hour: float = 0.0
var game_active: bool = false

var total_peluru_keluar: int = 0
var total_peluru_kena: int = 0
var total_klitih_tewas: int = 0

var daftar_titik_item: Array = []
var daftar_titik_player: Array = []
func _ready() -> void:
	# Hubungkan sinyal ke EventBus
	EventBus.player_died.connect(trigger_game_over)
	EventBus.peluru_ditembakkan.connect(func(): total_peluru_keluar += 1)
	EventBus.peluru_kena_musuh.connect(func(): total_peluru_kena += 1)
	EventBus.klitih_tewas.connect(_on_klitih_tewas)
	
	if enemy_spawner:
		enemy_spawner.timeout.connect(_on_spawner_tick)
			
	item_spawner_timer = Timer.new()
	item_spawner_timer.wait_time = 7.0 
	item_spawner_timer.timeout.connect(_on_item_spawner_tick)
	add_child(item_spawner_timer)
	
	## CRITICAL PERBAIKAN PO: Paksa unpause DI SINI sebelum menunggu frame!
	#get_tree().paused = false
		#
	## Baru aman memakai await setelah status pause dibebaskan po
	#await get_tree().process_frame
	#
	if has_node("titikItem"):
		var titik_item_node = get_node("titikItem")
		for titik in titik_item_node.get_children():
			if titik is Node2D:
				daftar_titik_item.append(titik.global_position)
		
	if player_spawn_point:
		for titik in player_spawn_point.get_children():
			if titik is Node2D:
				daftar_titik_player.append(titik.global_position)     
				
	initiate_game_loop()
		
func initiate_game_loop() -> void:
	print("DEBUG: Memulai initiate_game_loop...")
	
	# Amankan status pause engine di awal siklus po
	get_tree().paused = false
	game_active = true
	
	print("DEBUG: Menunggu pembersihan sisa frame scene lama...")
	# CRITICAL: Tunggu hingga frame benar-benar siap agar tidak freeze saat reload scene po!
	await get_tree().process_frame
	await get_tree().physics_frame
	
	print("DEBUG: Memulai proses melahirkan player...")
	if player_template:
		var player = player_template.instantiate()
		player.add_to_group("Player")
		if daftar_titik_player.size() > 0:
			var posisi_acak_player = daftar_titik_player.pick_random()
			player.global_position = posisi_acak_player
			print("DEBUG: Player berhasil lahir di titik acak koordinat: ", posisi_acak_player)
		else:
			# Cadangan jika array kosong, dilempar ke default koordinat tengah layar
			player.global_position = Vector2(576, 324)
			print("DEBUG WARNING: Marker2D Player tidak ditemukan, menggunakan koordinat default.")
			
		add_child(player)
		print("DEBUG: Player berhasil ditambahkan ke scene.")
	else:
		print("DEBUG ERROR: player_template tidak ditemukan!")
		
	_sesuaikan_kesulitan_leveling()
	if enemy_spawner:
		print("DEBUG: Spawner dinyalakan.")
		enemy_spawner.start()
		
	# Pastikan spawner item ikut dinyalakan/direset saat loop dimulai
	if item_spawner_timer and daftar_titik_item.size() > 0:
		item_spawner_timer.start()
		
	print("DEBUG: initiate_game_loop selesai. Mengirim sinyal game_started.")
	EventBus.game_started.emit()
	
func _process(delta: float) -> void:
	if not game_active: return
	
	var waktu_lama_game: float = 120.0 
	current_hour += (4.0 / waktu_lama_game) * delta
	
	if current_hour >= 4.0:
		_trigger_victory()

func _on_spawner_tick() -> void:
	_sesuaikan_kesulitan_leveling()
	if not enemy_template or not spawn_points or spawn_points.get_child_count() == 0: return
	
	var active_enemies = get_tree().get_nodes_in_group("Musuh").size()
	
	# PERBAIKAN 2: Sinkronisasikan angka batas maksimal agar sama dengan fungsi leveling di bawah!
	var batas_maksimal = 20
	if current_hour >= 3.0: batas_maksimal = 40
	elif current_hour >= 1.5: batas_maksimal = 30
	
	if active_enemies >= batas_maksimal:
		if enemy_spawner: enemy_spawner.stop()
		return
	
	var random_point = spawn_points.get_children().pick_random()
	var enemy = enemy_template.instantiate()
	
	var peluang_sembunyi = randf() < 0.3 
	if "tipe_penyergap" in enemy:
		enemy.tipe_penyergap = peluang_sembunyi
	
	var nav_map = get_world_2d().get_navigation_map()
	var safe_position = NavigationServer2D.map_get_closest_point(nav_map, random_point.global_position)
	
	enemy.global_position = safe_position
	enemy.add_to_group("Musuh")
	add_child(enemy)

func _on_item_spawner_tick() -> void:
	if not item_template or daftar_titik_item.size() == 0: return
	
	var total_item_aktif = get_tree().get_nodes_in_group("LootItem").size()
	if total_item_aktif >= 10: return
	
	var lokasi_acak = daftar_titik_item.pick_random()
	
	var item_baru = item_template.instantiate()
	item_baru.global_position = lokasi_acak
	item_baru.add_to_group("LootItem")
	
	var acak_bobot = randf()
	var tipe_terpilih = 1 
	
	if acak_bobot < 0.25:
		tipe_terpilih = 0 
	elif acak_bobot < 0.55:
		tipe_terpilih = 1 
	elif acak_bobot < 0.75:
		tipe_terpilih = 3 
	elif acak_bobot < 0.90:
		tipe_terpilih = 4 
	else:
		tipe_terpilih = 2 
		
	if "tipe_item" in item_baru:
		item_baru.tipe_item = tipe_terpilih
		
	add_child(item_baru)
	print("ITEM DROPPED: Berhasil memunculkan item tipe indeks [", tipe_terpilih, "] di posisi ", lokasi_acak)
	
func _sesuaikan_kesulitan_leveling() -> void:
	if not enemy_spawner: return
	var active_enemies = get_tree().get_nodes_in_group("Musuh").size()
	var batas_maksimal = 20 # Hubungkan langsung dengan batas default fase awal game
	
	if current_hour >= 3.0:
		enemy_spawner.wait_time = 1.0
		batas_maksimal = 40
		AudioManager.putar_bgm_klimaks()
	elif current_hour >= 1.5:
		enemy_spawner.wait_time = 2.0
		batas_maksimal = 30
	else:
		enemy_spawner.wait_time = 4.0
		batas_maksimal = 20
		
	if enemy_spawner.is_stopped() and active_enemies < batas_maksimal:
		enemy_spawner.start()
		
func _on_klitih_tewas() -> void:
	total_klitih_tewas += 1

func _trigger_victory() -> void:
	game_active = false
	if enemy_spawner: enemy_spawner.stop()
	if item_spawner_timer: item_spawner_timer.stop()
	get_tree().paused = true
	
	var statistik_akhir = {
		"klitih_tewas": total_klitih_tewas,
		"peluru_keluar": total_peluru_keluar,
		"peluru_kena": total_peluru_kena,
		"jam_terakhir": "04:00" # Tambahkan penanda waktu sukses
	}
	# Lempar data lewat EventBus, biar ditangkap oleh GameUI dan SaveSystem
	EventBus.game_victory.emit(statistik_akhir)

func trigger_game_over() -> void:
	game_active = false
	if enemy_spawner: enemy_spawner.stop()
	if item_spawner_timer: item_spawner_timer.stop()
	get_tree().paused = true
	
	# Hitung format jam saat kalah untuk ditampilkan di UI
	var total_menit_simulasi = current_hour * 60.0
	var jam = int(total_menit_simulasi / 60)
	var menit = int(total_menit_simulasi) % 60
	var string_waktu = "%02d:%02d" % [jam, menit]
	
	var statistik_kalah = {
		"klitih_tewas": total_klitih_tewas,
		"peluru_keluar": total_peluru_keluar,
		"peluru_kena": total_peluru_kena,
		"jam_terakhir": string_waktu # Menyimpan catatan jam kematian po
	}
	# Lempar data lewat EventBus
	EventBus.game_over.emit(statistik_kalah)
