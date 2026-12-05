extends Node2D

const SAVE_PATH = "user://echoes_save.json"
const TRAIN_X = -500.0
const STATION_X = 520.0
const ECHO_COST = 20.0

var player: Node2D
var camera: Camera2D
var hud_status: Label
var hud_objective: Label
var hud_message: Label
var echo_active = false
var echo_energy = 100.0
var health = 100
var metal = 0
var fuel = 3
var shards = 0
var repaired = false
var enemy_position = Vector2(700.0, 280.0)
var enemy_cooldown = 0.0
var message_time = 0.0
var pickups = []
var snow = []

func _ready():
	_create_player()
	_create_pickups()
	_create_snow()
	_create_hud()
	_load_game(false)
	_update_hud()
	queue_redraw()

func _create_player():
	player = Node2D.new()
	player.name = "Player"
	player.position = Vector2(TRAIN_X + 100.0, 280.0)
	add_child(player)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	camera.limit_left = -1150
	camera.limit_right = 1600
	camera.limit_top = -100
	camera.limit_bottom = 430
	player.add_child(camera)
	camera.make_current()

func _create_pickups():
	pickups = [
		{"kind": "metal", "position": Vector2(420.0, 280.0), "taken": false},
		{"kind": "metal", "position": Vector2(580.0, 280.0), "taken": false},
		{"kind": "fuel", "position": Vector2(650.0, 280.0), "taken": false},
		{"kind": "shard", "position": Vector2(520.0, 280.0), "taken": false},
		{"kind": "shard", "position": Vector2(760.0, 280.0), "taken": false}
	]

func _create_snow():
	for index in range(65):
		snow.append(Vector2(randf_range(-1000.0, 1500.0), randf_range(-100.0, 380.0)))

func _create_hud():
	var layer = CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	var panel = ColorRect.new()
	panel.position = Vector2(12.0, 12.0)
	panel.size = Vector2(355.0, 112.0)
	panel.color = Color(0.025, 0.045, 0.075, 0.92)
	layer.add_child(panel)
	hud_status = Label.new()
	hud_status.position = Vector2(25.0, 20.0)
	hud_status.add_theme_font_size_override("font_size", 17)
	hud_status.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0))
	layer.add_child(hud_status)
	hud_objective = Label.new()
	hud_objective.position = Vector2(25.0, 136.0)
	hud_objective.add_theme_font_size_override("font_size", 16)
	hud_objective.add_theme_color_override("font_color", Color(1.0, 0.83, 0.53))
	layer.add_child(hud_objective)
	var controls = Label.new()
	controls.position = Vector2(16.0, 330.0)
	controls.text = "WASD / arrows: move     E: interact     Q: Echo     F5: save     F9: load"
	controls.add_theme_font_size_override("font_size", 13)
	controls.add_theme_color_override("font_color", Color(0.82, 0.88, 0.98))
	layer.add_child(controls)
	hud_message = Label.new()
	hud_message.position = Vector2(390.0, 24.0)
	hud_message.size = Vector2(700.0, 64.0)
	hud_message.add_theme_font_size_override("font_size", 20)
	hud_message.add_theme_color_override("font_color", Color(1.0, 0.89, 0.65))
	layer.add_child(hud_message)

func _process(delta):
	if not is_instance_valid(player):
		return
	var direction = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1.0
	if direction.length() > 1.0:
		direction = direction.normalized()
	player.position += direction * 185.0 * delta
	player.position.x = clampf(player.position.x, -1100.0, 1500.0)
	player.position.y = clampf(player.position.y, 205.0, 310.0)
	echo_energy = minf(100.0, echo_energy + delta * 1.8)
	message_time = maxf(0.0, message_time - delta)
	if message_time == 0.0 and is_instance_valid(hud_message):
		hud_message.text = ""
	_update_enemy(delta)
	_update_snow(delta)
	_update_hud()
	queue_redraw()

