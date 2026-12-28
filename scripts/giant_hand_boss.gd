extends CharacterBody2D

signal boss_activated
signal boss_defeated


# ========================================
# BOSS IDENTITY & HEALTH SETTINGS (STAGE 3)
# ========================================

@export var boss_name: String = "THE HAND"
@export var max_health: int = 420
@export var show_placeholder: bool = true

var health: int = 420
var is_dead: bool = false
var is_activated: bool = false


# ========================================
# GROUND SHADOW SETTINGS
# ========================================

@export var shadow_enabled: bool = true
@export var shadow_offset: Vector2 = Vector2(0.0, 60.0)
@export var shadow_width: float = 152.0
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.48)


# ========================================
# HIT REACTION & HEAVY KNOCKBACK SETTINGS
# ========================================

@export var hit_flash_duration: float = 0.1
@export_range(0.0, 1.0, 0.05) var knockback_resistance: float = 0.82

var hit_flash_time_left: float = 0.0
var normal_sprite_color: Color = Color.WHITE

var knockback_direction: Vector2 = Vector2.ZERO
var knockback_distance: float = 0.0
var knockback_duration: float = 0.0
var knockback_time_left: float = 0.0


# ========================================
# GIANT HAND ATTACK PATTERNS
# ========================================

@export var hover_speed: float = 120.0
@export var decision_cooldown: float = 0.72

# Pattern 1: Bottle Throw Burst
@export var bottle_count: int = 3
@export var bottle_enraged_count: int = 4
@export var bottle_throw_interval: float = 0.32
@export var bottle_speed: float = 430.0
@export var bottle_damage: int = 15
@export var bottle_windup_duration: float = 0.65
@export var bottle_recovery_duration: float = 0.85

# Pattern 2: Palm Slap Sweep (wide rectangle lane)
@export var slap_lane_length: float = 300.0
@export var slap_lane_width: float = 128.0
@export var slap_damage: int = 25
@export var slap_windup_duration: float = 0.85
@export var slap_active_duration: float = 0.24
@export var slap_recovery_duration: float = 0.95

# Pattern 3: Fist Crush Combo (2 slams; Phase 2: 3 slams)
@export var fist_slam_radius: float = 108.0
@export var fist_slam_reach: float = 290.0
@export var fist_slam_damage: int = 25
@export var fist_first_windup: float = 0.75
@export var fist_followup_windup: float = 0.56
@export var fist_active_duration: float = 0.2
@export var fist_recovery_duration: float = 1.2

const BOTTLE_SCENE: PackedScene = preload("res://scene/bottle_projectile.tscn")

enum HandAttack {
	NONE,
	BOTTLE_THROW,
	PALM_SLAP,
	FIST_CRUSH
}

enum HandState {
	IDLE,
	HOVER,
	WINDUP,
	ACTIVE,
	RECOVERY
}

var current_attack: HandAttack = HandAttack.NONE
var hand_state: HandState = HandState.IDLE
var state_time_left: float = 0.0
var state_total_duration: float = 1.0
var next_decision_left: float = 0.7
var attack_cycle_index: int = 0

var target_player: CharacterBody2D = null
var target_hurtbox: Area2D = null
var attack_direction: Vector2 = Vector2.LEFT
var slam_target_global: Vector2 = Vector2.ZERO
var slap_center_global: Vector2 = Vector2.ZERO
var has_hit_player: bool = false

var bottles_remaining: int = 0
var bottle_timer_left: float = 0.0
var fist_slams_remaining: int = 0

var anim_time: float = 0.0
var noise_burst_left: float = 0.0

const NOISE_GLITCH_FRAGMENTS: Array[String] = [
	"##..//..",
	"....!!//",
	"--#--..#",
	"...//...",
	"!#..--.."
]


# ========================================
# NODE REFERENCES
# ========================================

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_area: Area2D = $DetectionArea
@onready var distorted_voice_player: AudioStreamPlayer = $DistortedVoicePlayer
@onready var noise_label: Label = $NoiseLabel
@onready var boss_panel: Control = $BossHUD/BossBarRoot
@onready var boss_name_label: Label = $BossHUD/BossBarRoot/NameLabel
@onready var boss_status_label: Label = $BossHUD/BossBarRoot/StatusLabel
@onready var boss_hp_bar: ProgressBar = $BossHUD/BossBarRoot/HPBar


