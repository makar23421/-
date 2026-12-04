extends Node2D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")

const SAVE_PATH := "user://echoes_save.json"
const TRAIN_X := -500.0
const STATION_X := 520.0

var echo_active := false
var echo_energy := 100.0
var metal := 0
var fuel := 3
var echo_shards := 0
var repaired := false
var game_won := false
var player: CharacterBody2D
var enemy: CharacterBody2D
var hud: CanvasLayer
var status_label: Label
var objective_label: Label
var toast_label: Label
var toast_time := 0.0
var pickups: Array[Dictionary] = []
var present_station: Node2D
var echo_station: Node2D
var present_bridge: Node2D
var echo_bridge: Node2D
var train_marker: Node2D
var station_marker: Node2D

func _ready() -> void:
	create_world()
	load_game()
	create_ui()
	refresh_echo()
	show_toast("Добро пожаловать на последний маршрут. Найдите детали на станции.")

func create_world() -> void:
	var background := ColorRect.new()
	background.position = Vector2(-1400, -500)
	background.size = Vector2(3400, 1100)
	background.color = Color("111725")
	add_child(background)

	# Distant ruined skyline.
	for i in range(24):
		var building := ColorRect.new()
		building.position = Vector2(-1100 + i * 145, 85 - randf_range(0, 100))
		building.size = Vector2(randf_range(55, 120), randf_range(120, 280))
		building.color = Color("1b2433")
		add_child(building)

	var ground := ColorRect.new()
	ground.position = Vector2(-1400, 300)
	ground.size = Vector2(3400, 75)
	ground.color = Color("303747")
	add_child(ground)
	for i in range(-10, 28):
		var rail := ColorRect.new()
		rail.position = Vector2(i * 128, 342)
		rail.size = Vector2(94, 8)
		rail.color = Color("72717a")
		add_child(rail)

	create_train()
	create_station()
	create_resources()
	create_player()
	create_enemy()
	create_snow()

func create_train() -> void:
	for i in range(3):
		var wagon := Node2D.new()
		wagon.position = Vector2(TRAIN_X - 180 + i * 205, 255)
		add_child(wagon)
		var body := ColorRect.new()
		body.position = Vector2(-92, -54)
		body.size = Vector2(184, 104)
		body.color = Color("a9473d") if i == 0 else Color("405b70")
		wagon.add_child(body)
		var window := ColorRect.new()
		window.position = Vector2(-55, -34)
		window.size = Vector2(42, 30)
		window.color = Color("f6c875")
		wagon.add_child(window)
		for wheel_x in [-58.0, 54.0]:
			var wheel := ColorRect.new()
			wheel.position = Vector2(wheel_x, 42)
			wheel.size = Vector2(28, 28)
			wheel.color = Color("151922")
			wagon.add_child(wheel)
	var title := make_label("ПОСЛЕДНИЙ ПОЕЗД", Vector2(TRAIN_X - 240, 145), 18, Color("f6c875"))
	add_child(title)
	train_marker = Node2D.new()
	train_marker.position = Vector2(TRAIN_X, 280)
	add_child(train_marker)

