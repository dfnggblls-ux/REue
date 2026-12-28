extends CharacterBody2D

signal boss_activated
signal boss_defeated


# ========================================
# BOSS IDENTITY & HEALTH SETTINGS
# ========================================

@export var boss_name: String = "HERMIT CRAB"
@export var max_health: int = 400
@export var show_placeholder: bool = true

var health: int = 400
var is_dead: bool = false
var is_activated: bool = false


# ========================================
# GROUND SHADOW SETTINGS
# ========================================

@export var shadow_enabled: bool = true
@export var shadow_offset: Vector2 = Vector2(0.0, 56.0)
@export var shadow_width: float = 168.0
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.48)


# ========================================
# HIT REACTION & HEAVY KNOCKBACK SETTINGS
# ========================================

@export var hit_flash_duration: float = 0.1
@export_range(0.0, 1.0, 0.05) var knockback_resistance: float = 0.78

var hit_flash_time_left: float = 0.0
var normal_sprite_color: Color = Color.WHITE

var knockback_direction: Vector2 = Vector2.ZERO
var knockback_distance: float = 0.0
var knockback_duration: float = 0.0
var knockback_time_left: float = 0.0


# ========================================
# MOVEMENT & BOSS AI SETTINGS
# ========================================

@export var stalk_speed: float = 95.0
@export var decision_cooldown: float = 0.75

# Pattern 1: Giant Claw Slam (AoE)
@export var slam_range: float = 270.0
@export var slam_radius: float = 128.0
@export var slam_damage: int = 25
@export var slam_windup_duration: float = 0.95
@export var slam_active_duration: float = 0.22
@export var slam_recovery_duration: float = 0.9

# Pattern 2: Judgment Gaze (Multi-Eye Spread Barrage)
@export var gaze_projectile_count: int = 5
@export var gaze_enraged_projectile_count: int = 7
@export var gaze_spread_degrees: float = 68.0
@export var gaze_projectile_speed: float = 330.0
@export var gaze_projectile_damage: int = 15
@export var gaze_windup_duration: float = 0.85
@export var gaze_active_duration: float = 0.28
@export var gaze_recovery_duration: float = 0.85

# Pattern 3: Shell Guard -> Giant Surge -> Exposed
@export var shell_guard_duration: float = 1.65
@export var shell_guard_damage_scale: float = 0.25
@export var shell_surge_speed: float = 410.0
@export var shell_surge_duration: float = 0.62
@export var shell_surge_radius: float = 78.0
@export var shell_surge_damage: int = 25
@export var shell_exposed_duration: float = 1.45
@export var shell_exposed_damage_scale: float = 1.5

const PROJECTILE_SCENE: PackedScene = preload("res://scene/boss_projectile.tscn")

enum BossAttack {
	NONE,
	CLAW_SLAM,
	JUDGMENT_GAZE,
	SHELL_SHIFT
}

enum BossState {
	IDLE,
	STALK,
	WINDUP,
	ACTIVE,
	SHELL_GUARD,
	SHELL_SURGE,
	EXPOSED,
	RECOVERY
}

var current_attack: BossAttack = BossAttack.NONE
var boss_state: BossState = BossState.IDLE
var state_time_left: float = 0.0
var state_total_duration: float = 1.0
var next_decision_left: float = 0.6
var attack_cycle_index: int = 0

var target_player: CharacterBody2D = null
var target_hurtbox: Area2D = null
var attack_direction: Vector2 = Vector2.LEFT
var slam_target_global: Vector2 = Vector2.ZERO
var has_hit_player: bool = false
var has_fired_gaze: bool = false
var anim_time: float = 0.0


# ========================================
# NODE REFERENCES
# ========================================

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_area: Area2D = $DetectionArea
@onready var boss_hud: CanvasLayer = $BossHUD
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
	bg.bg_color = Color(0.11, 0.1, 0.13, 0.92)
	boss_hp_bar.add_theme_stylebox_override("background", bg)

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color(0.75, 0.24, 0.28, 1.0)
	boss_hp_bar.add_theme_stylebox_override("fill", fill)

	boss_name_label.text = boss_name
	boss_status_label.text = ""


