extends Node2D


# ========================================
# REUE — INTRO CUTSCENE (PULANG KERJA -> MASUK RUMAH -> TIDUR -> STAGE 1)
# ========================================

@export_file("*.tscn") var next_scene_path: String = "res://scene/stage_1.tscn"
@export var walk_speed_outside: float = 128.0
@export var walk_speed_inside: float = 112.0

@export var outside_modulate: Color = Color(0.68, 0.72, 0.84, 1.0)
@export var room_lit_modulate: Color = Color(0.86, 0.82, 0.78, 1.0)
@export var room_sleep_modulate: Color = Color(0.28, 0.31, 0.44, 1.0)

var is_skipping: bool = false
var is_changing_scene: bool = false


# ========================================
# NODE REFERENCES
# ========================================

@onready var player: CharacterBody2D = $Player
@onready var player_camera: Camera2D = $Player/Camera2D
@onready var stage_modulate: CanvasModulate = $StageModulate
@onready var front_door_light: CanvasItem = get_node_or_null("IntroMap/OutsidePlaceholder/FrontDoorOpenLight") as CanvasItem
@onready var sleeping_yuza_visual: Node2D = get_node_or_null("IntroMap/RoomPlaceholder/SleepingYuzaVisual") as Node2D

@onready var caption_label: Label = $CutsceneUI/CaptionLabel
@onready var skip_hint_label: Label = $CutsceneUI/SkipHintLabel
@onready var title_label: Label = $CutsceneUI/TitleLabel
@onready var fade_rect: ColorRect = $CutsceneUI/FadeRect

@onready var night_ambience: AudioStreamPlayer = $NightAmbiencePlayer
@onready var door_sfx: AudioStreamPlayer = $DoorSFXPlayer


# ========================================
# READY
# ========================================

func _ready() -> void:
	if player != null and player.has_method("set_cutscene_mode"):
		player.call("set_cutscene_mode", true)

	if front_door_light != null:
		front_door_light.visible = false

	if sleeping_yuza_visual != null:
		sleeping_yuza_visual.visible = false

	caption_label.text = ""
	title_label.modulate = Color(1.0, 1.0, 1.0, 0.0)
	title_label.visible = false
	skip_hint_label.text = "[Esc / Space] Lewati Intro"

	fade_rect.visible = true
	fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)

	if night_ambience != null and night_ambience.stream != null and not night_ambience.playing:
		night_ambience.play()

	run_intro_cutscene()


func _process(_delta: float) -> void:
	if is_skipping or is_changing_scene:
		return

	if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept"):
		skip_to_stage_1()


# ========================================
# CUTSCENE SEQUENCE
# ========================================