func create_station() -> void:
	present_station = Node2D.new()
	present_station.position = Vector2(STATION_X, 170)
	add_child(present_station)
	var building := ColorRect.new()
	building.position = Vector2(-155, 0)
	building.size = Vector2(310, 130)
	building.color = Color("303a4a")
	present_station.add_child(building)
	var roof := ColorRect.new()
	roof.position = Vector2(-170, -18)
	roof.size = Vector2(340, 24)
	roof.color = Color("566174")
	present_station.add_child(roof)
	var sign := make_label("СТАНЦИЯ 09", Vector2(-86, 24), 22, Color("d6d8d1"))
	present_station.add_child(sign)

	echo_station = Node2D.new()
	echo_station.position = present_station.position
	add_child(echo_station)
	var echo_glow := ColorRect.new()
	echo_glow.position = Vector2(-155, 0)
	echo_glow.size = Vector2(310, 130)
	echo_glow.color = Color(0.12, 0.55, 0.83, 0.38)
	echo_station.add_child(echo_glow)
	for i in range(4):
		var ghost := ColorRect.new()
		ghost.position = Vector2(-115 + i * 68, 46)
		ghost.size = Vector2(18, 54)
		ghost.color = Color(0.55, 0.88, 1.0, 0.75)
		echo_station.add_child(ghost)
	var echo_text := make_label("ЭХО: 1987", Vector2(-74, 10), 18, Color("a9eaff"))
	echo_station.add_child(echo_text)

	present_bridge = Node2D.new()
	present_bridge.position = Vector2(990, 286)
	add_child(present_bridge)
	add_visual(present_bridge, Vector2(-125, -12), Vector2(250, 24), Color("38333b"))
	var broken := make_label("МОСТ РАЗРУШЕН", Vector2(-92, -54), 14, Color("e59482"))
	present_bridge.add_child(broken)
	echo_bridge = Node2D.new()
	echo_bridge.position = present_bridge.position
	add_child(echo_bridge)
	add_visual(echo_bridge, Vector2(-125, -12), Vector2(250, 24), Color("6fc6dc"))
	var whole := make_label("МОСТ В ПРОШЛОМ", Vector2(-84, -54), 14, Color("a9eaff"))
	echo_bridge.add_child(whole)
	station_marker = Node2D.new()
	station_marker.position = Vector2(STATION_X, 280)
	add_child(station_marker)

func create_resources() -> void:
	make_pickup("metal", Vector2(420, 285), "МЕТАЛЛ")
	make_pickup("metal", Vector2(580, 285), "МЕТАЛЛ")
	make_pickup("fuel", Vector2(650, 285), "ТОПЛИВО")
	make_pickup("echo", Vector2(520, 265), "ОСКОЛОК ЭХА", true)
	make_pickup("echo", Vector2(760, 265), "ОСКОЛОК ЭХА", true)

func make_pickup(kind: String, at: Vector2, caption: String, echo_only := false) -> void:
	var item := Node2D.new()
	item.position = at
	item.set_meta("kind", kind)
	item.set_meta("caption", caption)
	item.set_meta("echo_only", echo_only)
	var color := Color("f0b858") if kind == "metal" else (Color("ec7651") if kind == "fuel" else Color("76ddff"))
	add_visual(item, Vector2(-11, -11), Vector2(22, 22), color)
	var name_label := make_label(caption, Vector2(-35, -38), 11, color)
	item.add_child(name_label)
	add_child(item)
	pickups.append({"node": item, "kind": kind, "echo_only": echo_only, "taken": false})

func create_player() -> void:
	player = CharacterBody2D.new()
	player.set_script(PlayerScript)
	player.position = Vector2(TRAIN_X + 100, 265)
	var shape := CollisionShape2D.new()
	var capsule := RectangleShape2D.new()
	capsule.size = Vector2(22, 38)
	shape.shape = capsule
	player.add_child(shape)
	var coat := ColorRect.new()
	coat.position = Vector2(-11, -20)
	coat.size = Vector2(22, 38)
	coat.color = Color("d5b18a")
	player.add_child(coat)
	var scarf := ColorRect.new()
	scarf.position = Vector2(-11, -4)
	scarf.size = Vector2(22, 8)
	scarf.color = Color("bc594c")
	player.add_child(scarf)
	var camera := Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	camera.limit_left = -1350
	camera.limit_right = 1950
	camera.limit_top = -350
	camera.limit_bottom = 600
	player.add_child(camera)
	add_child(player)

