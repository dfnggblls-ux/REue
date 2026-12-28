extends Control


# ========================================
# REUE — ENDING SEQUENCE (OPEN / AMBIGUOUS ENDING)
# ========================================

@export_file("*.tscn") var replay_scene_path: String = "res://scene/stage_1.tscn"
@export var fade_duration: float = 0.65
@export var slide_textures: Array[Texture2D] = []
@export_multiline var slide_captions: Array[String] = [
	"Cahaya dari pintu menuntun Yuza masuk ke kamar itu lagi.",
	"Potongan yang sama terulang. Piring pecah. Suara yang kabur. Lalu hening.",
	"Yuza membuka mata di kamarnya. Tidak panik. Hanya pagi yang sama lagi.",
	"Sebelum berangkat bekerja, pandangannya berhenti pada sebuah pisau di atas laci.",
	"Cahaya pagi masuk dari celah pintu yang sedikit terbuka. Yuza menoleh ke arah cahaya itu."
]

var current_beat: int = 0
var is_transitioning: bool = false
var anim_time: float = 0.0
var is_final_title: bool = false


# ========================================
# NODE REFERENCES
# ========================================

@onready var artwork_rect: TextureRect = $ArtworkRect
@onready var caption_label: Label = $CaptionPanel/CaptionLabel
@onready var hint_label: Label = $HintLabel
@onready var title_box: VBoxContainer = $TitleBox
@onready var replay_button: Button = $TitleBox/ReplayButton
@onready var fade_rect: ColorRect = $FadeRect
@onready var ending_ambience: AudioStreamPlayer = $EndingAmbiencePlayer


# ========================================
# READY
# ========================================

func _ready() -> void:
	replay_button.pressed.connect(_on_replay_pressed)
	title_box.visible = false
	artwork_rect.visible = false

	if ending_ambience != null and ending_ambience.stream != null and not ending_ambience.playing:
		ending_ambience.play()

	apply_current_beat()
	play_fade_in()


func _process(delta: float) -> void:
	anim_time += delta
	queue_redraw()

	if is_transitioning or is_final_title:
		return

	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		advance_beat()


func _gui_input(event: InputEvent) -> void:
	if is_transitioning or is_final_title:
		return

	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event != null and mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
		advance_beat()


# ========================================
# BEAT TRANSITIONS
# ========================================

func play_fade_in() -> void:
	is_transitioning = true
	fade_rect.visible = true
	fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)

	var tween: Tween = create_tween()
	tween.tween_property(fade_rect, "color:a", 0.0, maxf(fade_duration, 0.1))
	await tween.finished

	fade_rect.visible = false
	is_transitioning = false


func advance_beat() -> void:
	if is_transitioning:
		return

	if current_beat >= slide_captions.size():
		return

	is_transitioning = true
	fade_rect.visible = true
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	var fade_out: Tween = create_tween()
	fade_out.tween_property(fade_rect, "color:a", 1.0, maxf(fade_duration * 0.75, 0.1))
	await fade_out.finished

	current_beat += 1
	apply_current_beat()

	var fade_in: Tween = create_tween()
	fade_in.tween_property(fade_rect, "color:a", 0.0, maxf(fade_duration * 0.85, 0.1))
	await fade_in.finished

	fade_rect.visible = false
	is_transitioning = false


func apply_current_beat() -> void:
	is_final_title = current_beat >= slide_captions.size()

	if current_beat < slide_textures.size() and slide_textures[current_beat] != null:
		artwork_rect.texture = slide_textures[current_beat]
		artwork_rect.visible = true
	else:
		artwork_rect.texture = null
		artwork_rect.visible = false

	if is_final_title:
		caption_label.text = ""
		hint_label.visible = false
		title_box.visible = true
		replay_button.grab_focus()
	else:
		caption_label.text = slide_captions[current_beat]
		hint_label.visible = true
		hint_label.text = "[E] / Klik untuk lanjut"
		title_box.visible = false

	queue_redraw()


