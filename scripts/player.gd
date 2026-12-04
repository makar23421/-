extends CharacterBody2D

var speed := 190.0
var health := 100
var invulnerability := 0.0

func _physics_process(delta: float) -> void:
	invulnerability = maxf(0.0, invulnerability - delta)
	var direction := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if direction.length_squared() > 1.0:
		direction = direction.normalized()
	velocity = direction * speed
	move_and_slide()
	position.y = clampf(position.y, 205.0, 320.0)
	position.x = clampf(position.x, -1250.0, 1850.0)

func take_damage(amount: int) -> void:
	if invulnerability > 0.0:
		return
	health = maxi(0, health - amount)
	invulnerability = 0.75
	modulate = Color(1.0, 0.35, 0.35)
	await get_tree().create_timer(0.15).timeout
	if is_instance_valid(self):
		modulate = Color.WHITE
	if health <= 0:
		health = 100
		global_position = Vector2(-400, 265)