# ========================================
# READY
# ========================================

func _ready() -> void:
	health = max_health
	normal_sprite_color = animated_sprite_2d.self_modulate

	detection_area.area_entered.connect(_on_detection_area_entered)

	noise_label.visible = false
	noise_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	setup_boss_hud()
	boss_panel.hide()
	queue_redraw()


func setup_boss_hud() -> void:
	boss_hp_bar.min_value = 0
	boss_hp_bar.max_value = max_health
	boss_hp_bar.value = health
	boss_hp_bar.show_percentage = false
	boss_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.11, 0.09, 0.09, 0.92)
	boss_hp_bar.add_theme_stylebox_override("background", bg)

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color(0.76, 0.22, 0.20, 1.0)
	boss_hp_bar.add_theme_stylebox_override("fill", fill)

	boss_name_label.text = boss_name
	boss_status_label.text = ""


func update_boss_hud() -> void:
	boss_hp_bar.max_value = max_health
	boss_hp_bar.value = health

	if is_dead:
		boss_panel.hide()
		return

	if is_phase_two():
		boss_status_label.text = "DISTORTED NOISE GROWS LOUDER"
		boss_status_label.add_theme_color_override("font_color", Color(0.95, 0.42, 0.36, 0.95))
	else:
		boss_status_label.text = ""


func is_phase_two() -> bool:
	return float(health) <= float(max_health) * 0.5


# ========================================
# PHYSICS PROCESS
# ========================================

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	anim_time += delta
	update_hit_flash(delta)
	update_noise_effect(delta)

	if knockback_time_left > 0.0:
		process_knockback(delta)

	if not is_activated:
		queue_redraw()
		return

	if not is_instance_valid(target_player) or target_player.get("is_dead") == true:
		velocity = Vector2.ZERO
		hand_state = HandState.IDLE
		current_attack = HandAttack.NONE
		update_boss_hud()
		queue_redraw()
		return

	match hand_state:
		HandState.IDLE, HandState.HOVER:
			process_hover(delta)
		HandState.WINDUP:
			process_windup(delta)
		HandState.ACTIVE:
			process_active(delta)
		HandState.RECOVERY:
			process_recovery(delta)

	update_boss_hud()
	queue_redraw()


# ========================================
# HOVER & ATTACK SELECTION
# ========================================

func process_hover(delta: float) -> void:
	hand_state = HandState.HOVER

	var target_pos: Vector2 = get_target_position()
	var to_player: Vector2 = target_pos - global_position
	var distance: float = to_player.length()

	var speed_mult: float = 1.18 if is_phase_two() else 1.0
	if distance > 200.0:
		velocity = to_player.normalized() * hover_speed * speed_mult
		move_and_slide()
	else:
		velocity = Vector2.ZERO

	next_decision_left = maxf(next_decision_left - delta, 0.0)
	if next_decision_left <= 0.0:
		choose_next_attack(to_player, distance)


func choose_next_attack(to_player: Vector2, distance: float) -> void:
	var chosen: HandAttack = HandAttack.BOTTLE_THROW
	var slot: int = attack_cycle_index % 3

	if slot == 0:
		chosen = HandAttack.BOTTLE_THROW
	elif slot == 1:
		chosen = HandAttack.PALM_SLAP if distance <= 360.0 else HandAttack.BOTTLE_THROW
	else:
		chosen = HandAttack.FIST_CRUSH

	attack_cycle_index += 1
	start_hand_attack(chosen, to_player)


func start_hand_attack(attack_type: HandAttack, to_player: Vector2) -> void:
	current_attack = attack_type
	has_hit_player = false
	velocity = Vector2.ZERO

	if to_player.is_zero_approx():
		attack_direction = Vector2.LEFT
	else:
		attack_direction = to_player.normalized()

	var pace: float = 0.88 if is_phase_two() else 1.0
	trigger_distorted_noise(0.55)

	match attack_type:
		HandAttack.BOTTLE_THROW:
			hand_state = HandState.WINDUP
			state_total_duration = maxf(bottle_windup_duration * pace, 0.3)
			state_time_left = state_total_duration
			bottles_remaining = bottle_enraged_count if is_phase_two() else bottle_count
			bottle_timer_left = 0.0
			print("GiantHandBoss: BOTTLE THROW WINDUP")

		HandAttack.PALM_SLAP:
			hand_state = HandState.WINDUP
			state_total_duration = maxf(slap_windup_duration * pace, 0.35)
			state_time_left = state_total_duration
			slap_center_global = global_position + attack_direction * (slap_lane_length * 0.52)
			print("GiantHandBoss: PALM SLAP WINDUP")

		HandAttack.FIST_CRUSH:
			fist_slams_remaining = 3 if is_phase_two() else 2
			start_single_fist_windup(fist_first_windup * pace)
			print("GiantHandBoss: FIST CRUSH COMBO START")


