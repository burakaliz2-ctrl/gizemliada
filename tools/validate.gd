extends Node
## Otomatik oynanış doğrulaması. Sahneyi kurar, temel sistemleri sınar ve
## başarısız olursa sıfırdan farklı çıkış koduyla kapanır.

var main: Node
var failures: Array[String] = []


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame

	if main.hud == null:
		_fail("HUD yüklenmedi")
		await _finish()
		return

	if not get_tree().paused:
		_fail("Oyun başlangıç ekranında duraklatılmadı")
	if main.hud._start_overlay == null or not main.hud._start_overlay.visible:
		_fail("Başlangıç ekranı görünmüyor")

	main.hud.begin_game()
	if get_tree().paused:
		_fail("Keşfe Başla oyunu başlatmadı")
	if not GameState.game_is_running:
		_fail("Oyun durumu başlatılmadı")
	for i in 40:
		await get_tree().physics_frame

	await get_tree().process_frame
	_check_layout()
	_check_world()
	await _check_movement()
	await _check_camera_collision()
	await _check_pause()
	await _check_interact()
	_check_collectibles()
	await _check_quest_completion()
	await _finish()


func _check_layout() -> void:
	var quest := main.hud._quest_panel as Control
	var counter := main.hud._counter_panel as Control
	var controls := _find_named(main.hud, "Controls") as Control
	var prompt := main.hud._prompt_panel as Control
	var toast := main.hud._toast_panel as Control
	var panels: Array[Control] = [quest, counter, controls, prompt, toast]
	for panel in panels:
		if panel == null:
			_fail("Arayüz paneli bulunamadı")
			return
	var view := get_viewport().get_visible_rect()
	for panel in panels:
		var rect := panel.get_global_rect()
		if rect.position.x < -1.0 or rect.position.y < -1.0:
			_fail("%s ekran dışına taşıyor: %s" % [panel.name, str(rect)])
		if rect.end.x > view.size.x + 1.0 or rect.end.y > view.size.y + 1.0:
			_fail("%s ekran dışına taşıyor: %s" % [panel.name, str(rect)])
	if quest.get_global_rect().intersects(counter.get_global_rect()):
		_fail("Görev paneli sayaçla çakışıyor")
	if quest.get_global_rect().intersects(toast.get_global_rect()):
		_fail("Görev paneli bildirimle çakışıyor")
	if prompt.get_global_rect().intersects(controls.get_global_rect()):
		_fail("Etkileşim istemi kontrol paneliyle çakışıyor")
	print("ARAYÜZ: paneller çakışmıyor")


func _check_world() -> void:
	if main.island == null:
		_fail("Ada düğümü yok")
		return
	var island: IslandWorld = main.island
	if island.terrain == null:
		_fail("Arazi üreticisi yok")
	if island.regions.size() != 4:
		_fail("Bölge sayısı 4 değil: %d" % island.regions.size())

	var spawn: Vector3 = island.get_spawn_position()
	if spawn.y < 1.0:
		_fail("Başlangıç noktası su altında: %.2f" % spawn.y)
	if main.player.global_position.distance_to(spawn) > 1.2:
		_fail(
			"Oyuncu başlangıç noktasından uzakta: %.2f" % main.player.global_position.distance_to(spawn)
		)
	if not main.player.is_on_floor():
		_fail("Oyuncu zeminde değil (y=%.2f)" % main.player.global_position.y)
	if main.player.camera_rig == null:
		_fail("Kamera rig yok")

	if main.island.get_node_or_null("Sea") == null and _find_named(main.island, "Sea") == null:
		_fail("Deniz yüzeyi yok")
	if _find_named(main.island, "Lake") == null:
		_fail("Göl yüzeyi yok")
	if _find_named(main.island, "Waterfall") == null:
		_fail("Şelale yok")

	var min_lake := 999.0
	for iz in 9:
		for ix in 9:
			var lx := TerrainGenerator.LAKE_CENTER.x - 8.0 + float(ix) * 2.0
			var lz := TerrainGenerator.LAKE_CENTER.y - 8.0 + float(iz) * 2.0
			if Vector2(lx, lz).distance_to(TerrainGenerator.LAKE_CENTER) > 8.0:
				continue
			min_lake = minf(min_lake, island.terrain.height_at(lx, lz))
	if min_lake < 1.0:
		_fail("Göl çok derin (en düşük zemin %.2f)" % min_lake)
	print("GÖL: en düşük zemin %.2f, su %.2f" % [min_lake, TerrainGenerator.LAKE_LEVEL])

	var multimesh_count := 0
	var instance_total := 0
	for node in _all_nodes(main.island):
		if node is MultiMeshInstance3D:
			multimesh_count += 1
			var mm := (node as MultiMeshInstance3D).multimesh
			if mm != null:
				instance_total += mm.instance_count
	if multimesh_count < 5:
		_fail("MultiMesh grubu az: %d" % multimesh_count)
	if instance_total < 300:
		_fail("Yerleştirilen bitki/çevre sayısı az: %d" % instance_total)
	print("DÜNYA: bölge=%d, multimesh=%d, örnek=%d" % [island.regions.size(), multimesh_count, instance_total])

	if main.island._ruins == null:
		_fail("Kalıntılar kurulmadı")
	elif main.island._ruins.beacon == null:
		_fail("Görev ışık sütunu yok")