func run_intro_cutscene() -> void:
	# --- BAGIAN 1: JALAN PULANG DI LUAR RUMAH ---
	stage_modulate.color = outside_modulate
	player.visible = true
	player.position = Vector2(180.0, 524.0)
	set_player_pose(Vector2.RIGHT, false)
	apply_camera_limits(0, 0, 1280, 768)

	await fade_screen(0.0, 0.95)
	if is_skipping:
		return

	caption_label.text = "Malam yang sama. Pulang dari kerja."
	await wait_seconds(0.45)
	if is_skipping:
		return

	# Yuza berjalan menyusuri trotoar melewati lampu jalan
	await walk_player_to(Vector2(720.0, 524.0), walk_speed_outside)
	if is_skipping:
		return

	# Berhenti sebentar di depan jalur pintu rumah
	set_player_pose(Vector2.UP, false)
	await wait_seconds(0.42)
	if is_skipping:
		return

	# Berjalan menuju pintu depan
	await walk_player_to(Vector2(720.0, 446.0), walk_speed_outside * 0.9)
	if is_skipping:
		return

	set_player_pose(Vector2.UP, false)
	await wait_seconds(0.35)
	if is_skipping:
		return

	# Pintu terbuka, cahaya dalam rumah terlihat, Yuza masuk
	if door_sfx != null and door_sfx.stream != null:
		door_sfx.play()
	if front_door_light != null:
		front_door_light.visible = true

	await walk_player_to(Vector2(720.0, 412.0), walk_speed_outside * 0.85)
	if is_skipping:
		return

	caption_label.text = ""
	await fade_screen(1.0, 0.55)
	if is_skipping:
		return

	# --- BAGIAN 2: DI DALAM KAMAR KONTRAKAN YUZA ---
	if front_door_light != null:
		front_door_light.visible = false

	stage_modulate.color = room_lit_modulate
	player.position = Vector2(1984.0, 548.0)
	set_player_pose(Vector2.UP, false)
	apply_camera_limits(1536, 64, 2432, 704)

	await wait_seconds(0.25)
	if is_skipping:
		return

	await fade_screen(0.0, 0.75)
	if is_skipping:
		return

	caption_label.text = "Tidak ada siapa-siapa. Seperti biasa."
	await wait_seconds(0.45)
	if is_skipping:
		return

	# Yuza berjalan masuk ke tengah kamar
	await walk_player_to(Vector2(1984.0, 360.0), walk_speed_inside)
	if is_skipping:
		return

	# Menoleh sekilas ke arah laci di kiri
	set_player_pose(Vector2.LEFT, false)
	await wait_seconds(0.65)
	if is_skipping:
		return

	# Berjalan menuju tempat tidur di kanan
	await walk_player_to(Vector2(2092.0, 360.0), walk_speed_inside)
	if is_skipping:
		return

	await walk_player_to(Vector2(2092.0, 304.0), walk_speed_inside * 0.9)
	if is_skipping:
		return

	set_player_pose(Vector2.RIGHT, false)
	await wait_seconds(0.45)
	if is_skipping:
		return

	# --- BAGIAN 3: BERBARING & TERTIDUR MASUK KE MIMPI ---
	player.visible = false
	if sleeping_yuza_visual != null:
		sleeping_yuza_visual.visible = true

	caption_label.text = ""

	# Lampu kamar padam perlahan dan kamera mendekat pelan ke tempat tidur
	var sleep_tween: Tween = create_tween()
	sleep_tween.set_parallel(true)
	sleep_tween.tween_property(stage_modulate, "color", room_sleep_modulate, 1.2)
	sleep_tween.tween_property(player, "position", Vector2(2202.0, 286.0), 1.6)
	if is_instance_valid(player_camera):
		sleep_tween.tween_property(player_camera, "zoom", Vector2(1.14, 1.14), 2.2)

	await wait_seconds(1.25)
	if is_skipping:
		return

	caption_label.text = "Mimpi yang sama mulai datang lagi..."
	await wait_seconds(1.85)
	if is_skipping:
		return

	caption_label.text = ""
	skip_hint_label.visible = false
	await fade_screen(1.0, 1.35)
	if is_skipping:
		return

	# Judul singkat REue di kegelapan sebelum masuk Stage 1
	title_label.visible = true
	var title_in: Tween = create_tween()
	title_in.tween_property(title_label, "modulate:a", 1.0, 0.85)
	await title_in.finished
	if is_skipping:
		return

	await wait_seconds(1.1)
	if is_skipping:
		return

	var title_out: Tween = create_tween()
	title_out.tween_property(title_label, "modulate:a", 0.0, 0.75)
	await title_out.finished
	if is_skipping:
		return

	go_to_stage_1()


# ========================================
# CUTSCENE HELPERS
# ========================================

func set_player_pose(dir: Vector2, walking: bool) -> void:
	if player != null and player.has_method("set_cutscene_pose"):
		player.call("set_cutscene_pose", dir, walking, 0.72)


func walk_player_to(target_pos: Vector2, speed: float) -> void:
	var delta_vec: Vector2 = target_pos - player.position
	var distance: float = delta_vec.length()
	if distance < 1.0:
		return

	var dir: Vector2 = delta_vec / distance
	var duration: float = distance / maxf(speed, 10.0)
	set_player_pose(dir, true)

	var tween: Tween = create_tween()
	tween.tween_property(player, "position", target_pos, duration)
	await tween.finished

	if not is_skipping:
		set_player_pose(dir, false)


func fade_screen(target_alpha: float, duration: float) -> void:
	fade_rect.visible = true
	var tween: Tween = create_tween()
	tween.tween_property(fade_rect, "color:a", clampf(target_alpha, 0.0, 1.0), maxf(duration, 0.05))
	await tween.finished
	if target_alpha <= 0.005 and not is_skipping:
		fade_rect.visible = false


func wait_seconds(sec: float) -> void:
	await get_tree().create_timer(maxf(sec, 0.01)).timeout


func apply_camera_limits(left: int, top: int, right: int, bottom: int) -> void:
	if not is_instance_valid(player_camera):
		return
	player_camera.limit_left = left
	player_camera.limit_top = top
	player_camera.limit_right = right
	player_camera.limit_bottom = bottom
	player_camera.zoom = Vector2.ONE
	player_camera.reset_smoothing()


func skip_to_stage_1() -> void:
	if is_skipping or is_changing_scene:
		return

	is_skipping = true
	caption_label.text = ""
	skip_hint_label.visible = false
	title_label.visible = false
	fade_rect.visible = true

	var tween: Tween = create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, 0.35)
	await tween.finished

	go_to_stage_1()


func go_to_stage_1() -> void:
	if is_changing_scene:
		return

	if next_scene_path.is_empty() or not ResourceLoader.exists(next_scene_path):
		push_error("IntroCutscene: Target scene not found: " + next_scene_path)
		return

	is_changing_scene = true
	print("IntroCutscene: Entering ", next_scene_path)
	get_tree().change_scene_to_file(next_scene_path)
