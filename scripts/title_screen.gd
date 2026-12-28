extends Control


# ========================================
# REUE — TITLE SCREEN (MENU JUDUL)
# ========================================

@export_file("*.tscn") var start_scene_path: String = "res://scene/intro_cutscene.tscn"
@export var fade_duration: float = 0.65
@export var show_stage_select: bool = true

@export_group("Custom Visuals")
@export var background_texture: Texture2D = null
@export var animated_background_frames: SpriteFrames = null
@export var title_logo_texture: Texture2D = null
@export var show_code_door_effects: bool = true
@export var show_dust_particles: bool = true

var is_transitioning: bool = false
var anim_time: float = 0.0
var dust_seeds: Array[float] = [0.12, 0.27, 0.41, 0.56, 0.68, 0.79, 0.88, 0.95, 0.19, 0.34, 0.62, 0.74]


# ========================================
# NODE REFERENCES
# ========================================

@onready var background_art: TextureRect = $BackgroundArt
@onready var animated_background: AnimatedSprite2D = $AnimatedBackground
@onready var title_logo_rect: TextureRect = $MenuLayout/TitleLogoRect
@onready var title_label: Label = $MenuLayout/TitleLabel
@onready var main_buttons: VBoxContainer = $MenuLayout/MainButtons
@onready var start_button: Button = $MenuLayout/MainButtons/StartButton
@onready var stage_select_button: Button = $MenuLayout/MainButtons/StageSelectButton
@onready var quit_button: Button = $MenuLayout/MainButtons/QuitButton

@onready var stage_panel: PanelContainer = $StageSelectOverlay
@onready var stage_buttons_box: VBoxContainer = $StageSelectOverlay/Margin/StageVBox/StageButtons
@onready var close_stage_button: Button = $StageSelectOverlay/Margin/StageVBox/BackButton

@onready var fade_rect: ColorRect = $FadeRect
@onready var menu_music: AudioStreamPlayer = $MenuMusicPlayer
@onready var hover_sfx: AudioStreamPlayer = $HoverSFXPlayer
@onready var select_sfx: AudioStreamPlayer = $SelectSFXPlayer


# ========================================
# READY
# ========================================

