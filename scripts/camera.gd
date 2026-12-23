
extends Camera2D


# ========================================
# SCREEN SHAKE SETTINGS
# ========================================

@export var shake_enabled: bool = true

@export var normal_shake_strength: float = 2.0
@export var heavy_shake_strength: float = 5.0

@export var normal_shake_duration: float = 0.1
@export var heavy_shake_duration: float = 0.18

var base_offset: Vector2 = Vector2.ZERO
var shake_tween: Tween


# ========================================
# READY
# ========================================

func _ready() -> void:

	base_offset = offset
	reset_smoothing()


# ========================================
# COMBAT SHAKE
# ========================================

func combat_shake(is_heavy: bool) -> void:

	if not shake_enabled:
		return

	if is_heavy:

		shake(
			heavy_shake_strength,
			heavy_shake_duration
		)

	else:

		shake(
			normal_shake_strength,
			normal_shake_duration
		)


# ========================================
# SCREEN SHAKE
# ========================================

func shake(strength: float, duration: float) -> void:

	if strength <= 0.0 or duration <= 0.0:
		return

	# Hentikan efek shake sebelumnya
	if shake_tween and shake_tween.is_valid():
		shake_tween.kill()

	# Mulai getaran
	update_shake(strength)

	# Kurangi kekuatan getaran secara bertahap
	shake_tween = create_tween()

	shake_tween.set_process_mode(
		Tween.TWEEN_PROCESS_PHYSICS
	)

	shake_tween.set_trans(Tween.TRANS_QUAD)
	shake_tween.set_ease(Tween.EASE_OUT)

	shake_tween.tween_method(
		update_shake,
		strength,
		0.0,
		duration
	)

	shake_tween.tween_callback(reset_shake)


# ========================================
# UPDATE SHAKE OFFSET
# ========================================

func update_shake(strength: float) -> void:

	var random_offset := Vector2(
		randf_range(-strength, strength),
		randf_range(-strength, strength)
	)

	offset = base_offset + random_offset.round()


# ========================================
# RESET CAMERA OFFSET
# ========================================

func reset_shake() -> void:

	offset = base_offset
