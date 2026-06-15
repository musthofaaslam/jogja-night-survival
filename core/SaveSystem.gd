extends Node

# Jalur aman penyimpanan lokal di laptop Lenovomu
const SAVE_PATH = "user://save_survival.cfg"

# Variabel memori internal yang menampung rekor sepanjang masa
var rekor_kill: int = 0
var rekor_akurasi: float = 0.0
var sedang_restart: bool = false

func _ready() -> void:
	# Otomatis membaca data lama saat game pertama kali dibuka
	muat_game()

# --- FUNGSI SAVE (MENYIMPAN DATA) ---
func simpan_game(kill_baru: int, akurasi_baru: float) -> void:
	var config = ConfigFile.new()
	
	# Perbarui nilai di memori internal script
	rekor_kill = kill_baru
	rekor_akurasi = akurasi_baru
	
	# Masukkan data ke dalam struktur file .cfg po
	config.set_value("RekorTerbaik", "kill_klitih", rekor_kill)
	config.set_value("RekorTerbaik", "akurasi_tembakan", rekor_akurasi)
	
	# Tulis file secara fisik ke SSD/HDD laptop
	var error = config.save(SAVE_PATH)
	if error == OK:
		print("MEMORI: Rekor baru berhasil dikunci ke lokal!")
	else:
		print("MEMORI ERROR: Gagal menulis file save game!")

# --- FUNGSI LOAD (MEMBACA DATA) ---
func muat_game() -> void:
	var config = ConfigFile.new()
	var error = config.load(SAVE_PATH)
	
	# Jika file belum ada (pemain baru), biarkan nilainya tetap 0
	if error != OK:
		print("MEMORI: Belum ada file save. Menggunakan data default (0).")
		return
		
	# Jika file ditemukan, baca nilainya po
	rekor_kill = config.get_value("RekorTerbaik", "kill_klitih", 0)
	rekor_akurasi = config.get_value("RekorTerbaik", "akurasi_tembakan", 0.0)
	print("MEMORI: Berhasil memuat rekor lama. High Score Kill: ", rekor_kill, " | Akurasi: ", rekor_akurasi, "%")

# --- FUNGSI PENENTU PANGKAT (LOGIKA TABEL KITA KEMARIN) ---
func dapatkan_pangkat_lokal() -> String:
	if rekor_kill == 0:
		return "Warga Sipil Penakut"
		
	if rekor_kill >= 31:
		if rekor_akurasi >= 70.0: return "LEGENDA JOGJA NIGHT"
		else: return "Warga Teladan Sleman"
		
	elif rekor_kill >= 16:
		if rekor_akurasi >= 60.0: return "Kretekus Survivalist"
		else: return "Penguasa Jalanan Brutal"
		
	else: # Rentang kill 1 - 15
		if rekor_akurasi >= 50.0: return "Penembak Jitu Ronda"
		else: return "Ronda Amatir"