func update_boss_hud() -> void:
	boss_hp_bar.max_value = max_health
	boss_hp_bar.value = health

	if is_dead:
		boss_panel.hide()
		return

	if boss_state == BossState.SHELL_GUARD:
		boss_status_label.text = "SHELL GUARD (ARMORED)"
		boss_status_label.add_theme_color_override("font_color", Color(0.72, 0.78, 0.92, 1.0))
	elif boss_state == BossState.EXPOSED:
		boss_status_label.text = "OUT OF SHELL (VULNERABLE!)"
		boss_status_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45, 1.0))
	elif is_phase_two():
		boss_status_label.text = "THE EYES ARE WATCHING"
		boss_status_label.add_theme_color_override("font_color", Color(0.95, 0.42, 0.45, 0.95))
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

	if knockback_time_left > 0.0:
		process_knockback(delta)

	if not is_activated:
		queue_redraw()
		return

	if not is_instance_valid(target_player) or target_player.get("is_dead") == true:
		velocity = Vector2.ZERO
		boss_state = BossState.IDLE
		current_attack = BossAttack.NONE
		update_boss_hud()
		queue_redraw()
		return

	match boss_state:
		BossState.IDLE, BossState.STALK:
			process_stalk(delta)
		BossState.WINDUP:
			process_windup(delta)
		BossState.ACTIVE:
			process_active(delta)
		BossState.SHELL_GUARD:
			process_shell_guard(delta)
		BossState.SHELL_SURGE:
			process_shell_surge(delta)
		BossState.EXPOSED:
			process_exposed(delta)
		BossState.RECOVERY:
			process_recovery(delta)

	update_boss_hud()
	queue_redraw()


# ========================================
# STALK & ATTACK SELECTION
# ========================================

func process_stalk(delta: float) -> void:
	boss_state = BossState.STALK

	var target_pos: Vector2 = get_target_position()
	var to_player: Vector2 = target_pos - global_position
	var distance: float = to_player.length()

	var speed_mult: float = 1.15 if is_phase_two() else 1.0
	if distance > 180.0:
		velocity = to_player.normalized() * stalk_speed * speed_mult
		move_and_slide()
	else:
		velocity = Vector2.ZERO

	next_decision_left = maxf(next_decision_left - delta, 0.0)
	if next_decision_left <= 0.0:
		choose_next_attack(to_player, distance)


func choose_next_attack(to_player: Vector2, distance: float) -> void:
	var chosen: BossAttack = BossAttack.JUDGMENT_GAZE

	if distance <= slam_range and attack_cycle_index % 3 == 0:
		chosen = BossAttack.CLAW_SLAM
	elif attack_cycle_index % 3 == 1:
		chosen = BossAttack.JUDGMENT_GAZE
	elif attack_cycle_index % 3 == 2:
		chosen = BossAttack.SHELL_SHIFT
	elif distance <= slam_range:
		chosen = BossAttack.CLAW_SLAM
	else:
		chosen = BossAttack.JUDGMENT_GAZE

	attack_cycle_index += 1
	start_boss_attack(chosen, to_player)


func start_boss_attack(attack_type: BossAttack, to_player: Vector2) -> void:
	current_attack = attack_type
	has_hit_player = false
	has_fired_gaze = false
	velocity = Vector2.ZERO

	if to_player.is_zero_approx():
		attack_direction = Vector2.LEFT
	else:
		attack_direction = to_player.normalized()

	var pace: float = 0.88 if is_phase_two() else 1.0

	match attack_type:
		BossAttack.CLAW_SLAM:
			boss_state = BossState.WINDUP
			state_total_duration = maxf(slam_windup_duration * pace, 0.35)
			state_time_left = state_total_duration
			var clamped_offset: Vector2 = to_player
			if clamped_offset.length() > slam_range:
				clamped_offset = clamped_offset.normalized() * slam_range
			slam_target_global = global_position + clamped_offset
			print("HermitCrabBoss: CLAW SLAM WINDUP")

		BossAttack.JUDGMENT_GAZE:
			boss_state = BossState.WINDUP
			state_total_duration = maxf(gaze_windup_duration * pace, 0.35)
			state_time_left = state_total_duration
			print("HermitCrabBoss: JUDGMENT GAZE WINDUP")

		BossAttack.SHELL_SHIFT:
			boss_state = BossState.SHELL_GUARD
			state_total_duration = maxf(shell_guard_duration * pace, 0.6)
			state_time_left = state_total_duration
			print("HermitCrabBoss: SHELL GUARD")


# ========================================
# ATTACK STATE HANDLERS
# ========================================