func start_single_fist_windup(duration: float) -> void:
	hand_state = HandState.WINDUP
	has_hit_player = false
	state_total_duration = maxf(duration, 0.3)
	state_time_left = state_total_duration

	var to_player: Vector2 = get_target_position() - global_position
	if to_player.length() > fist_slam_reach:
		to_player = to_player.normalized() * fist_slam_reach
	slam_target_global = global_position + to_player


# ========================================
# ATTACK STATE HANDLERS
# ========================================

func process_windup(delta: float) -> void:
	velocity = Vector2.ZERO
	state_time_left = maxf(state_time_left - delta, 0.0)

	if current_attack == HandAttack.BOTTLE_THROW:
		var to_player: Vector2 = get_target_position() - global_position
		if not to_player.is_zero_approx():
			attack_direction = to_player.normalized()

	if state_time_left <= 0.0:
		hand_state = HandState.ACTIVE
		if current_attack == HandAttack.BOTTLE_THROW:
			bottle_timer_left = 0.0
		elif current_attack == HandAttack.PALM_SLAP:
			state_total_duration = slap_active_duration
			state_time_left = slap_active_duration
			perform_palm_slap_hit()
			trigger_player_camera_shake(true)
			trigger_distorted_noise(0.35)
			print("GiantHandBoss: PALM SLAP IMPACT!")
		elif current_attack == HandAttack.FIST_CRUSH:
			state_total_duration = fist_active_duration
			state_time_left = fist_active_duration
			perform_circle_hit(slam_target_global, fist_slam_radius, fist_slam_damage)
			trigger_player_camera_shake(true)
			trigger_distorted_noise(0.3)
			fist_slams_remaining -= 1
			print("GiantHandBoss: FIST CRUSH IMPACT!")


func process_active(delta: float) -> void:
	velocity = Vector2.ZERO

	if current_attack == HandAttack.BOTTLE_THROW:
		bottle_timer_left = maxf(bottle_timer_left - delta, 0.0)
		if bottle_timer_left <= 0.0 and bottles_remaining > 0:
			throw_one_bottle()
			bottles_remaining -= 1
			var pace: float = 0.85 if is_phase_two() else 1.0
			bottle_timer_left = bottle_throw_interval * pace
		if bottles_remaining <= 0 and bottle_timer_left <= 0.0:
			enter_recovery(bottle_recovery_duration)
		return

	if current_attack == HandAttack.PALM_SLAP:
		perform_palm_slap_hit()
	elif current_attack == HandAttack.FIST_CRUSH:
		perform_circle_hit(slam_target_global, fist_slam_radius, fist_slam_damage)

	state_time_left = maxf(state_time_left - delta, 0.0)
	if state_time_left <= 0.0:
		if current_attack == HandAttack.FIST_CRUSH and fist_slams_remaining > 0:
			var pace: float = 0.88 if is_phase_two() else 1.0
			start_single_fist_windup(fist_followup_windup * pace)
		else:
			var rec_dur: float = slap_recovery_duration
			if current_attack == HandAttack.FIST_CRUSH:
				rec_dur = fist_recovery_duration
			enter_recovery(rec_dur)


func enter_recovery(duration: float) -> void:
	hand_state = HandState.RECOVERY
	velocity = Vector2.ZERO
	var pace: float = 0.86 if is_phase_two() else 1.0
	state_total_duration = maxf(duration * pace, 0.3)
	state_time_left = state_total_duration


func process_recovery(delta: float) -> void:
	velocity = Vector2.ZERO
	state_time_left = maxf(state_time_left - delta, 0.0)
	if state_time_left <= 0.0:
		current_attack = HandAttack.NONE
		hand_state = HandState.HOVER
		has_hit_player = false
		var pace: float = 0.85 if is_phase_two() else 1.0
		next_decision_left = maxf(decision_cooldown * pace, 0.25)