func _on_replay_pressed() -> void:
	if is_transitioning:
		return

	if replay_scene_path.is_empty() or not ResourceLoader.exists(replay_scene_path):
		push_warning("EndingSequence: replay_scene_path not found: " + replay_scene_path)
		return

	is_transitioning = true
	fade_rect.visible = true
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	var tween: Tween = create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, maxf(fade_duration, 0.1))
	await tween.finished

	get_tree().change_scene_to_file(replay_scene_path)


# ========================================
# VISUAL PLACEHOLDER VIGNETTES (5 BEATS + TITLE)
# ========================================

func _draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y

	# Latar gelap dasar
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.035, 0.035, 0.045, 1.0))

	if artwork_rect.visible or is_final_title:
		return

	# Bingkai adegan di tengah layar
	var frame_w: float = minf(w * 0.72, 760.0)
	var frame_h: float = minf(h * 0.56, 360.0)
	var fx: float = (w - frame_w) * 0.5
	var fy: float = (h - frame_h) * 0.40
	var frame_rect: Rect2 = Rect2(fx, fy, frame_w, frame_h)

	match current_beat:
		0:
			draw_beat_glowing_door_bedroom(frame_rect)
		1:
			draw_beat_memory_recap(frame_rect)
		2:
			draw_beat_waking_numb(frame_rect)
		3:
			draw_beat_knife_on_drawer(frame_rect)
		4:
			draw_beat_open_light_ending(frame_rect)

	# Garis bingkai tipis
	draw_rect(frame_rect, Color(0.32, 0.32, 0.36, 0.75), false, 2.0)


func draw_beat_glowing_door_bedroom(r: Rect2) -> void:
	var pulse: float = 0.88 + 0.12 * sin(anim_time * 2.0)
	# Kamar gelap ayah
	draw_rect(r, Color(0.06, 0.06, 0.08, 1.0))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.65, r.size.x, r.size.y * 0.35), Color(0.09, 0.08, 0.10, 1.0))

	# Pintu bercahaya di kiri
	var door_x: float = r.position.x + r.size.x * 0.12
	var door_y: float = r.position.y + r.size.y * 0.22
	var door_w: float = 54.0
	var door_h: float = r.size.y * 0.46
	draw_rect(Rect2(door_x, door_y, door_w, door_h), Color(0.98, 0.95, 0.84, 0.92 * pulse))

	# Sinar cahaya menyapu lantai menuju siluet ranjang di kanan
	var beam: PackedVector2Array = PackedVector2Array([
		Vector2(door_x + door_w, door_y),
		Vector2(r.position.x + r.size.x * 0.72, r.position.y + r.size.y * 0.66),
		Vector2(r.position.x + r.size.x * 0.64, r.position.y + r.size.y * 0.92),
		Vector2(door_x + door_w, door_y + door_h)
	])
	draw_colored_polygon(beam, Color(0.98, 0.94, 0.80, 0.16 * pulse))

	# Siluet ranjang di sisi kanan
	var bed_x: float = r.position.x + r.size.x * 0.62
	var bed_y: float = r.position.y + r.size.y * 0.56
	draw_rect(Rect2(bed_x, bed_y, r.size.x * 0.28, 34.0), Color(0.14, 0.13, 0.16, 1.0))
	draw_rect(Rect2(bed_x + 12.0, bed_y - 14.0, r.size.x * 0.18, 16.0), Color(0.10, 0.09, 0.12, 1.0))