func _ready() -> void:
	setup_custom_visuals()
	resized.connect(update_animated_background_fit)

	stage_select_button.visible = show_stage_select
	stage_panel.visible = false

	start_button.pressed.connect(_on_start_pressed)
	stage_select_button.pressed.connect(_on_stage_select_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	close_stage_button.pressed.connect(_on_close_stage_select_pressed)

	connect_button_hover(start_button)
	connect_button_hover(stage_select_button)
	connect_button_hover(quit_button)
	connect_button_hover(close_stage_button)

	setup_stage_select_buttons()

	if menu_music != null and menu_music.stream != null and not menu_music.playing:
		menu_music.play()

	start_button.grab_focus()
	play_fade_in()


func setup_custom_visuals() -> void:
	if animated_background_frames != null:
		animated_background.sprite_frames = animated_background_frames

	var has_anim_bg: bool = animated_background.sprite_frames != null and animated_background.sprite_frames.get_animation_names().size() > 0
	if has_anim_bg:
		animated_background.visible = true
		var anim_names: PackedStringArray = animated_background.sprite_frames.get_animation_names()
		var target_anim: StringName = &"default" if animated_background.sprite_frames.has_animation(&"default") else StringName(anim_names[0])
		animated_background.play(target_anim)
		background_art.visible = false
		update_animated_background_fit()
	elif background_texture != null:
		animated_background.visible = false
		background_art.texture = background_texture
		background_art.visible = true
	else:
		animated_background.visible = false
		background_art.visible = false

	if title_logo_texture != null:
		title_logo_rect.texture = title_logo_texture
		title_logo_rect.visible = true
		title_label.visible = false
	else:
		title_logo_rect.visible = false
		title_label.visible = true


func update_animated_background_fit() -> void:
	if not animated_background.visible or animated_background.sprite_frames == null:
		return

	var anim_name: StringName = animated_background.animation
	if not animated_background.sprite_frames.has_animation(anim_name):
		return
	if animated_background.sprite_frames.get_frame_count(anim_name) <= 0:
		return

	var frame_tex: Texture2D = animated_background.sprite_frames.get_frame_texture(anim_name, 0)
	if frame_tex == null:
		return

	var tex_size: Vector2 = frame_tex.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return

	var vp_size: Vector2 = get_viewport_rect().size
	var scale_factor: float = maxf(vp_size.x / tex_size.x, vp_size.y / tex_size.y)
	animated_background.position = vp_size * 0.5
	animated_background.scale = Vector2(scale_factor, scale_factor)


func _process(delta: float) -> void:
	anim_time += delta

	# Nafas cahaya halus pada judul REue
	var title_pulse: float = 0.88 + 0.12 * sin(anim_time * 1.4)
	if title_label.visible:
		title_label.modulate = Color(1.0, 0.98, 0.95, title_pulse)
	if title_logo_rect.visible:
		title_logo_rect.modulate = Color(1.0, 1.0, 1.0, title_pulse)

	if stage_panel.visible and not is_transitioning and Input.is_action_just_pressed("ui_cancel"):
		_on_close_stage_select_pressed()

	queue_redraw()


# ========================================
# STAGE SELECT PANEL (UNTUK TES & REPLAY CEPAT)
# ========================================

func setup_stage_select_buttons() -> void:
	var entries: Array[Dictionary] = [
		{"label": "Intro Cutscene", "path": "res://scene/intro_cutscene.tscn"},
		{"label": "Stage 1 — Childhood Isolation", "path": "res://scene/stage_1.tscn"},
		{"label": "Stage 2 — Hermit Crab Boss", "path": "res://scene/stage_2.tscn"},
		{"label": "Stage 3 — Giant Hand Boss", "path": "res://scene/stage_3.tscn"},
		{"label": "Stage 4 — Mother", "path": "res://scene/stage_4.tscn"},
		{"label": "Stage 5 — Father (Final Boss)", "path": "res://scene/stage_5.tscn"},
		{"label": "Ending Sequence", "path": "res://scene/ending_sequence.tscn"}
	]

	for item in entries:
		var btn_label: String = str(item["label"])
		var target_path: String = str(item["path"])
		var btn: Button = Button.new()
		btn.text = btn_label
		btn.custom_minimum_size = Vector2(300.0, 36.0)
		btn.pressed.connect(func() -> void: _on_stage_entry_pressed(target_path))
		connect_button_hover(btn)
		stage_buttons_box.add_child(btn)


func connect_button_hover(btn: Button) -> void:
	btn.mouse_entered.connect(_on_button_hovered)
	btn.focus_entered.connect(_on_button_hovered)


func _on_button_hovered() -> void:
	if hover_sfx != null and hover_sfx.stream != null:
		hover_sfx.play()


func play_select_sfx() -> void:
	if select_sfx != null and select_sfx.stream != null:
		select_sfx.play()


# ========================================
# BUTTON HANDLERS
# ========================================

func _on_start_pressed() -> void:
	if is_transitioning:
		return
	play_select_sfx()
	transition_to_scene(start_scene_path)


func _on_stage_select_pressed() -> void:
	if is_transitioning:
		return
	play_select_sfx()
	stage_panel.visible = true
	main_buttons.visible = false
	close_stage_button.grab_focus()


func _on_close_stage_select_pressed() -> void:
	if is_transitioning:
		return
	play_select_sfx()
	stage_panel.visible = false
	main_buttons.visible = true
	stage_select_button.grab_focus()


func _on_stage_entry_pressed(target_path: String) -> void:
	if is_transitioning:
		return
	play_select_sfx()
	transition_to_scene(target_path)


func _on_quit_pressed() -> void:
	if is_transitioning:
		return

	is_transitioning = true
	play_select_sfx()
	fade_rect.visible = true
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	var tween: Tween = create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, 0.4)
	await tween.finished

	get_tree().quit()