# ========================================
# ATTACK HITBOXES & BOTTLE SPAWNER
# ========================================

func throw_one_bottle() -> void:
	var to_player: Vector2 = get_target_position() - global_position
	var dir: Vector2 = attack_direction
	if not to_player.is_zero_approx():
		dir = to_player.normalized()

	var spawn_parent: Node = get_tree().current_scene
	if spawn_parent == null:
		spawn_parent = get_parent()

	var bottle: Area2D = BOTTLE_SCENE.instantiate() as Area2D
	bottle.global_position = global_position + dir * 52.0
	bottle.call("setup", dir, bottle_speed, bottle_damage)
	spawn_parent.call_deferred("add_child", bottle)


func perform_palm_slap_hit() -> void:
	if is_dead or has_hit_player:
		return

	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(slap_lane_length, slap_lane_width)

	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = rect
	query.transform = Transform2D(attack_direction.angle(), slap_center_global)
	query.collision_mask = 8
	query.collide_with_areas = true
	query.collide_with_bodies = false

	apply_query_hit(query, slap_damage, slap_center_global)


func perform_circle_hit(center_global: Vector2, radius: float, amount: int) -> void:
	if is_dead or has_hit_player:
		return

	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius

	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, center_global)
	query.collision_mask = 8
	query.collide_with_areas = true
	query.collide_with_bodies = false

	apply_query_hit(query, amount, center_global)


func apply_query_hit(
	query: PhysicsShapeQueryParameters2D,
	amount: int,
	source_global: Vector2
) -> void:
	var results: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(query, 8)
	for result in results:
		var area: Area2D = result["collider"] as Area2D
		if area == null:
			continue

		var player: CharacterBody2D = area.get_parent() as CharacterBody2D
		if player == null or not player.is_in_group("player"):
			continue

		if player.get("is_dead") == true:
			continue

		if not area.has_method("take_damage"):
			continue

		has_hit_player = true
		area.call("take_damage", amount, source_global)
		print("GiantHandBoss Hit Player for ", amount)
		return


func trigger_distorted_noise(duration: float) -> void:
	noise_burst_left = maxf(noise_burst_left, duration)
	if distorted_voice_player != null and distorted_voice_player.stream != null:
		distorted_voice_player.pitch_scale = randf_range(0.72, 1.18)
		distorted_voice_player.play()


func update_noise_effect(delta: float) -> void:
	if noise_burst_left > 0.0:
		noise_burst_left = maxf(noise_burst_left - delta, 0.0)
		noise_label.visible = true
		var idx: int = int(anim_time * 18.0) % NOISE_GLITCH_FRAGMENTS.size()
		noise_label.text = NOISE_GLITCH_FRAGMENTS[idx]
		noise_label.position = Vector2(
			-90.0 + randf_range(-5.0, 5.0),
			-106.0 + randf_range(-4.0, 4.0)
		)
	else:
		noise_label.visible = false


func trigger_player_camera_shake(is_heavy: bool) -> void:
	if not is_instance_valid(target_player):
		return
	var cam: Camera2D = target_player.get_node_or_null("Camera2D") as Camera2D
	if cam != null and cam.has_method("combat_shake"):
		cam.call("combat_shake", is_heavy)


# ========================================
# RECEIVE DAMAGE & KNOCKBACK
# ========================================

func take_damage(amount: int) -> void:
	if is_dead or amount <= 0:
		return

	if not is_activated:
		activate_boss_if_possible()

	health = maxi(health - amount, 0)
	hit_flash_time_left = hit_flash_duration
	animated_sprite_2d.self_modulate = normal_sprite_color * Color(1.0, 0.55, 0.55, 1.0)
	update_boss_hud()
	queue_redraw()

	print(boss_name, " HP: ", health, "/", max_health)

	if health <= 0:
		die()


func apply_knockback(direction: Vector2, distance: float, duration: float) -> void:
	if is_dead:
		return
	if direction.is_zero_approx() or distance <= 0.0 or duration <= 0.0:
		return

	knockback_direction = direction.normalized()
	knockback_distance = distance * (1.0 - knockback_resistance)
	if knockback_distance <= 0.0:
		return

	knockback_duration = duration
	knockback_time_left = duration


