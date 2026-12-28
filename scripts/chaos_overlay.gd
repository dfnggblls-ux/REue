extends Control


# ========================================
# PSYCHO HEARTBEAT & CHAOS SCREEN OVERLAY (STAGE 4)
# ========================================

var chaos_intensity: float = 0.0
var heartbeat_pulse: float = 0.0
var glitch_time: float = 0.0


func set_chaos_state(intensity: float, pulse: float, time_val: float) -> void:
	chaos_intensity = clampf(intensity, 0.0, 1.0)
	heartbeat_pulse = clampf(pulse, 0.0, 1.0)
	glitch_time = time_val
	visible = chaos_intensity > 0.005 or heartbeat_pulse > 0.005
	if visible:
		queue_redraw()


func _draw() -> void:
	if chaos_intensity <= 0.005 and heartbeat_pulse <= 0.005:
		return

	var vp_size: Vector2 = get_viewport_rect().size
	var w: float = vp_size.x
	var h: float = vp_size.y

	# 1. Selimut warna merah-gelap berdenyut mengikuti detak jantung
	var wash_alpha: float = chaos_intensity * 0.10 + heartbeat_pulse * (0.14 + chaos_intensity * 0.14)
	draw_rect(
		Rect2(0.0, 0.0, w, h),
		Color(0.55, 0.04, 0.07, clampf(wash_alpha, 0.0, 0.42))
	)

	# 2. Vignette tepi layar yang menyempit/mengembang seperti detak jantung psycho
	var border_thickness: float = 52.0 + chaos_intensity * 48.0 + heartbeat_pulse * 42.0
	var layers: int = 5
	for i in range(layers):
		var frac: float = float(i + 1) / float(layers)
		var thick: float = border_thickness * frac
		var edge_alpha: float = (1.0 - frac * 0.72) * (0.18 + chaos_intensity * 0.22 + heartbeat_pulse * 0.24)
		var col: Color = Color(0.12, 0.01, 0.03, clampf(edge_alpha, 0.0, 0.55))

		# Atas, Bawah, Kiri, Kanan
		draw_rect(Rect2(0.0, 0.0, w, thick), col)
		draw_rect(Rect2(0.0, h - thick, w, thick), col)
		draw_rect(Rect2(0.0, 0.0, thick, h), col)
		draw_rect(Rect2(w - thick, 0.0, thick, h), col)

	# 3. Garis gangguan/static halus saat detak jantung memuncak
	if heartbeat_pulse > 0.25 or chaos_intensity > 0.45:
		var line_count: int = 4 + int(chaos_intensity * 6.0)
		for j in range(line_count):
			var seed_val: float = sin(glitch_time * 31.0 + float(j) * 19.7)
			var y_pos: float = fposmod(absf(seed_val) * h * 1.7 + float(j) * 97.0, h)
			var line_alpha: float = (0.06 + heartbeat_pulse * 0.14) * clampf(chaos_intensity + 0.3, 0.0, 1.0)
			draw_rect(
				Rect2(0.0, y_pos, w, 2.0),
				Color(0.9, 0.2, 0.25, line_alpha)
			)
