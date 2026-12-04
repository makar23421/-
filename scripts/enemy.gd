extends CharacterBody2D

var target: CharacterBody2D
var speed := 78.0
var attack_cooldown := 0.0

func _physics_process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if not is_instance_valid(target):
		return
	var offset := target.global_position - global_position
	if offset.length() > 34.0:
		velocity = offset.normalized() * speed
		move_and_slide()
	elif attack_cooldown <= 0.0:
		attack_cooldown = 1.1
		if target.has_method("take_damage"):
			target.take_damage(10)