func _check_movement() -> void:
	var start: Vector3 = main.player.global_position
	Input.action_press("move_forward")
	for i in 34:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await get_tree().process_frame
	var moved := Vector2(
		main.player.global_position.x - start.x, main.player.global_position.z - start.z
	).length()
	if moved < 0.8:
		_fail("Oyuncu hareket etmedi: %.2f m" % moved)
	else:
		print("HAREKET: %.2f m" % moved)
	if main.player.global_position.y < -0.5:
		_fail("Hareket sonrası oyuncu su altında")

	# Suya düşen oyuncu başlangıca dönmeli.
	var spawn: Vector3 = main.island.get_spawn_position()
	main.player.global_position = Vector3(0.0, -5.0, 0.0)
	main.player.velocity = Vector3.ZERO
	for i in 4:
		await get_tree().physics_frame
	if main.player.global_position.distance_to(spawn) > 1.5:
		_fail("Suya düşünce yeniden doğma çalışmadı")


func _check_camera_collision() -> void:
	var player = main.player
	var wall := StaticBody3D.new()
	wall.name = "TestWall"
	wall.collision_layer = 1
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(6.0, 4.0, 0.4)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	main.add_child(wall)
	wall.global_position = player.global_position + Vector3(0.0, 1.5, 3.0)
	player.camera_rig.set_view(0.0, 0.0)
	for i in 6:
		await get_tree().physics_frame
	var camera_distance: float = player.camera_rig._camera.position.z
	if camera_distance > 3.0:
		_fail("Kamera engelin arkasına geçti (mesafe %.2f)" % camera_distance)
	else:
		print("KAMERA: engel önünde kaldı (%.2f m)" % camera_distance)
	wall.queue_free()
	await get_tree().process_frame


func _check_pause() -> void:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	main.hud._unhandled_input(event)
	await get_tree().process_frame
	if not get_tree().paused:
		_fail("ESC oyunu duraklatmadı")
	if not main.hud._pause_overlay.visible:
		_fail("ESC duraklatma ekranı görünmüyor")
	if GameState.game_is_running:
		_fail("Duraklatınca oyun durumu kapanmadı")
	main.hud._unhandled_input(event)
	await get_tree().process_frame
	if get_tree().paused:
		_fail("ESC ile devam edilemedi")
	if not GameState.game_is_running:
		_fail("Devam edince oyun durumu açılmadı")
	print("DURAKLATMA: ESC aç/kapa çalışıyor")


func _check_interact() -> void:
	var shards := get_tree().get_nodes_in_group("collectibles")
	if shards.is_empty():
		_fail("Etkileşim testi için Ay Taşı yok")
		return
	var target := shards[0] as Node3D
	if target == null:
		_fail("Etkileşim hedefi Node3D değil")
		return

	main.player.global_position = target.global_position + Vector3(0.0, 0.0, 1.7)
	main.player.velocity = Vector3.ZERO
	for i in 8:
		await get_tree().physics_frame
	if not main.hud._prompt_panel.visible or main.hud._prompt_label.text.is_empty():
		_fail("Yakındaki Ay Taşı için etkileşim istemi çıkmadı")
		return

	var before := GameState.collected_shards
	Input.action_press("interact")
	await get_tree().physics_frame
	Input.action_release("interact")
	for i in 3:
		await get_tree().physics_frame
	if GameState.collected_shards != before + 1:
		_fail("E tuşu Ay Taşı toplamadı (%d -> %d)" % [before, GameState.collected_shards])
	else:
		print("ETKİLEŞİM: E ile Ay Taşı toplandı")


func _check_collectibles() -> void:
	var shards := get_tree().get_nodes_in_group("collectibles")
	if shards.size() != 6:
		_fail("Ay Taşı sayısı 6 değil: %d" % shards.size())
	for node in shards:
		var shard := node as Node3D
		if shard == null:
			_fail("Ay Taşı düğümü Node3D değil")
			continue
		if not shard.is_in_group("interactable"):
			_fail("Ay Taşı etkileşim grubunda değil")
		if shard.global_position.y < 0.8:
			_fail("Ay Taşı su altında veya zemine gömülü: %.2f" % shard.global_position.y)
	print("TOPLANABİLİR: %d" % shards.size())


func _check_quest_completion() -> void:
	var shards := get_tree().get_nodes_in_group("collectibles")
	for node in shards:
		if is_instance_valid(node):
			node.call("interact", main.player)
	await get_tree().process_frame
	await get_tree().process_frame
	if GameState.collected_shards != 6:
		_fail("Toplanan taş sayısı 6 değil: %d" % GameState.collected_shards)
	if not GameState.quest_completed:
		_fail("Görev tamamlanmadı")
	if main.island._ruins.beacon != null and not main.island._ruins.beacon.visible:
		_fail("Görev tamamlanınca ışık sütunu açılmadı")
	print("GÖREV: %d/%d, tamamlandı=%s" % [
		GameState.collected_shards, GameState.QUEST_GOAL, str(GameState.quest_completed)
	])


func _find_named(root: Node, name_value: String) -> Node:
	for node in _all_nodes(root):
		if node.name == name_value:
			return node
	return null


func _all_nodes(root: Node) -> Array[Node]:
	var result: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		result.append(node)
		for child in node.get_children():
			stack.append(child)
	return result


func _fail(message: String) -> void:
	failures.append(message)
	printerr("DOĞRULAMA HATASI: " + message)


func _finish() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if failures.is_empty():
		print("DOĞRULAMA: TÜM KONTROLLER GEÇTİ")
		get_tree().quit(0)
	else:
		printerr("DOĞRULAMA: %d HATA" % failures.size())
		for failure in failures:
			printerr(" - " + failure)
		get_tree().quit(1)
