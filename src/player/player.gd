extends CharacterBody2D

@onready var moncong_senjata: Marker2D = $MoncongSenjata
@export var speed: float = 300.0
@export var rotation_speed: float = 10.0
@export var friction: float = 0.15 
var bullet_container: Node

# --- INTEGRASI KOMPONEN SENTER & RADAR ---
@onready var senter: PointLight2D = $Senter
@onready var radar_senter: Area2D = $Senter/RadarSenter
@onready var kolisi_radar: CollisionPolygon2D = $Senter/RadarSenter/CollisionPolygon2D

@export var max_hp: int = 100
var current_hp: int = max_hp
@export var bullet_scene: PackedScene
var is_dead: bool = false

# --- VARIABEL BARU UNTUK KEBUTUHAN UTILITAS & ITEM ---
@export var max_baterai: float = 100.0
var current_baterai: float = max_baterai
@export var konsumsi_baterai_rate: float = 2.0 # Mengurang 5 poin per detik saat senter ON

@export var max_amunisi: int = 90
var current_amunisi: int = 30 # Mulai game dengan 15 batu ketapel

@export var max_armor: int = 50
var current_armor: int = 0 # Mulai game tanpa pelindung tubuh

@export var max_stamina: float = 100.0
var current_stamina: float = max_stamina

@export var lari_speed: float = 450.0
var is_sprinting: bool = false

func _ready() -> void:
	# Cache container di awal
	bullet_container = get_tree().current_scene.get_node_or_null("BulletContainer")
	if not bullet_container:
		bullet_container = get_tree().current_scene
		
	# Hubungkan signal radar senter secara internal lewat kode agar anti-gagal
	if radar_senter:
		radar_senter.body_entered.connect(_on_radar_senter_body_entered)

func _physics_process(delta: float) -> void:
	if is_dead: return
	var main_node = get_tree().current_scene
	if main_node and "game_active" in main_node:
		# Jika skrip Main bilang game belum aktif, stop semua input keyboard!
		if not main_node.game_active:
			velocity = Vector2.ZERO # Paksa kecepatan player nol
			return
	# --- SISTEM LOGIKA SPRINT (LARI) & STAMINA ---
	is_sprinting = Input.is_action_pressed("ui_sprint") and current_stamina > 0 # Daftarkan "ui_sprint" (Shift kiri) di Input Map jika belum
	var speed_aktif = lari_speed if is_sprinting else speed
	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	# Stamina berkurang jika lari, terisi jika jalan/diam
	if is_sprinting and input_dir != Vector2.ZERO:
		current_stamina = clamp(current_stamina - 20.0 * delta, 0, max_stamina)
	else:
		current_stamina = clamp(current_stamina + 10.0 * delta, 0, max_stamina)
		
	var target_velocity = input_dir * speed_aktif
	velocity = velocity.lerp(target_velocity, friction)
	move_and_slide()
	
	# --- SISTEM KONSUMSI BATERAI SENTER ---
	if senter.enabled:
		current_baterai = clamp(current_baterai - konsumsi_baterai_rate * delta, 0, max_baterai)
		if current_baterai <= 0:
			senter.enabled = false
			kolisi_radar.disabled = true
			_pencahayaan_dimatikan()
			print("Baterai Senter Habis total!")
	
	var mouse_pos = get_global_mouse_position()
	var target_angle = (mouse_pos - global_position).angle()
	
	var dist = global_position.distance_to(mouse_pos)
	var dynamic_rot_speed = rotation_speed * clamp(dist / 50.0, 0.5, 1.0)
	
	rotation = lerp_angle(rotation, target_angle, dynamic_rot_speed * delta)

func take_damage(amount: int) -> void:
	if is_dead: return
	if current_armor > 0:
		current_armor -= amount
		if current_armor < 0:
			current_hp = clamp(current_hp + current_armor, 0, max_hp) # Sisa damage masuk ke HP
			current_armor = 0
	else:
		current_hp = clamp(current_hp - amount, 0, max_hp)
		
	print("Player Terluka! HP: ", current_hp, " | Armor: ", current_armor)
	if current_hp <= 0:
		die()