func process_windup(delta: float) -> void:
	velocity = Vector2.ZERO
	state_time_left = maxf(state_time_left - delta, 0.0)

	if current_attack == BossAttack.JUDGMENT_GAZE:
		# Mata terus melacak posisi Yuza selama windup
		var to_player: Vector2 = get_target_position() - global_position
		if not to_player.is_zero_approx():
			attack_direction = to_player.normalized()

	if state_time_left <= 0.0:
		boss_state = BossState.ACTIVE
		if current_attack == BossAttack.CLAW_SLAM:
			state_total_duration = slam_active_duration
			state_time_left = slam_active_duration
			perform_claw_slam_hit()
			trigger_player_camera_shake(true)
			print("HermitCrabBoss: CLAW SLAM IMPACT!")
		elif current_attack == BossAttack.JUDGMENT_GAZE:
			state_total_duration = gaze_active_duration
			state_time_left = gaze_active_duration
			fire_judgment_gaze()
			print("HermitCrabBoss: JUDGMENT GAZE FIRED!")


func process_active(delta: float) -> void:
	velocity = Vector2.ZERO

	if current_attack == BossAttack.CLAW_SLAM:
		perform_claw_slam_hit()

	state_time_left = maxf(state_time_left - delta, 0.0)
	if state_time_left <= 0.0:
		var rec_dur: float = slam_recovery_duration
		if current_attack == BossAttack.JUDGMENT_GAZE:
			rec_dur = gaze_recovery_duration
		enter_recovery(rec_dur)


func process_shell_guard(delta: float) -> void:
	velocity = Vector2.ZERO

	var to_player: Vector2 = get_target_position() - global_position
	if not to_player.is_zero_approx():
		attack_direction = to_player.normalized()

	state_time_left = maxf(state_time_left - delta, 0.0)
	if state_time_left <= 0.0:
		boss_state = BossState.SHELL_SURGE
		has_hit_player = false
		state_total_duration = shell_surge_duration
		state_time_left = shell_surge_duration
		print("HermitCrabBoss: SHELL SURGE!")


func process_shell_surge(delta: float) -> void:
	perform_body_circle_hit(global_position, shell_surge_radius, shell_surge_damage)

	var step_time: float = minf(delta, state_time_left)
	var surge_mult: float = 1.12 if is_phase_two() else 1.0
	var movement: Vector2 = attack_direction * shell_surge_speed * surge_mult * step_time
	var collision: KinematicCollision2D = move_and_collide(movement)

	perform_body_circle_hit(global_position, shell_surge_radius, shell_surge_damage)

	state_time_left = maxf(state_time_left - step_time, 0.0)
	if collision != null:
		trigger_player_camera_shake(true)
		enter_exposed()
		return

	if state_time_left <= 0.0:
		enter_exposed()


func enter_exposed() -> void:
	boss_state = BossState.EXPOSED
	velocity = Vector2.ZERO
	state_total_duration = shell_exposed_duration
	state_time_left = shell_exposed_duration
	print("HermitCrabBoss: EXPOSED (VULNERABLE)!")


func process_exposed(delta: float) -> void:
	velocity = Vector2.ZERO
	state_time_left = maxf(state_time_left - delta, 0.0)
	if state_time_left <= 0.0:
		finish_attack()


func enter_recovery(duration: float) -> void:
	boss_state = BossState.RECOVERY
	velocity = Vector2.ZERO
	var pace: float = 0.85 if is_phase_two() else 1.0
	state_total_duration = maxf(duration * pace, 0.25)
	state_time_left = state_total_duration


func process_recovery(delta: float) -> void:
	velocity = Vector2.ZERO
	state_time_left = maxf(state_time_left - delta, 0.0)
	if state_time_left <= 0.0:
		finish_attack()


func finish_attack() -> void:
	current_attack = BossAttack.NONE
	boss_state = BossState.STALK
	has_hit_player = false
	var pace: float = 0.82 if is_phase_two() else 1.0
	next_decision_left = maxf(decision_cooldown * pace, 0.25)


# ========================================
# DAMAGE & PROJECTILE HELPERS
# ========================================

func perform_claw_slam_hit() -> void:
	perform_body_circle_hit(slam_target_global, slam_radius, slam_damage)


func perform_body_circle_hit(center_global: Vector2, radius: float, amount: int) -> void:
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
		area.call("take_damage", amount, center_global)
		print("HermitCrabBoss Hit Player for ", amount)
		return