func _update_enemy(delta):
	enemy_cooldown = maxf(0.0, enemy_cooldown - delta)
	if not echo_active or repaired:
		return
	var offset = player.position - enemy_position
	if offset.length() > 35.0:
		enemy_position += offset.normalized() * 62.0 * delta
	elif enemy_cooldown <= 0.0:
		enemy_cooldown = 1.0
		health = maxi(0, health - 10)
		_show_message("Повторитель настиг вас! Здоровье -10.")
		if health <= 0:
			health = 100
			player.position = Vector2(TRAIN_X + 100.0, 280.0)
			_show_message("Вы очнулись у поезда. Эхо отступило.")

func _update_snow(delta):
	for index in range(snow.size()):
		var flake = snow[index]
		flake.y += 25.0 * delta
		flake.x += sin(Time.get_ticks_msec() * 0.001 + float(index)) * 5.0 * delta
		if flake.y > 400.0:
			flake.y = -80.0
		snow[index] = flake

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Q:
			_toggle_echo()
		elif event.keycode == KEY_E:
			_interact()
		elif event.keycode == KEY_F5:
			_save_game()
		elif event.keycode == KEY_F9:
			_load_game(true)

func _toggle_echo():
	if echo_energy < ECHO_COST:
		_show_message("Недостаточно энергии Эха.")
		return
	echo_energy -= ECHO_COST
	echo_active = not echo_active
	_show_message("Временной слой: " + ("ЭХО" if echo_active else "НАСТОЯЩЕЕ"))

func _interact():
	var nearest_index = -1
	var nearest_distance = 56.0
	for index in range(pickups.size()):
		var item = pickups[index]
		if item["taken"]:
			continue
		if item["kind"] == "shard" and not echo_active:
			continue
		var distance = player.position.distance_to(item["position"])
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = index
	if nearest_index >= 0:
		var item = pickups[nearest_index]
		item["taken"] = true
		pickups[nearest_index] = item
		if item["kind"] == "metal":
			metal += 1
			_show_message("Металлолом добавлен в инвентарь.")
		elif item["kind"] == "fuel":
			fuel += 1
			_show_message("Топливо добавлено в запас.")
		else:
			shards += 1
			echo_energy = minf(100.0, echo_energy + 25.0)
			_show_message("Осколок Эха собран.")
		return
	if player.position.distance_to(Vector2(TRAIN_X, 280.0)) < 145.0:
		if repaired:
			_show_message("Двигатель работает. Демоверсия завершена.")
		elif metal >= 2 and shards >= 2:
			metal -= 2
			repaired = true
			echo_active = false
			_show_message("Двигатель восстановлен! Глава 1 завершена.")
		else:
			_show_message("Нужны 2 металла и 2 осколка Эха для ремонта.")
	else:
		_show_message("Поблизости нет предметов для взаимодействия.")

func _update_hud():
	if not is_instance_valid(hud_status):
		return
	hud_status.text = "ЭХО: %s    ЭНЕРГИЯ: %d%%\nЗДОРОВЬЕ: %d    МЕТАЛЛ: %d\nОСКОЛКИ: %d/2    ТОПЛИВО: %d" % ["АКТИВНО" if echo_active else "НАСТОЯЩЕЕ", int(echo_energy), health, metal, shards, fuel]
	if repaired:
		hud_objective.text = "ГЛАВА 1 ЗАВЕРШЕНА\nНажмите E у поезда."
	elif metal >= 2 and shards >= 2:
		hud_objective.text = "ЦЕЛЬ: вернитесь к поезду и почините двигатель (E)."
	else:
		hud_objective.text = "ЦЕЛЬ: соберите 2 металла и 2 осколка Эха.\nОсколки появляются в режиме Эха (Q)."

func _save_game():
	var taken = []
	for item in pickups:
		taken.append(item["taken"])
	var data = {"player_x": player.position.x, "player_y": player.position.y, "health": health, "metal": metal, "fuel": fuel, "shards": shards, "echo_energy": echo_energy, "echo_active": echo_active, "repaired": repaired, "taken": taken}
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		_show_message("Ошибка сохранения.")
		return
	file.store_string(JSON.stringify(data))
	file.close()
	_show_message("Игра сохранена.")