func draw_beat_memory_recap(r: Rect2) -> void:
	draw_rect(r, Color(0.07, 0.05, 0.06, 1.0))

	# Tiga panel memori retak: hangat -> piring pecah -> siluet diam
	var gap: float = 16.0
	var panel_w: float = (r.size.x - gap * 4.0) / 3.0
	var panel_h: float = r.size.y * 0.64
	var py: float = r.position.y + (r.size.y - panel_h) * 0.5

	# Panel 1: Masa kecil & bayangan botol
	var p1: Rect2 = Rect2(r.position.x + gap, py, panel_w, panel_h)
	draw_rect(p1, Color(0.12, 0.10, 0.11, 1.0))
	draw_rect(Rect2(p1.position.x + panel_w * 0.42, p1.position.y + panel_h * 0.35, 22.0, 56.0), Color(0.28, 0.38, 0.28, 0.85))
	draw_rect(Rect2(p1.position.x + panel_w * 0.46, p1.position.y + panel_h * 0.23, 12.0, 22.0), Color(0.28, 0.38, 0.28, 0.85))
	draw_rect(p1, Color(0.35, 0.28, 0.28, 0.7), false, 2.0)

	# Panel 2: Piring pecah di lantai
	var p2: Rect2 = Rect2(r.position.x + gap * 2.0 + panel_w, py, panel_w, panel_h)
	draw_rect(p2, Color(0.14, 0.09, 0.10, 1.0))
	var pc: Vector2 = p2.get_center()
	draw_circle(pc, 34.0, Color(0.84, 0.82, 0.78, 0.8))
	draw_line(pc + Vector2(-28, -14), pc + Vector2(26, 22), Color(0.12, 0.06, 0.08, 1.0), 3.0)
	draw_line(pc + Vector2(12, -30), pc + Vector2(-18, 28), Color(0.12, 0.06, 0.08, 1.0), 3.0)
	draw_rect(p2, Color(0.55, 0.24, 0.24, 0.8), false, 2.0)

	# Panel 3: Hening yang tertinggal
	var p3: Rect2 = Rect2(r.position.x + gap * 3.0 + panel_w * 2.0, py, panel_w, panel_h)
	draw_rect(p3, Color(0.08, 0.08, 0.10, 1.0))
	var sil_x: float = p3.position.x + panel_w * 0.38
	var sil_y: float = p3.position.y + panel_h * 0.36
	draw_rect(Rect2(sil_x, sil_y, 26.0, 44.0), Color(0.22, 0.22, 0.26, 0.95))
	draw_rect(Rect2(sil_x + 4.0, sil_y - 20.0, 18.0, 18.0), Color(0.26, 0.26, 0.30, 0.95))
	draw_rect(p3, Color(0.32, 0.34, 0.40, 0.75), false, 2.0)


func draw_beat_waking_numb(r: Rect2) -> void:
	# Kamar kontrakan abu-abu pagi hari yang monoton
	draw_rect(r, Color(0.14, 0.15, 0.18, 1.0))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.66, r.size.x, r.size.y * 0.34), Color(0.11, 0.12, 0.15, 1.0))

	# Jendela pagi pucat
	var win_rect: Rect2 = Rect2(r.position.x + r.size.x * 0.68, r.position.y + 38.0, 110.0, 88.0)
	draw_rect(win_rect, Color(0.45, 0.50, 0.56, 0.72))
	draw_rect(win_rect, Color(0.18, 0.19, 0.23, 1.0), false, 4.0)

	# Tempat tidur & Yuza dewasa duduk diam dengan ekspresi datar/kosong
	var bed_x: float = r.position.x + r.size.x * 0.14
	var bed_y: float = r.position.y + r.size.y * 0.60
	draw_rect(Rect2(bed_x, bed_y, 210.0, 48.0), Color(0.22, 0.24, 0.28, 1.0))
	draw_rect(Rect2(bed_x + 76.0, bed_y - 44.0, 30.0, 48.0), Color(0.32, 0.24, 0.26, 1.0))
	draw_rect(Rect2(bed_x + 80.0, bed_y - 68.0, 22.0, 22.0), Color(0.76, 0.68, 0.60, 1.0))
	draw_rect(Rect2(bed_x + 78.0, bed_y - 74.0, 26.0, 10.0), Color(0.48, 0.30, 0.16, 1.0))


