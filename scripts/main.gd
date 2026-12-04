extends Node2D

const Player = preload("res://scripts/player.gd")
const Enemy = preload("res://scripts/enemy.gd")

var echo_active := false
var echo_energy := 100.0
var metal := 0
var fuel := 3
var save_path := "user://echoes_save.json"

var player: CharacterBody2D
var enemy: CharacterBody2D
var canvas: CanvasLayer
var label: Label
var hint: Label
var station_present: Node2D
var station_echo: Node2D
var bridge_present: StaticBody2D
var bridge_echo: StaticBody2D

func _ready() -> void:
	load_save()
	create_world()
	create_ui()

func create_world() -> void:
	# Background
	var bg := ColorRect.new()
	bg.size = Vector2(3000, 720)
	bg.position = Vector2(-1200, -360)
	bg.color = Color("171b2a")
	add_child(bg)

	# Ground
	for i in range(-8, 16):
		var tile := ColorRect.new()
		tile.size = Vector2(128, 64)
		tile.position = Vector2(i * 128, 300)
		tile.color = Color("31354a")
		add_child(tile)

	create_train()
	create_station()
	create_bridge()
	create_player()
	create_enemy()
	create_snow()

func create_train() -> void:
	for i in range(3):
		var wagon := CharacterBody2D.new()
		wagon.position = Vector2(-620 + i * 210, 250)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(190, 90)
		shape.shape = rect
		wagon.add_child(shape)
		var body := ColorRect.new()
		body.size = Vector2(190, 90)
		body.position = Vector2(-95, -45)
		body.color = Color("394a63") if i == 0 else Color("50647d")
		wagon.add_child(body)
		add_child(wagon)
		var wheel := ColorRect.new()
		wheel.size = Vector2(32, 32)
		wheel.position = Vector2(-65 + i * 210 - 16, 300)
		wheel.color = Color("11131a")
		add_child(wheel)

func create_station() -> void:
	station_present = Node2D.new()
	station_present.position = Vector2(520, 160)
	var building := ColorRect.new()
	building.size = Vector2(300, 140)
	building.position = Vector2(-150, 0)
	building.color = Color("28303d")
	station_present.add_child(building)
	var sign := Label.new()
	sign.text = "ЗАБРОШЕННАЯ СТАНЦИЯ"
	sign.position = Vector2(-120, 10)
	station_present.add_child(sign)
	add_child(station_present)

	station_echo = Node2D.new()
	station_echo.position = Vector2(520, 160)
	var echo_glow := ColorRect.new()
	echo_glow.size = Vector2(300, 140)
	echo_glow.position = Vector2(-150, 0)
	echo_glow.color = Color(0.25, 0.75, 1.0, 0.16)
	station_echo.add_child(echo_glow)
	for i in range(3):
		var ghost := ColorRect.new()
		ghost.size = Vector2(18, 42)
		ghost.position = Vector2(-100 + i * 90, 50)
		ghost.color = Color(0.55, 0.82, 1.0, 0.45)
		station_echo.add_child(ghost)
	add_child(station_echo)
	station_echo.visible = false

func create_bridge() -> void:
	bridge_present = create_bridge_body(Color("454552"), false)
	bridge_present.position = Vector2(1010, 270)
	add_child(bridge_present)
	bridge_present.collision_layer = 1

	bridge_echo = create_bridge_body(Color("73858f"), true)
	bridge_echo.position = Vector2(1010, 270)
	bridge_echo.visible = false
	add_child(bridge_echo)
	bridge_echo.collision_layer = 0

func create_bridge_body(color: Color, echo: bool) -> StaticBody2D:
	var body := StaticBody2D.new()
	var visual := ColorRect.new()
	visual.size = Vector2(250, 28)
	visual.position = Vector2(-125, -14)
	visual.color = color
	body.add_child(visual)
	var collision := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(250, 28)
	collision.shape = rect
	body.add_child(collision)
	return body