func _load_game(show_notice):
	if not FileAccess.file_exists(SAVE_PATH):
		if show_notice:
			_show_message("Сохранение не найдено.")
		return
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		_show_message("Не удалось открыть сохранение.")
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		_show_message("Файл сохранения повреждён.")
		return
	player.position = Vector2(float(parsed.get("player_x", TRAIN_X + 100.0)), float(parsed.get("player_y", 280.0)))
	health = int(parsed.get("health", 100))
	metal = int(parsed.get("metal", 0))
	fuel = int(parsed.get("fuel", 3))
	shards = int(parsed.get("shards", 0))
	echo_energy = float(parsed.get("echo_energy", 100.0))
	echo_active = bool(parsed.get("echo_active", false))
	repaired = bool(parsed.get("repaired", false))
	var taken = parsed.get("taken", [])
	for index in range(mini(taken.size(), pickups.size())):
		var item = pickups[index]
		item["taken"] = bool(taken[index])
		pickups[index] = item
	if show_notice:
		_show_message("Сохранение загружено.")

func _show_message(text):
	if is_instance_valid(hud_message):
		hud_message.text = text
		message_time = 3.5

func _draw():
	# Cold twilight sky and layered ruined skyline.
	draw_rect(Rect2(-1400.0, -500.0, 3400.0, 1000.0), Color("111725"))
	for index in range(26):
		var bx = -1150.0 + float(index) * 145.0
		var bh = 115.0 + float((index * 47) % 150)
		draw_rect(Rect2(bx, 300.0 - bh, 110.0, bh), Color("1b2433"))
		for window_index in range(3):
			if (index + window_index) % 3 == 0:
				draw_rect(Rect2(bx + 18.0 + float(window_index) * 27.0, 220.0 - float(window_index) * 24.0, 8.0, 10.0), Color(0.73, 0.63, 0.40, 0.55))
	draw_rect(Rect2(-1400.0, 300.0, 3400.0, 90.0), Color("303747"))
	for rail_index in range(-12, 30):
		draw_rect(Rect2(float(rail_index) * 128.0, 342.0, 94.0, 8.0), Color("72717a"))
	# Track sleepers.
	for sleeper_index in range(-30, 70):
		draw_rect(Rect2(float(sleeper_index) * 40.0, 335.0, 7.0, 21.0), Color("242936"))
	_draw_train()
	_draw_station()
	_draw_pickups()
	_draw_enemy()
	_draw_player()
	for flake in snow:
		draw_rect(Rect2(flake.x, flake.y, 3.0, 3.0), Color(0.84, 0.91, 1.0, 0.72))

func _draw_train():
	for index in range(3):
		var x = TRAIN_X - 180.0 + float(index) * 205.0
		var body_color = Color("a9473d") if index == 0 else Color("405b70")
		draw_rect(Rect2(x - 92.0, 201.0, 184.0, 104.0), body_color)
		draw_rect(Rect2(x - 72.0, 215.0, 42.0, 30.0), Color("f6c875"))
		draw_rect(Rect2(x - 92.0, 196.0, 184.0, 8.0), Color("202b38"))
		draw_rect(Rect2(x - 58.0, 297.0, 28.0, 28.0), Color("151922"))
		draw_rect(Rect2(x + 26.0, 297.0, 28.0, 28.0), Color("151922"))
		draw_rect(Rect2(x - 58.0, 305.0, 28.0, 7.0), Color("616a75"))
		draw_rect(Rect2(x + 26.0, 305.0, 28.0, 7.0), Color("616a75"))
	# warm headlamp glow
	draw_rect(Rect2(TRAIN_X - 370.0, 245.0, 12.0, 22.0), Color("ffd787"))