func draw_beat_knife_on_drawer(r: Rect2) -> void:
	# Permukaan laci kayu di bayangan pagi
	draw_rect(r, Color(0.09, 0.09, 0.11, 1.0))
	var drawer_y: float = r.position.y + r.size.y * 0.48
	draw_rect(Rect2(r.position.x + 60.0, drawer_y, r.size.x - 120.0, r.size.y * 0.42), Color(0.18, 0.14, 0.12, 1.0))
	draw_rect(Rect2(r.position.x + 60.0, drawer_y, r.size.x - 120.0, 14.0), Color(0.24, 0.19, 0.16, 1.0))

	# Gagang & bilah pisau diam di atas laci
	var cx: float = r.position.x + r.size.x * 0.50
	var ky: float = drawer_y - 6.0
	var glint: float = 0.72 + 0.28 * sin(anim_time * 2.5)
	# Gagang gelap
	draw_rect(Rect2(cx - 88.0, ky - 10.0, 62.0, 18.0), Color(0.11, 0.10, 0.12, 1.0))
	# Bilah logam dingin
	var blade: PackedVector2Array = PackedVector2Array([
		Vector2(cx - 26.0, ky - 12.0),
		Vector2(cx + 96.0, ky - 4.0),
		Vector2(cx + 112.0, ky + 6.0),
		Vector2(cx - 26.0, ky + 8.0)
	])
	draw_colored_polygon(blade, Color(0.76 * glint, 0.80 * glint, 0.84 * glint, 0.95))
	draw_line(Vector2(cx - 24.0, ky - 10.0), Vector2(cx + 92.0, ky - 3.0), Color(0.96, 0.98, 1.0, 0.75 * glint), 2.0)


func draw_beat_open_light_ending(r: Rect2) -> void:
	var pulse: float = 0.92 + 0.08 * sin(anim_time * 1.6)
	draw_rect(r, Color(0.07, 0.07, 0.09, 1.0))

	# Celah pintu terbuka di kanan memancarkan cahaya hangat
	var slit_x: float = r.position.x + r.size.x * 0.82
	var slit_y: float = r.position.y + r.size.y * 0.12
	var slit_w: float = 28.0
	var slit_h: float = r.size.y * 0.78
	draw_rect(Rect2(slit_x, slit_y, slit_w, slit_h), Color(1.0, 0.96, 0.86, 0.96 * pulse))

	# Sinar cahaya menyentuh wajah Yuza yang menoleh ke kanan
	var light_beam: PackedVector2Array = PackedVector2Array([
		Vector2(slit_x, slit_y),
		Vector2(r.position.x + r.size.x * 0.24, r.position.y + r.size.y * 0.28),
		Vector2(r.position.x + r.size.x * 0.18, r.position.y + r.size.y * 0.92),
		Vector2(slit_x, slit_y + slit_h)
	])
	draw_colored_polygon(light_beam, Color(1.0, 0.95, 0.82, 0.20 * pulse))

	# Laci & bayangan pisau samar di sudut kiri (ambiguitas tetap dibiarkan)
	var side_x: float = r.position.x + r.size.x * 0.08
	var side_y: float = r.position.y + r.size.y * 0.72
	draw_rect(Rect2(side_x, side_y, 110.0, 52.0), Color(0.13, 0.11, 0.11, 0.95))
	draw_rect(Rect2(side_x + 30.0, side_y - 6.0, 44.0, 5.0), Color(0.55, 0.58, 0.64, 0.55))

	# Siluet Yuza di tengah menoleh ke arah cahaya pintu
	var yx: float = r.position.x + r.size.x * 0.44
	var yy: float = r.position.y + r.size.y * 0.50
	draw_rect(Rect2(yx - 16.0, yy, 34.0, 74.0), Color(0.22, 0.19, 0.22, 1.0))
	draw_rect(Rect2(yx - 12.0, yy - 32.0, 28.0, 28.0), Color(0.84, 0.78, 0.70, 1.0))
	# Bagian sisi kanan wajah disapu cahaya terang
	draw_rect(Rect2(yx + 4.0, yy - 32.0, 12.0, 28.0), Color(1.0, 0.95, 0.86, 0.78 * pulse))
	draw_rect(Rect2(yx - 14.0, yy - 38.0, 30.0, 11.0), Color(0.46, 0.30, 0.18, 1.0))
