extends CharacterBody2D

var target: CharacterBody2D
var speed := 65.0
var attack_cooldown := 0.0

func _physics_process(delta: float) -> void:
	attack_cooldown -= delta
	if not is_instance_valid(target):
		return
	var distance := target.global_position - global_position
	if distance.length() > 28:
		velocity = distance.normalized() * speed
		move_and_slide()
	elif attack_cooldown <= 0:
		attack_cooldown = 1.0
		if target.has_method("take_damage"):
			target.take_damage(8)