func _draw_station():
	if echo_active:
		draw_rect(Rect2(STATION_X - 170.0, 150.0, 340.0, 140.0), Color(0.10, 0.38, 0.58, 0.62))
		draw_rect(Rect2(STATION_X - 180.0, 143.0, 360.0, 15.0), Color("66c7df"))
		for ghost_index in range(4):
			var gx = STATION_X - 112.0 + float(ghost_index) * 63.0
			draw_rect(Rect2(gx, 218.0, 16.0, 52.0), Color(0.56, 0.88, 1.0, 0.72))
			draw_rect(Rect2(gx - 3.0, 208.0, 22.0, 15.0), Color(0.56, 0.88, 1.0, 0.72))
		_draw_text("ECHO 1987", Vector2(STATION_X - 55.0, 185.0), 16, Color("b9eeff"))
	else:
		draw_rect(Rect2(STATION_X - 155.0, 170.0, 310.0, 130.0), Color("303a4a"))
		draw_rect(Rect2(STATION_X - 170.0, 152.0, 340.0, 24.0), Color("566174"))
		draw_rect(Rect2(STATION_X - 140.0, 188.0, 45.0, 54.0), Color("f4c572"))
		_draw_text("STATION 09", Vector2(STATION_X - 70.0, 207.0), 18, Color("d6d8d1"))
	# Time bridge: intact in Echo, broken in the present.
	if echo_active:
		draw_rect(Rect2(865.0, 274.0, 250.0, 16.0), Color("6fc6dc"))
		for post_index in range(5):
			draw_rect(Rect2(870.0 + float(post_index) * 57.0, 265.0, 6.0, 28.0), Color("a9eaff"))
	else:
		draw_rect(Rect2(865.0, 274.0, 95.0, 16.0), Color("49424a"))
		draw_rect(Rect2(1020.0, 274.0, 95.0, 16.0), Color("49424a"))

func _draw_pickups():
	for item in pickups:
		if item["taken"]:
			continue
		var kind = item["kind"]
		if kind == "shard" and not echo_active:
			continue
		var p = item["position"]
		var color = Color("f0b858")
		if kind == "fuel":
			color = Color("ec7651")
		elif kind == "shard":
			color = Color("76ddff")
		draw_rect(Rect2(p.x - 10.0, p.y - 10.0, 20.0, 20.0), color)
		draw_rect(Rect2(p.x - 4.0, p.y - 4.0, 8.0, 8.0), Color(1.0, 1.0, 1.0, 0.75))

func _draw_enemy():
	if not echo_active or repaired:
		return
	draw_rect(Rect2(enemy_position.x - 14.0, enemy_position.y - 23.0, 28.0, 46.0), Color("8e2944"))
	draw_rect(Rect2(enemy_position.x - 10.0, enemy_position.y - 20.0, 20.0, 13.0), Color("b95066"))
	draw_rect(Rect2(enemy_position.x - 7.0, enemy_position.y - 12.0, 14.0, 5.0), Color("ffcad0"))
	draw_rect(Rect2(enemy_position.x - 18.0, enemy_position.y + 21.0, 36.0, 5.0), Color(0.5, 0.12, 0.28, 0.35))

func _draw_player():
	var p = player.position
	draw_rect(Rect2(p.x - 11.0, p.y - 20.0, 22.0, 38.0), Color("d5b18a"))
	draw_rect(Rect2(p.x - 12.0, p.y - 23.0, 24.0, 10.0), Color("30313c"))
	draw_rect(Rect2(p.x - 11.0, p.y - 4.0, 22.0, 8.0), Color("bc594c"))
	draw_rect(Rect2(p.x - 7.0, p.y - 15.0, 3.0, 3.0), Color("25242b"))
	draw_rect(Rect2(p.x + 3.0, p.y - 15.0, 3.0, 3.0), Color("25242b"))
	draw_rect(Rect2(p.x - 8.0, p.y + 18.0, 7.0, 7.0), Color("242936"))
	draw_rect(Rect2(p.x + 2.0, p.y + 18.0, 7.0, 7.0), Color("242936"))

func _draw_text(text, position, size, color):
	var font = ThemeDB.fallback_font
	if font != null:
		draw_string(font, position, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