func fire_judgment_gaze() -> void:
	if has_fired_gaze:
		return
	has_fired_gaze = true

	var count: int = gaze_enraged_projectile_count if is_phase_two() else gaze_projectile_count
	if count < 1:
		count = 1

	var spread_rad: float = deg_to_rad(gaze_spread_degrees)
	var base_angle: float = attack_direction.angle()
	var spawn_parent: Node = get_tree().current_scene
	if spawn_parent == null:
		spawn_parent = get_parent()

	for i in range(count):
		var t: float = 0.0
		if count > 1:
			t = float(i) / float(count - 1) - 0.5
		var angle: float = base_angle + t * spread_rad
		var dir: Vector2 = Vector2.from_angle(angle)

		var proj: Area2D = PROJECTILE_SCENE.instantiate() as Area2D
		proj.global_position = global_position + dir * 56.0
		proj.call("setup", dir, gaze_projectile_speed, gaze_projectile_damage)
		spawn_parent.call_deferred("add_child", proj)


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

	var final_damage: int = amount
	if boss_state == BossState.SHELL_GUARD:
		final_damage = maxi(int(round(float(amount) * shell_guard_damage_scale)), 1)
		print("HermitCrabBoss SHELL GUARD! Reduced damage: ", final_damage)
	elif boss_state == BossState.EXPOSED:
		final_damage = maxi(int(round(float(amount) * shell_exposed_damage_scale)), 1)
		print("HermitCrabBoss EXPOSED! Bonus damage: ", final_damage)

	health = maxi(health - final_damage, 0)
	hit_flash_time_left = hit_flash_duration
	animated_sprite_2d.self_modulate = normal_sprite_color * Color(1.0, 0.55, 0.55, 1.0)
	update_boss_hud()
	queue_redraw()

	print(boss_name, " HP: ", health, "/", max_health)

	if health <= 0:
		die()


func apply_knockback(direction: Vector2, distance: float, duration: float) -> void:
	if is_dead or boss_state == BossState.SHELL_GUARD or boss_state == BossState.SHELL_SURGE:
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
		boss_state = BossState.STALK
		next_decision_left = 0.85
		boss_panel.show()
		update_boss_hud()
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
			boss_state = BossState.STALK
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
# VISUAL PLACEHOLDER + TELEGRAPHS
# ========================================