func create_player() -> void:
	player = CharacterBody2D.new()
	player.set_script(Player)
	player.position = Vector2(-500, 260)
	var collision := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 42)
	collision.shape = rect
	player.add_child(collision)
	var body := ColorRect.new()
	body.size = Vector2(24, 42)
	body.position = Vector2(-12, -21)
	body.color = Color("d7b08a")
	player.add_child(body)
	add_child(player)

func create_enemy() -> void:
	enemy = CharacterBody2D.new()
	enemy.set_script(Enemy)
	enemy.position = Vector2(650, 265)
	enemy.target = player
	var collision := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30, 46)
	collision.shape = rect
	enemy.add_child(collision)
	var body := ColorRect.new()
	body.size = Vector2(30, 46)
	body.position = Vector2(-15, -23)
	body.color = Color("801d36")
	enemy.add_child(body)
	add_child(enemy)

func create_snow() -> void:
	for i in range(80):
		var particle := Sprite2D.new()
		var image := Image.create(3, 3, false, Image.FORMAT_RGBA8)
		image.fill(Color(0.85, 0.91, 1.0, 0.8))
		particle.texture = ImageTexture.create_from_image(image)
		particle.position = Vector2(randf_range(-1000, 1300), randf_range(-300, 500))
		particle.name = "snow_%d" % i
		add_child(particle)

func create_ui() -> void:
	canvas = CanvasLayer.new()
	add_child(canvas)
	label = Label.new()
	label.position = Vector2(20, 20)
	canvas.add_child(label)
	hint = Label.new()
	hint.position = Vector2(20, 680)
	canvas.add_child(hint)

func _process(delta: float) -> void:
	if player:
		player.position += Vector2.ZERO
	if echo_energy < 100.0:
		echo_energy = minf(100.0, echo_energy + delta * 1.5)

	for child in get_children():
		if child.name.begins_with("snow_"):
			child.position.y += 35.0 * delta
			child.position.x += sin(Time.get_ticks_msec() * 0.001 + child.position.y) * 8.0 * delta
			if child.position.y > 550:
				child.position.y = -300

	if is_instance_valid(player):
		var cam: Camera2D
		cam = player.get_node_or_null("Camera2D")
		if cam == null:
			cam = Camera2D.new()
			cam.enabled = true
			player.add_child(cam)

	label.text = "ЭХО: %s\nЭнергия: %d/100\nМеталл: %d\nТопливо: %d\nЗдоровье: %d" % ["АКТИВНО" if echo_active else "НАСТОЯЩЕЕ", echo_energy, metal, fuel, player.health if is_instance_valid(player) else 0]

	var close_station := is_instance_valid(player) and absf(player.position.x - 520) < 190
	var close_resource := close_station and not echo_active
	hint.text = "Q — переключить Эхо  |  E — собрать металл"
	if close_resource:
		hint.text += "\nРядом: контейнер с металлом"

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("echo_scan"):
		toggle_echo()
	elif event.is_action_pressed("interact"):
		collect_resource()
	elif event.is_action_pressed("save"):
		save_game()

func toggle_echo() -> void:
	if echo_energy < 25:
		return
	echo_active = not echo_active
	echo_energy -= 25
	station_present.visible = not echo_active
	station_echo.visible = echo_active
	bridge_present.visible = not echo_active
	bridge_present.collision_layer = 0 if echo_active else 1
	bridge_echo.visible = echo_active
	bridge_echo.collision_layer = 1 if echo_active else 0

func collect_resource() -> void:
	if is_instance_valid(player) and absf(player.position.x - 520) < 190 and not echo_active:
		metal += 1

func save_game() -> void:
	var data := {
		"metal": metal,
		"fuel": fuel,
		"echo_energy": echo_energy,
		"echo_active": echo_active,
		"player_x": player.position.x if is_instance_valid(player) else 0,
		"health": player.health if is_instance_valid(player) else 100
	}
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func load_save() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var file := FileAccess.open(save_path, FileAccess.READ)
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		metal = parsed.get("metal", 0)
		fuel = parsed.get("fuel", 3)
		echo_energy = parsed.get("echo_energy", 100)
		echo_active = parsed.get("echo_active", false)
