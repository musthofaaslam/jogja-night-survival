extends Node

# Sinyal Alur Game
signal game_started
signal game_victory(stats: Dictionary)
signal game_over(stats: Dictionary)     # Khusus dipanggil Main untuk menyuruh UI muncul

# Sinyal Fisika Internal (Pemisah Utama!)
signal player_died                     # Khusus dipicu Player saat HP-nya = 0 po!

# Sinyal Statistik
signal peluru_ditembakkan
signal peluru_kena_musuh
signal klitih_tewas