func die() -> void:
	is_dead = true
	print("Player gugur di Malioboro!")
	# Kirim sinyal khusus ke Main.gd po!
	EventBus.player_died.emit() 
	queue_free()	

func _unhandled_input(event: InputEvent) -> void:
	if is_dead: return
	
	# Menembak dengan klik kiri
	if event.is_action_pressed("click_kiri"):
		shoot()
		
	# LOGIKA TOGGLE SENTER (Gunakan aksi tombol yang sudah kamu daftarkan, misal "klik_kanan" atau "tombol_f")
	if event.is_action_pressed("klik_kanan"):
		if senter and kolisi_radar:
			# Balikkan status ON/OFF senter
			senter.enabled = !senter.enabled
			# Sinkronisasi fisik Radar: Jika lampu mati, matikan juga fungsi deteksi radarnya
			kolisi_radar.disabled = !senter.enabled
			
			# Jika senter dimatikan saat menyorot musuh, paksa klitih lepas target (jika di luar jangkauan aslinya)
			if not senter.enabled:
				_pencahayaan_dimatikan()

func shoot() -> void:
	if is_dead or not bullet_scene: return
	
	if current_amunisi <= 0:
		print("Batu Ketapel Habis! Cari amunisi di ruko.")
		return
		
	current_amunisi -= 1 # Kurangi amunisi per tembakan
	print("Sisa Batu: ", current_amunisi)
	
	# 1. Instansiasi dan set posisi
	var bullet = bullet_scene.instantiate()
	var spawn_pos = moncong_senjata.global_position # Definisi spawn_pos
	
	# 2. Tambahkan ke container
	bullet_container.add_child(bullet)
	bullet.global_position = spawn_pos
	
	# 3. Arah peluru
	var target_dir = (get_global_mouse_position() - global_position).normalized()
	bullet.direction = target_dir
	bullet.rotation = target_dir.angle()
	
	# 4. Efek Kamera (Juicy!)
	if has_node("Camera2D"):
		$Camera2D.offset = Vector2(randf_range(-2, 2), randf_range(-2, 2))
		await get_tree().create_timer(0.05).timeout
		# Cek apakah player masih hidup sebelum mengembalikan offset agar tidak error saat queue_free()
		if is_instance_valid(self) and has_node("Camera2D"):
			$Camera2D.offset = Vector2.ZERO
			
	# LAPOR KE EVENT BUS
	EventBus.peluru_ditembakkan.emit()

# --- LOGIKA RADAR SENTER DETEKSI MUSUH ---

func _on_radar_senter_body_entered(body: Node2D) -> void:
	# Jika senter sedang menyala dan objek yang masuk area adalah grup Musuh
	if senter.enabled and body.is_in_group("Musuh"):
		if body.has_method("terancam_senter_player"):
			body.terancam_senter_player()

func _pencahayaan_dimatikan() -> void:
	# Ambal semua musuh yang saat ini sedang bertumpukan di dalam area radar
	var area_terkena = radar_senter.get_overlapping_bodies()
	for body in area_terkena:
		if body.is_in_group("Musuh") and body.has_method("lepas_target_senter"):
			body.lepas_target_senter()

func tambah_baterai(nilai: int) -> void:
	current_baterai = clamp(current_baterai + nilai, 0, max_baterai)
	print("Baterai bertambah! Sekarang: ", current_baterai)

func tambah_amunisi(nilai: int) -> void:
	current_amunisi = clamp(current_amunisi + nilai, 0, max_amunisi)
	print("Amunisi bertambah! Sekarang: ", current_amunisi)

func tambah_armor(nilai: int) -> void:
	current_armor = clamp(current_armor + nilai, 0, max_armor)
	print("Armor bertambah! Sekarang: ", current_armor)

func tambah_stamina(nilai: int) -> void:
	current_stamina = clamp(current_stamina + nilai, 0, max_stamina)
	print("Stamina dipulihkan! Sekarang: ", current_stamina)

func tambah_health(nilai: int) -> void:
	current_hp = clamp(current_hp + nilai, 0, max_hp)
	print("Darah dipulihkan! Sekarang: ", current_hp)