func process_knockback(delta: float) -> void:
	var dur: float = maxf(knockback_duration, 0.001)
	var prev_p: float = clampf(1.0 - knockback_time_left / dur, 0.0, 1.0)
	knockback_time_left = maxf(knockback_time_left - delta, 0.0)
	var curr_p: float = clampf(1.0 - knockback_time_left / dur, 0.0, 1.0)

	var prev_ease: float = prev_p * (2.0 - prev_p)
	var curr_ease: float = curr_p * (2.0 - curr_p)
	var movement: Vector2 = knockback_direction * (knockback_distance * (curr_ease - prev_ease))

	var col: KinematicCollision2D = move_and_collide(movement)
	if col != null:
		knockback_time_left = 0.0


func update_hit_flash(delta: float) -> void:
	if hit_flash_time_left > 0.0:
		hit_flash_time_left = maxf(hit_flash_time_left - delta, 0.0)
		if hit_flash_time_left <= 0.0:
			animated_sprite_2d.self_modulate = normal_sprite_color


func die() -> void:
	if is_dead:
		return

	is_dead = true
	velocity = Vector2.ZERO
	noise_label.visible = false
	boss_panel.hide()
	print(boss_name, " Defeated!")
	boss_defeated.emit()
	queue_free()


# ========================================
# DETECTION
# ========================================

func _on_detection_area_entered(area: Area2D) -> void:
	if is_dead:
		return

	var candidate: CharacterBody2D = area.get_parent() as CharacterBody2D
	if candidate == null or not candidate.is_in_group("player"):
		return

	target_player = candidate
	target_hurtbox = area

	if not is_activated:
		is_activated = true
		hand_state = HandState.HOVER
		next_decision_left = 0.85
		boss_panel.show()
		update_boss_hud()
		trigger_distorted_noise(0.6)
		boss_activated.emit()
		print(boss_name, ": Awakened!")


func activate_boss_if_possible() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		var p: CharacterBody2D = players[0] as CharacterBody2D
		if p != null:
			target_player = p
			target_hurtbox = p.get_node_or_null("PlayerHurtbox") as Area2D
			is_activated = true
			hand_state = HandState.HOVER
			boss_panel.show()
			update_boss_hud()
			boss_activated.emit()


func get_target_position() -> Vector2:
	if is_instance_valid(target_hurtbox):
		var shape_node: CollisionShape2D = target_hurtbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape_node != null:
			return shape_node.global_position
		return target_hurtbox.global_position
	if is_instance_valid(target_player):
		return target_player.global_position
	return global_position + Vector2.LEFT * 120.0


# ========================================
# VISUAL PLACEHOLDER + TELEGRAPHS + DISTORTED NOISE RINGS
# ========================================

