extends CharacterBody2D

var speed := 170.0
var health := 100
var attack_cooldown := 0.0

func _physics_process(delta: float) -> void:
	attack_cooldown -= delta
	var direction := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if direction.length() > 1.0:
		direction = direction.normalized()
	velocity = direction * speed
	move_and_slide()

	if position.y > 315:
		position.y = 315
	if position.y < 180:
		position.y = 180

func take_damage(amount: int) -> void:
	health = max(0, health - amount)
	modulate = Color.RED
	await get_tree().create_timer(0.12).timeout
	modulate = Color.WHITE