# ========================================
# FADE TRANSITIONS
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


func transition_to_scene(scene_path: String) -> void:
	if is_transitioning:
		return

	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_error("TitleScreen: Scene not found: " + scene_path)
		return

	is_transitioning = true
	fade_rect.visible = true
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	var tween: Tween = create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, maxf(fade_duration, 0.1))
	await tween.finished

	get_tree().change_scene_to_file(scene_path)


# ========================================
# BACKGROUND ATMOSPHERE (PINTU BERCAHAYA & DEBU HALUS)
# ========================================

func _draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y

	# 1. Latar malam gelap tenang
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.035, 0.038, 0.052, 1.0))

	var has_custom_bg: bool = background_art.visible or animated_background.visible
	var pulse: float = 0.88 + 0.12 * sin(anim_time * 1.35)

	if not has_custom_bg and show_code_door_effects:
		# 2. Lantai gelap samar di sepertiga bawah
		var floor_y: float = h * 0.72
		draw_rect(Rect2(0.0, floor_y, w, h - floor_y), Color(0.055, 0.055, 0.070, 1.0))

		# 3. Celah pintu bercahaya di sisi kanan (simbol mimpi & pintu terbuka REue)
		var door_x: float = w * 0.74
		var door_top: float = h * 0.18
		var door_w: float = 26.0
		var door_h: float = floor_y - door_top

		# Bingkai pintu gelap
		draw_rect(Rect2(door_x - 8.0, door_top - 8.0, door_w + 54.0, door_h + 8.0), Color(0.075, 0.075, 0.095, 1.0))
		draw_rect(Rect2(door_x + door_w, door_top, 38.0, door_h), Color(0.05, 0.05, 0.065, 1.0))

		# Celah cahaya hangat
		draw_rect(Rect2(door_x, door_top, door_w, door_h), Color(0.98, 0.94, 0.82, 0.88 * pulse))

		# Sinar lembut melintang lantai ke arah kiri
		var beam: PackedVector2Array = PackedVector2Array([
			Vector2(door_x, door_top),
			Vector2(w * 0.22, floor_y),
			Vector2(w * 0.12, h),
			Vector2(door_x + door_w, floor_y)
		])
		draw_colored_polygon(beam, Color(0.98, 0.93, 0.78, 0.09 * pulse))

		# Pancaran halo lembut di sekitar celah pintu
		draw_circle(Vector2(door_x + door_w * 0.5, door_top + door_h * 0.5), 140.0 * pulse, Color(0.98, 0.94, 0.82, 0.06))
		draw_circle(Vector2(door_x + door_w * 0.5, door_top + door_h * 0.5), 74.0 * pulse, Color(0.98, 0.95, 0.84, 0.09))

	# 4. Partikel debu pixel melayang pelan (opsional di atas custom background juga)
	if show_dust_particles and (not has_custom_bg or show_code_door_effects):
		for i in range(dust_seeds.size()):
			var s: float = dust_seeds[i]
			var px: float = w * (0.28 + s * 0.48) + sin(anim_time * (0.45 + s * 0.4) + float(i) * 2.1) * 18.0
			var py: float = fposmod(h * (0.22 + s * 0.65) - anim_time * (6.0 + s * 8.0), h * 0.74) + h * 0.14
			var alpha: float = (0.18 + 0.25 * sin(anim_time * 1.5 + float(i))) * pulse
			draw_rect(Rect2(px, py, 3.0, 3.0), Color(0.96, 0.93, 0.84, clampf(alpha, 0.05, 0.48)))

	# 5. Vignette tepi halus
	if not has_custom_bg:
		var edge_col: Color = Color(0.015, 0.015, 0.022, 0.48)
		draw_rect(Rect2(0.0, 0.0, w, 44.0), edge_col)
		draw_rect(Rect2(0.0, h - 52.0, w, 52.0), edge_col)