func _draw() -> void:
	# 1. BAYANGAN RAKSASA DI LANTAI
	if shadow_enabled:
		var mid_w: float = maxf(shadow_width, 40.0)
		var edge_w: float = maxf(mid_w - 32.0, 20.0)
		var cx: float = shadow_offset.x
		var cy: float = shadow_offset.y
		draw_rect(Rect2(cx - edge_w * 0.5, cy - 12.0, edge_w, 6.0), shadow_color)
		draw_rect(Rect2(cx - mid_w * 0.5, cy - 6.0, mid_w, 12.0), shadow_color)
		draw_rect(Rect2(cx - edge_w * 0.5, cy + 6.0, edge_w, 6.0), shadow_color)

	# 2. GELOMBANG SUARA DISTORSI (VISUAL NOISE RIPPLE)
	if noise_burst_left > 0.0:
		var r1: float = 82.0 + sin(anim_time * 32.0) * 10.0
		var r2: float = 104.0 + cos(anim_time * 26.0) * 12.0
		draw_arc(Vector2.ZERO, r1, 0.0, TAU, 32, Color(0.85, 0.35, 0.35, 0.35), 2.0, false)
		draw_arc(Vector2.ZERO, r2, 0.0, TAU, 24, Color(0.95, 0.85, 0.85, 0.2), 1.5, false)

	# 3. TELEGRAPH SERANGAN
	if current_attack == HandAttack.FIST_CRUSH:
		var local_slam: Vector2 = slam_target_global - global_position
		if hand_state == HandState.WINDUP:
			var progress: float = clampf(1.0 - state_time_left / maxf(state_total_duration, 0.01), 0.0, 1.0)
			draw_circle(local_slam, fist_slam_radius, Color(0.85, 0.18, 0.18, 0.14))
			draw_circle(local_slam, fist_slam_radius * progress, Color(0.95, 0.25, 0.20, 0.24))
			draw_arc(local_slam, fist_slam_radius, 0.0, TAU, 56, Color(0.95, 0.3, 0.25, 0.9), 3.0, true)
		elif hand_state == HandState.ACTIVE:
			draw_circle(local_slam, fist_slam_radius, Color(1.0, 0.32, 0.20, 0.42))
			draw_arc(local_slam, fist_slam_radius, 0.0, TAU, 56, Color(1.0, 0.82, 0.55, 0.95), 4.0, true)

	if current_attack == HandAttack.PALM_SLAP and (hand_state == HandState.WINDUP or hand_state == HandState.ACTIVE):
		var local_center: Vector2 = slap_center_global - global_position
		draw_set_transform(local_center, attack_direction.angle(), Vector2.ONE)
		var rect: Rect2 = Rect2(-slap_lane_length * 0.5, -slap_lane_width * 0.5, slap_lane_length, slap_lane_width)
		if hand_state == HandState.WINDUP:
			draw_rect(rect, Color(0.9, 0.22, 0.22, 0.18))
			draw_rect(rect, Color(0.98, 0.36, 0.28, 0.88), false, 3.0)
		else:
			draw_rect(rect, Color(1.0, 0.35, 0.22, 0.45))
			draw_rect(rect, Color(1.0, 0.84, 0.62, 0.95), false, 4.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if current_attack == HandAttack.BOTTLE_THROW and hand_state == HandState.WINDUP:
		draw_line(Vector2.ZERO, attack_direction * 260.0, Color(0.55, 0.82, 0.58, 0.55), 3.0, true)

	# 4. VISUAL PLACEHOLDER TANGAN RAKSASA (SAMPAI SPRITE ASLI DIBUAT)
	if not show_placeholder:
		return

	var hover_bob: float = sin(anim_time * 3.4) * 5.0
	var lift: float = -18.0 if hand_state == HandState.WINDUP else 0.0
	var y_off: float = hover_bob + lift

	var skin_main: Color = Color(0.62, 0.50, 0.46, 1.0)
	var skin_shadow: Color = Color(0.42, 0.33, 0.32, 1.0)
	var cuff_color: Color = Color(0.18, 0.16, 0.20, 1.0)

	if hit_flash_time_left > 0.0:
		skin_main = Color.WHITE
		skin_shadow = Color.WHITE

	# Pergelangan / lengan bayangan gelap
	draw_rect(Rect2(28, -28 + y_off, 48, 56), cuff_color)

	# Telapak tangan raksasa
	draw_rect(Rect2(-34, -34 + y_off, 66, 68), skin_main)
	draw_rect(Rect2(-34, 18 + y_off, 66, 16), skin_shadow)

	# 5 Jari raksasa (mengepal saat FIST_CRUSH, terbuka saat PALM_SLAP / HOVER)
	if current_attack == HandAttack.FIST_CRUSH:
		draw_rect(Rect2(-54, -30 + y_off, 24, 60), skin_shadow)
		draw_rect(Rect2(-50, -26 + y_off, 20, 52), skin_main)
	else:
		# Ibu jari
		draw_rect(Rect2(-24, -52 + y_off, 26, 18), skin_main)
		# 4 jari memanjang ke kiri
		draw_rect(Rect2(-74, -30 + y_off, 42, 12), skin_main)
		draw_rect(Rect2(-80, -14 + y_off, 48, 12), skin_main)
		draw_rect(Rect2(-76, 2 + y_off, 44, 12), skin_main)
		draw_rect(Rect2(-66, 18 + y_off, 34, 12), skin_shadow)

	# Botol kaca di genggaman saat WINDUP BOTTLE_THROW
	if current_attack == HandAttack.BOTTLE_THROW and hand_state == HandState.WINDUP:
		draw_rect(Rect2(-68, -22 + y_off, 14, 24), Color(0.26, 0.50, 0.30, 0.95))
		draw_rect(Rect2(-64, -32 + y_off, 6, 10), Color(0.35, 0.62, 0.40, 0.95))
