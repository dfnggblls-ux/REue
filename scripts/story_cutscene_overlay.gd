extends CanvasLayer

signal cutscene_started
signal cutscene_finished


# ========================================
# POST-BOSS / STAGE-CLEAR CUTSCENE OVERLAY
# Tinggal masukkan gambar PNG ke Slide Images & ubah Slide Texts di Inspector
# ========================================

@export var enabled: bool = true
@export var cutscene_title: String = ""
@export var slide_images: Array[Texture2D] = [null, null]
@export_multiline var slide_texts: PackedStringArray = PackedStringArray()
@export var hold_before_open: float = 0.85
@export var fade_duration: float = 0.45
@export var allow_skip: bool = true
@export var show_placeholder_if_empty: bool = true

var is_playing: bool = false
var is_transitioning: bool = false
var current_slide: int = 0
var total_slides: int = 0
var anim_time: float = 0.0
var locked_player: Node = null
var pending_unlock_portal: Node2D = null


# ========================================
# NODE REFERENCES
# ========================================

@onready var root_control: Control = $CutsceneRoot
@onready var stage_tag_label: Label = $CutsceneRoot/StageTagLabel
@onready var artwork_rect: TextureRect = $CutsceneRoot/ArtworkFrame/ArtworkRect
@onready var placeholder_panel: PanelContainer = $CutsceneRoot/ArtworkFrame/PlaceholderBox
@onready var placeholder_label: Label = $CutsceneRoot/ArtworkFrame/PlaceholderBox/PlaceholderLabel
@onready var caption_label: Label = $CutsceneRoot/CaptionPanel/Margin/CaptionLabel
@onready var page_label: Label = $CutsceneRoot/PageLabel
@onready var hint_label: Label = $CutsceneRoot/HintLabel
@onready var fade_rect: ColorRect = $CutsceneRoot/FadeRect
@onready var cutscene_music: AudioStreamPlayer = $CutsceneMusicPlayer
@onready var slide_sfx: AudioStreamPlayer = $SlideSFXPlayer


# ========================================
# READY
# ========================================

func _ready() -> void:
	visible = false
	root_control.visible = false
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)


func _process(delta: float) -> void:
	if not is_playing:
		return

	anim_time += delta
	if is_transitioning:
		return

	if allow_skip and Input.is_action_just_pressed("ui_cancel"):
		finish_cutscene()
		return

	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		advance_slide()


func _on_root_gui_input(event: InputEvent) -> void:
	if not is_playing or is_transitioning:
		return

	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event != null and mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
		advance_slide()


# ========================================
# PUBLIC ENTRYPOINT
# ========================================

func has_content() -> bool:
	return enabled and maxi(slide_images.size(), slide_texts.size()) > 0


func play_then_unlock_portal(player_node: Node, portal_node: Node2D) -> void:
	if is_playing:
		return

	if not has_content() or (is_instance_valid(player_node) and player_node.get("is_dead") == true):
		unlock_portal(portal_node)
		cutscene_finished.emit()
		return

	pending_unlock_portal = portal_node
	play_cutscene(player_node)


func unlock_portal(portal_node: Node2D) -> void:
	if not is_instance_valid(portal_node):
		return
	portal_node.visible = true
	portal_node.process_mode = Node.PROCESS_MODE_INHERIT
	print("StagePortal UNLOCKED after cutscene!")


func play_cutscene(player_node: Node = null) -> void:
	if is_playing:
		return

	total_slides = maxi(slide_images.size(), slide_texts.size())
	if not enabled or total_slides <= 0:
		cutscene_finished.emit()
		return

	locked_player = player_node
	if is_instance_valid(locked_player) and locked_player.has_method("set_cutscene_mode"):
		locked_player.call("set_cutscene_mode", true)

	is_playing = true
	is_transitioning = true
	current_slide = 0
	cutscene_started.emit()

	if hold_before_open > 0.0:
		await get_tree().create_timer(hold_before_open).timeout

	visible = true
	root_control.visible = true
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	if not root_control.gui_input.is_connected(_on_root_gui_input):
		root_control.gui_input.connect(_on_root_gui_input)

	fade_rect.visible = true
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	var fade_to_black: Tween = create_tween()
	fade_to_black.tween_property(fade_rect, "color:a", 1.0, maxf(fade_duration, 0.1))
	await fade_to_black.finished

	if cutscene_music != null and cutscene_music.stream != null and not cutscene_music.playing:
		cutscene_music.play()

	apply_slide(current_slide)

	var fade_in: Tween = create_tween()
	fade_in.tween_property(fade_rect, "color:a", 0.0, maxf(fade_duration, 0.1))
	await fade_in.finished

	fade_rect.visible = false
	is_transitioning = false


# ========================================
# SLIDE MANAGEMENT
# ========================================

func apply_slide(idx: int) -> void:
	stage_tag_label.text = cutscene_title
	stage_tag_label.visible = not cutscene_title.is_empty()

	var tex: Texture2D = null
	if idx >= 0 and idx < slide_images.size():
		tex = slide_images[idx]

	if tex != null:
		artwork_rect.texture = tex
		artwork_rect.visible = true
		placeholder_panel.visible = false
	else:
		artwork_rect.texture = null
		artwork_rect.visible = false
		placeholder_panel.visible = show_placeholder_if_empty
		placeholder_label.text = "Slot Gambar Slide %d\n\nMasukkan file PNG di Inspector:\nPostBossCutscene -> Slide Images -> [%d]" % [idx + 1, idx]

	var text_val: String = ""
	if idx >= 0 and idx < slide_texts.size():
		text_val = slide_texts[idx]
	caption_label.text = text_val

	page_label.text = "%d / %d" % [idx + 1, total_slides]
	var skip_suffix: String = "   |   [Esc] Lewati" if allow_skip else ""
	if idx >= total_slides - 1:
		hint_label.text = "[E] / Spasi / Klik Kiri untuk menutup" + skip_suffix
	else:
		hint_label.text = "[E] / Spasi / Klik Kiri untuk lanjut" + skip_suffix


func advance_slide() -> void:
	if is_transitioning:
		return

	if slide_sfx != null and slide_sfx.stream != null:
		slide_sfx.play()

	if current_slide >= total_slides - 1:
		finish_cutscene()
		return

	is_transitioning = true
	fade_rect.visible = true
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	var fade_out: Tween = create_tween()
	fade_out.tween_property(fade_rect, "color:a", 1.0, maxf(fade_duration * 0.65, 0.08))
	await fade_out.finished

	current_slide += 1
	apply_slide(current_slide)

	var fade_in: Tween = create_tween()
	fade_in.tween_property(fade_rect, "color:a", 0.0, maxf(fade_duration * 0.75, 0.08))
	await fade_in.finished

	fade_rect.visible = false
	is_transitioning = false


func finish_cutscene() -> void:
	if is_transitioning:
		return

	is_transitioning = true
	fade_rect.visible = true
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	var fade_out: Tween = create_tween()
	fade_out.tween_property(fade_rect, "color:a", 1.0, maxf(fade_duration, 0.1))
	await fade_out.finished

	if cutscene_music != null and cutscene_music.playing:
		cutscene_music.stop()

	root_control.visible = false
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	if is_instance_valid(locked_player) and locked_player.has_method("set_cutscene_mode"):
		locked_player.call("set_cutscene_mode", false)
	locked_player = null

	if is_instance_valid(pending_unlock_portal):
		unlock_portal(pending_unlock_portal)
		pending_unlock_portal = null

	is_playing = false
	is_transitioning = false
	cutscene_finished.emit()