func create_enemy() -> void:
	enemy = CharacterBody2D.new()
	enemy.set_script(EnemyScript)
	enemy.position = Vector2(680, 265)
	enemy.target = player
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28, 44)
	shape.shape = rect
	enemy.add_child(shape)
	var body := ColorRect.new()
	body.position = Vector2(-14, -22)
	body.size = Vector2(28, 44)
	body.color = Color("a9304a")
	enemy.add_child(body)
	var eye := ColorRect.new()
	eye.position = Vector2(-7, -13)
	eye.size = Vector2(14, 5)
	eye.color = Color("ffcad0")
	enemy.add_child(eye)
	add_child(enemy)

func create_snow() -> void:
	for i in range(60):
		var flake := ColorRect.new()
		flake.name = "snow_%d" % i
		flake.size = Vector2(3, 3)
		flake.position = Vector2(randf_range(-1200, 1700), randf_range(-250, 450))
		flake.color = Color(0.85, 0.92, 1.0, 0.75)
		add_child(flake)

func create_ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var panel := ColorRect.new()
	panel.position = Vector2(16, 16)
	panel.size = Vector2(360, 132)
	panel.color = Color(0.035, 0.055, 0.09, 0.88)
	hud.add_child(panel)
	status_label = Label.new()
	status_label.position = Vector2(30, 25)
	status_label.add_theme_font_size_override("font_size", 17)
	hud.add_child(status_label)
	objective_label = Label.new()
	objective_label.position = Vector2(30, 160)
	objective_label.add_theme_font_size_override("font_size", 17)
	hud.add_child(objective_label)
	var controls := Label.new()
	controls.position = Vector2(20, 650)
	controls.text = "WASD — движение   E — действие   Q — Эхо   F5 — сохранить   F9 — загрузить"
	controls.add_theme_font_size_override("font_size", 15)
	hud.add_child(controls)
	toast_label = Label.new()
	toast_label.position = Vector2(400, 30)
	toast_label.add_theme_font_size_override("font_size", 20)
	toast_label.add_theme_color_override("font_color", Color("ffe5ad"))
	hud.add_child(toast_label)

func _process(delta: float) -> void:
	echo_energy = minf(100.0, echo_energy + delta * 2.0)
	if toast_time > 0.0:
		toast_time -= delta
		if toast_time <= 0.0:
			toast_label.text = ""
	for child in get_children():
		if child is ColorRect and child.name.begins_with("snow_"):
			child.position.y += 25.0 * delta
			child.position.x += sin(Time.get_ticks_msec() * 0.001 + child.position.y) * 7.0 * delta
			if child.position.y > 480:
				child.position.y = -250
	update_hud()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("echo_scan"):
		toggle_echo()
	elif event.is_action_pressed("interact"):
		interact()
	elif event.is_action_pressed("save"):
		save_game()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		load_game()

