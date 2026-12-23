extends Area2D


# ========================================
# RECEIVE DAMAGE
# ========================================

func take_damage(amount: int) -> void:

	var enemy := get_parent()

	if enemy.has_method("take_damage"):

		enemy.call("take_damage", amount)


# ========================================
# RECEIVE KNOCKBACK
# ========================================

func apply_knockback(
	direction: Vector2,
	distance: float,
	duration: float
) -> void:

	var enemy := get_parent()

	if enemy.has_method("apply_knockback"):

		enemy.call(
			"apply_knockback",
			direction,
			distance,
			duration
		)
