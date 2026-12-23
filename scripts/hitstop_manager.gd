
extends Node


var is_hitstop_active: bool = false


func freeze(duration: float = 0.05,
		time_scale: float = 0.05) -> void:

	# Mencegah hitstop bertumpuk
	if is_hitstop_active:
		return

	is_hitstop_active = true

	# Simpan kecepatan game sebelumnya
	var previous_time_scale: float = Engine.time_scale

	# Perlambat waktu permainan
	Engine.time_scale = time_scale

	# Tunggu menggunakan waktu nyata
	await get_tree().create_timer(
		duration,
		true,
		false,
		true
	).timeout

	# Kembalikan kecepatan permainan
	Engine.time_scale = previous_time_scale

	is_hitstop_active = false