func interact() -> void:
	if not is_instance_valid(player):
		return
	var nearest: Dictionary = {}
	var nearest_distance := 58.0
	for pickup in pickups:
		if pickup.taken or not is_instance_valid(pickup.node):
			continue
		if pickup.echo_only and not echo_active:
			continue
		var distance: float = player.global_position.distance_to(pickup.node.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = pickup
	if not nearest.is_empty():
		collect_pickup(nearest)
		return
	if player.global_position.distance_to(train_marker.global_position) < 115:
		if not repaired:
			if metal >= 2 and echo_shards >= 2:
				metal -= 2
			repaired = true
				game_won = true
				show_toast("Двигатель восстановлен. Сигнал зовёт дальше… Демоверсия пройдена!")
				else:
				show_toast("Для ремонта нужно 2 металла и 2 осколка Эха.")
		else:
			show_toast("Поезд готов к следующему маршруту. Это конец демоверсии.")
		return
	show_toast("Здесь нечего взять. Ищите мерцающие предметы у станции.")

func collect_pickup(pickup: Dictionary) -> void:
	pickup.taken = true
	pickup.node.queue_free()
	match pickup.kind:
		"metal":
			metal += 1
			show_toast("Металл получен.")
		"fuel":
			fuel += 1
			show_toast("Топливо получено.")
		"echo":
			echo_shards += 1
			echo_energy = minf(100.0, echo_energy + 30.0)
			show_toast("Осколок Эха. Его голос звучит знакомо…")

func toggle_echo() -> void:
	if echo_energy < 20.0:
		show_toast("Недостаточно энергии Эха.")
		return
	echo_energy -= 20.0
	echo_active = not echo_active
	refresh_echo()
	show_toast("Временной слой: " + ("ЭХО" if echo_active else "НАСТОЯЩЕЕ"))

func refresh_echo() -> void:
	if is_instance_valid(present_station):
		present_station.visible = not echo_active
		echo_station.visible = echo_active
		present_bridge.visible = not echo_active
		echo_bridge.visible = echo_active
	if is_instance_valid(enemy):
		enemy.visible = echo_active
		enemy.set_physics_process(echo_active)
	for pickup in pickups:
		if pickup.taken or not is_instance_valid(pickup.node):
			continue
		pickup.node.visible = not pickup.echo_only or echo_active

func update_hud() -> void:
	if not is_instance_valid(player):
		return
	status_label.text = "ЭХО: %s    ЭНЕРГИЯ: %d%%\nЗДОРОВЬЕ: %d    МЕТАЛЛ: %d\nОСКОЛКИ: %d/2    ТОПЛИВО: %d" % ["АКТИВНО" if echo_active else "НАСТОЯЩЕЕ", int(echo_energy), player.health, metal, echo_shards, fuel]
	if game_won:
		objective_label.text = "ГЛАВА 1 ЗАВЕРШЕНА\nНажмите E у поезда, чтобы продолжить."
	elif metal >= 2 and echo_shards >= 2:
		objective_label.text = "ЦЕЛЬ: вернитесь к поезду и нажмите E, чтобы починить двигатель."
	else:
		objective_label.text = "ЦЕЛЬ: найдите на станции 2 металла и 2 осколка Эха.\nОсколки видны только в слое Эха (Q)."

func save_game() -> void:
	var data := {"metal": metal, "fuel": fuel, "echo_shards": echo_shards, "echo_energy": echo_energy, "echo_active": echo_active, "repaired": repaired, "player_x": player.position.x, "player_y": player.position.y, "health": player.health, "taken": []}
	for pickup in pickups:
		data.taken.append(pickup.taken)
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		show_toast("Не удалось записать сохранение.")
		return
	file.store_string(JSON.stringify(data))
	file.close()
	show_toast("Игра сохранена.")

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	metal = int(parsed.get("metal", 0))
	fuel = int(parsed.get("fuel", 3))
	echo_shards = int(parsed.get("echo_shards", 0))
	echo_energy = float(parsed.get("echo_energy", 100.0))
	echo_active = bool(parsed.get("echo_active", false))
	repaired = bool(parsed.get("repaired", false))
	game_won = repaired
	if is_instance_valid(player):
		player.position = Vector2(float(parsed.get("player_x", TRAIN_X + 100)), float(parsed.get("player_y", 265)))
		player.health = int(parsed.get("health", 100))
	var taken: Array = parsed.get("taken", [])
	for i in range(mini(taken.size(), pickups.size())):
		if taken[i]:
			pickups[i].taken = true
			if is_instance_valid(pickups[i].node):
				pickups[i].node.queue_free()
	if is_instance_valid(hud):
		refresh_echo()
		show_toast("Сохранение загружено.")

func show_toast(text: String) -> void:
	if not is_instance_valid(toast_label):
		return
	toast_label.text = text
	toast_time = 4.0

func add_visual(parent: Node, pos: Vector2, dimensions: Vector2, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = pos
	rect.size = dimensions
	rect.color = color
	parent.add_child(rect)
	return rect

func make_label(text: String, pos: Vector2, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