func _draw() -> void:
	# 1. BAYANGAN RAKSASA DI BAWAH BOSS
	if shadow_enabled:
		var mid_w: float = maxf(shadow_width, 40.0)
		var edge_w: float = maxf(mid_w - 32.0, 20.0)
		var cx: float = shadow_offset.x
		var cy: float = shadow_offset.y
		draw_rect(Rect2(cx - edge_w * 0.5, cy - 12.0, edge_w, 6.0), shadow_color)
		draw_rect(Rect2(cx - mid_w * 0.5, cy - 6.0, mid_w, 12.0), shadow_color)
		draw_rect(Rect2(cx - edge_w * 0.5, cy + 6.0, edge_w, 6.0), shadow_color)

	# 2. TELEGRAPH SERANGAN (SELALU TAMPIL MESKI SPRITE ASLI SUDAH ADA)
	if current_attack == BossAttack.CLAW_SLAM:
		var local_slam: Vector2 = slam_target_global - global_position
		if boss_state == BossState.WINDUP:
			var progress: float = clampf(1.0 - state_time_left / maxf(state_total_duration, 0.01), 0.0, 1.0)
			draw_circle(local_slam, slam_radius, Color(0.88, 0.2, 0.24, 0.14))
			draw_circle(local_slam, slam_radius * progress, Color(0.95, 0.25, 0.25, 0.22))
			draw_arc(local_slam, slam_radius, 0.0, TAU, 64, Color(0.95, 0.3, 0.32, 0.9), 3.0, true)
		elif boss_state == BossState.ACTIVE:
			draw_circle(local_slam, slam_radius, Color(1.0, 0.32, 0.22, 0.42))
			draw_arc(local_slam, slam_radius, 0.0, TAU, 64, Color(1.0, 0.8, 0.55, 0.95), 4.0, true)

	if current_attack == BossAttack.JUDGMENT_GAZE and boss_state == BossState.WINDUP:
		var count: int = gaze_enraged_projectile_count if is_phase_two() else gaze_projectile_count
		var spread_rad: float = deg_to_rad(gaze_spread_degrees)
		var base_angle: float = attack_direction.angle()
		for i in range(count):
			var t: float = 0.0
			if count > 1:
				t = float(i) / float(count - 1) - 0.5
			var dir: Vector2 = Vector2.from_angle(base_angle + t * spread_rad)
			draw_line(Vector2.ZERO, dir * 320.0, Color(0.95, 0.72, 0.32, 0.42), 2.0, true)

	if boss_state == BossState.SHELL_GUARD:
		draw_arc(Vector2.ZERO, 92.0, 0.0, TAU, 48, Color(0.68, 0.76, 0.92, 0.85), 4.0, true)
		draw_line(Vector2.ZERO, attack_direction * 240.0, Color(0.88, 0.35, 0.42, 0.55), 3.0, true)
	elif boss_state == BossState.SHELL_SURGE:
		draw_circle(Vector2.ZERO, shell_surge_radius, Color(0.95, 0.25, 0.25, 0.24))
	elif boss_state == BossState.EXPOSED:
		var pulse: float = 0.55 + 0.45 * sin(anim_time * 10.0)
		draw_arc(Vector2.ZERO, 88.0, 0.0, TAU, 48, Color(1.0, 0.84, 0.45, 0.8 * pulse), 3.0, true)

	# 3. VISUAL PLACEHOLDER KELOMANG RAKSASA BERMATA BANYAK
	if not show_placeholder:
		return

	var breathe: float = sin(anim_time * 2.8) * 3.0
	var flash: bool = hit_flash_time_left > 0.0

	var shell_main: Color = Color(0.24, 0.20, 0.26, 1.0)
	var shell_ridge: Color = Color(0.35, 0.30, 0.38, 1.0)
	var body_color: Color = Color(0.48, 0.36, 0.38, 1.0)
	var claw_color: Color = Color(0.62, 0.34, 0.36, 1.0)

	if boss_state == BossState.SHELL_GUARD:
		shell_main = Color(0.32, 0.34, 0.42, 1.0)
	elif boss_state == BossState.EXPOSED:
		body_color = Color(0.76, 0.58, 0.54, 1.0)

	if flash:
		shell_main = Color.WHITE
		body_color = Color.WHITE
		claw_color = Color.WHITE

	# Cangkang raksasa di punggung
	draw_circle(Vector2(18, -16 + breathe * 0.5), 62.0, shell_main)
	draw_circle(Vector2(44, -26 + breathe * 0.5), 42.0, shell_ridge)
	draw_circle(Vector2(66, -34 + breathe * 0.5), 24.0, shell_main)

	# Tubuh lunak kelomang (lebih keluar saat EXPOSED, masuk saat SHELL_GUARD)
	if boss_state != BossState.SHELL_GUARD:
		var body_x: float = -34.0 if boss_state != BossState.EXPOSED else -52.0
		draw_rect(Rect2(body_x - 32.0, -24.0 + breathe, 64.0, 56.0), body_color)

		# Capit raksasa (terangkat saat CLAW_SLAM windup)
		var claw_lift: float = -22.0 if (current_attack == BossAttack.CLAW_SLAM and boss_state == BossState.WINDUP) else 0.0
		draw_rect(Rect2(body_x - 54.0, -6.0 + breathe + claw_lift, 32.0, 26.0), claw_color)
		draw_rect(Rect2(body_x - 42.0, 22.0 + breathe, 26.0, 20.0), claw_color)

	# 7 MATA MENGHAKIMI YANG MELACAK YUZA
	var look_dir: Vector2 = Vector2.LEFT
	if is_instance_valid(target_player):
		var d: Vector2 = get_target_position() - global_position
		if not d.is_zero_approx():
			look_dir = d.normalized()

	var eye_positions: Array[Vector2] = [
		Vector2(-32, -16 + breathe),
		Vector2(-18, -26 + breathe),
		Vector2(-12, -4 + breathe),
		Vector2(-36, 6 + breathe),
		Vector2(6, -32 + breathe * 0.5),
		Vector2(16, -8 + breathe * 0.5),
		Vector2(34, -22 + breathe * 0.5)
	]

	var iris_color: Color = Color(0.84, 0.22, 0.26, 1.0)
	if current_attack == BossAttack.JUDGMENT_GAZE and boss_state == BossState.WINDUP:
		iris_color = Color(1.0, 0.78, 0.25, 1.0)

	for eye_pos in eye_positions:
		var eye_r: float = 8.0
		draw_circle(eye_pos, eye_r, Color(0.92, 0.89, 0.85, 1.0))
		draw_circle(eye_pos + look_dir * 2.5, 4.2, iris_color)
		draw_circle(eye_pos + look_dir * 3.0, 2.0, Color(0.06, 0.04, 0.07, 1.0))
