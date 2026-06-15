extends CharacterBody2D

enum State { DIAM, PATROLI, KEJAR_PLAYER }
var state_sekarang: State = State.DIAM

# --- FITUR MATA MERAH & ARCHITECTURE FITUR ---
@export var tipe_penyergap: bool = false

@export var speed_patroli: float = 120.0
@export var speed_kejar: float = 180.0
@export var friction: float = 0.15

@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var sensor_mata: Area2D = $SensorMata
@onready var hitbox: Area2D = $Hitbox

# Hubungkan ke node mata baru
@onready var mata_klitih_induk = $MataKlitih
@onready var mata_kiri = $MataKlitih/MataKiri
@onready var mata_kanan = $MataKlitih/MataKanan

var daftar_koordinat: Array = []
var player_node: CharacterBody2D = null
var wave_wajib_kejar: bool = false # Biarkan diubah oleh Main.gd saja jika ada serbuan

@export var max_hp: int = 50 
var current_hp: int = max_hp
@export var damage_amount: int = 15
@export var attack_rate: float = 0.5

var can_attack: bool = true
var is_touching_player: bool = false
@onready var health_bar: Node2D = $EnemyHealthBar

func _ready() -> void:
	# Tambahkan Klitih ke dalam grup "Musuh" agar bisa dideteksi peluru secara akurat
	add_to_group("Musuh")
	
	# Inisialisasi status lampu mata merah berdasarkan tipe klitih
	if tipe_penyergap:
		mata_kiri.enabled = false
		mata_kanan.enabled = false
	else:
		mata_kiri.enabled = true
		mata_kanan.enabled = true
	
	# Hubungkan area deteksi fisik internal
	if sensor_mata:
		sensor_mata.body_entered.connect(_on_sensor_mata_body_entered)
		sensor_mata.body_exited.connect(_on_sensor_mata_body_exited)
	if hitbox:
		hitbox.body_entered.connect(_on_hitbox_body_entered)
		hitbox.body_exited.connect(_on_hitbox_body_exited)
	
	if health_bar:
		health_bar.inisialisasi(max_hp, current_hp)
		
	await get_tree().physics_frame
	
	var parent_map = get_parent()
	if parent_map:
		# Cari player secara dinamis
		player_node = parent_map.get_node_or_null("Player") if parent_map.has_node("Player") else parent_map.get_node_or_null("player")
			
		if parent_map.has_node("titikPatroli"):
			var titik_patroli_node = parent_map.get_node("titikPatroli")
			for titik in titik_patroli_node.get_children():
				if titik is Node2D: 
					daftar_koordinat.append(titik.global_position)
					
	# Jika tipenya penyergap, paksa diam sejak awal game di tempat spawnnya
	if tipe_penyergap:
		ganti_state(State.DIAM)
	else:
		ganti_state(State.PATROLI if daftar_koordinat.size() > 0 else State.DIAM)

func _physics_process(delta: float) -> void:
	if is_instance_valid(player_node) and player_node.is_dead:
		is_touching_player = false
		if state_sekarang == State.KEJAR_PLAYER: 
			ganti_state(State.DIAM)

	match state_sekarang:
		State.DIAM:
			velocity = velocity.lerp(Vector2.ZERO, friction)
			move_and_slide()
		State.PATROLI:
			if daftar_koordinat.size() == 0: return
			if nav_agent.is_navigation_finished(): 
				pilih_tujuan_patroli_baru()
			jalankan_navigasi(speed_patroli)
		State.KEJAR_PLAYER:
			if is_instance_valid(player_node): 
				nav_agent.target_position = player_node.global_position
			jalankan_navigasi(speed_kejar)
			if is_touching_player and can_attack: 
				attack_player()
				
	# Sinkronisasi rotasi mata mengikuti arah hadap tubuh klitih
	if velocity.length() > 10.0:
		mata_klitih_induk.rotation = velocity.angle()
		
	# --- PERBAIKAN LOGIKA POSISI BAR DARAH MELAYANG (FIXED NODE2D) po ---
	# --- SINKRONISASI BAR DARAH LOKAL (IKUT ROTASI BADAN) po ---
	if health_bar:
		# Biarkan rotasinya mengikuti rotasi lokal badan Klitih (jangan dikunci 0.0)
		health_bar.rotation = 0.0
		
		# Posisinya dikunci di koordinat lokal (0,0) pusat Klitih.
		# Pengaturan jarak ke depan kepala akan kita atur langsung lewat Editor agar presisi!
		health_bar.position = Vector2.ZERO
		
