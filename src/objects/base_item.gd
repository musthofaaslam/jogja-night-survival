extends Area2D

enum TipeItem { BATERAI, BATU_KETAPEL, VEST, ENERGY_DRINK, MEDKIT }

@export var tipe_item: TipeItem = TipeItem.BATERAI
@export var jumlah_nilai: int = 20 # Jumlah amunisi, HP, atau baterai yang dipulihkan
@export var tekstur_item: Array[Texture2D] = []
@export var durasi_hangus: float = 15.0 # Item akan hilang otomatis dalam 15 detik jika dicuekin

@onready var sprite: Sprite2D = $Sprite2D
# 1. Ambil referensi node cahaya yang ada di scene base_item.tscn kamu po
@onready var light_item: PointLight2D = $PointLight2D

var waktu_berjalan: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_sesuaikan_visual_item()
	
	# --- TIMER HANGUS AGAR TIDAK MENUMPUK ---
	var timer_hangus = get_tree().create_timer(durasi_hangus)
	timer_hangus.timeout.connect(func(): queue_free())

func _process(delta: float) -> void:
	# --- 2. LOGIKA KEDIPAN DINAMIS (PULSING LIGHT) ---
	if light_item and light_item.enabled:
		waktu_berjalan += delta * 4.0 # Kecepatan kedipan gambar item
		# Energi cahaya akan naik-turun secara halus antara 0.3 sampai 0.7
		light_item.energy = 0.5 + (sin(waktu_berjalan) * 0.2)

func _sesuaikan_visual_item() -> void:
	# --- 3. LOGIKA MENGUBAH WARNA LIGHT SESUAI TIPE ITEM ---
	if light_item:
		match tipe_item:
			TipeItem.BATERAI: 
				light_item.color = Color.GREEN
			TipeItem.BATU_KETAPEL: 
				light_item.color = Color.WHITE # Batu ketapel pakai cahaya putih terang biasa po
			TipeItem.VEST: 
				light_item.color = Color.CYAN # Rompi pelindung pakai biru muda/sian
			TipeItem.ENERGY_DRINK: 
				light_item.color = Color.ORANGE
			TipeItem.MEDKIT: 
				light_item.color = Color.RED

	# Pastikan Array tekstur sudah diisi di Inspector agar tidak error
	if tekstur_item.size() > tipe_item and tekstur_item[tipe_item] != null:
		sprite.texture = tekstur_item[tipe_item]
	else:
		_fallback_warna()
		
func _fallback_warna() -> void:
	match tipe_item:
		TipeItem.BATERAI: modulate = Color.GREEN
		TipeItem.BATU_KETAPEL: modulate = Color.GRAY
		TipeItem.VEST: modulate = Color.BLUE
		TipeItem.ENERGY_DRINK: modulate = Color.ORANGE
		TipeItem.MEDKIT: modulate = Color.RED
		
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		match tipe_item:
			TipeItem.BATERAI:
				if body.has_method("tambah_baterai"): body.tambah_baterai(jumlah_nilai)
			TipeItem.BATU_KETAPEL:
				if body.has_method("tambah_amunisi"): body.tambah_amunisi(jumlah_nilai)
			TipeItem.VEST:
				if body.has_method("tambah_armor"): body.tambah_armor(jumlah_nilai)
			TipeItem.ENERGY_DRINK:
				if body.has_method("tambah_stamina"): body.tambah_stamina(jumlah_nilai)
			TipeItem.MEDKIT:
				if body.has_method("tambah_health"): body.tambah_health(jumlah_nilai)
		
		print("Item ", TipeItem.keys()[tipe_item], " berhasil diambil!")
		queue_free()