func jalankan_navigasi(speed_aktif: float) -> void:
	if nav_agent.is_navigation_finished():
		velocity = velocity.lerp(Vector2.ZERO, friction)
		move_and_slide()
		return
		
	var next_path_pos = nav_agent.get_next_path_position()
	var direction = global_position.direction_to(next_path_pos)
	if direction != Vector2.ZERO: 
		rotation = direction.angle()
	
	velocity = velocity.lerp(direction * speed_aktif, 0.6)
	var posisi_sebelum = global_position
	move_and_slide()
	
	# Anti-Stuck gesekan tembok
	if posisi_sebelum.distance_to(global_position) / get_physics_process_delta_time() < (speed_aktif * 0.4) and velocity.length() > 10.0:
		global_position += direction * 2.0

func ganti_state(state_baru: State) -> void:
	state_sekarang = state_baru
	
	# REAKSI MATA SAAT STATE BERUBAH (Dinamis)
	if state_sekarang == State.KEJAR_PLAYER:
		mata_kiri.enabled = true
		mata_kanan.enabled = true
		mata_kiri.energy = 1.5
		mata_kanan.energy = 1.5
	else:
		if tipe_penyergap:
			mata_kiri.enabled = false
			mata_kanan.enabled = false
		else:
			mata_kiri.enabled = true
			mata_kanan.enabled = true
			mata_kiri.energy = 0.5
			mata_kanan.energy = 0.5

	if state_sekarang == State.PATROLI: 
		pilih_tujuan_patroli_baru()

func pilih_tujuan_patroli_baru() -> void:
	if daftar_koordinat.size() > 0:
		nav_agent.target_position = daftar_koordinat[randi() % daftar_koordinat.size()]

func attack_player() -> void:
	if is_instance_valid(player_node) and not player_node.is_dead:
		can_attack = false
		player_node.take_damage(damage_amount)
		await get_tree().create_timer(attack_rate).timeout
		can_attack = true

func take_damage(amount: int) -> void:
	current_hp -= amount
	
	if health_bar:
		health_bar.update_hp(current_hp)
		
	if state_sekarang != State.KEJAR_PLAYER: 
		ganti_state(State.KEJAR_PLAYER)
		
	if current_hp <= 0: 
		die()

func die() -> void:
	print("Klitih Tewas!")
	EventBus.klitih_tewas.emit()
	queue_free()

func _on_sensor_mata_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage") and body != self: 
		ganti_state(State.KEJAR_PLAYER)

func _on_sensor_mata_body_exited(body: Node2D) -> void:
	if body.has_method("take_damage") and body != self:
		if wave_wajib_kejar: return
		ganti_state(State.PATROLI if daftar_koordinat.size() > 0 else State.DIAM)

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage") and body != self: 
		is_touching_player = true

func _on_hitbox_body_exited(body: Node2D) -> void:
	if body.has_method("take_damage") and body != self: 
		is_touching_player = false
		
func lepas_target_senter() -> void:
	if state_sekarang == State.KEJAR_PLAYER and not wave_wajib_kejar:
		if not is_touching_player: 
			ganti_state(State.PATROLI if daftar_koordinat.size() > 0 else State.DIAM)

func terancam_senter_player() -> void:
	if state_sekarang != State.KEJAR_PLAYER:
		ganti_state(State.KEJAR_PLAYER)
