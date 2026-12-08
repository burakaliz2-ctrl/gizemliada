extends Node
## Oyunun küçük ve merkezi durum makinesi.
## Arayüz, toplanabilirler ve görev mantığı birbirine doğrudan bağlanmaz;
## hepsi buradaki sinyaller üzerinden haberleşir.

signal shard_total_changed(collected: int, total: int)
signal quest_changed(title: String, description: String, progress: int, goal: int, completed: bool)
signal notification(text: String)
signal prompt_changed(text: String)
signal mouse_captured_changed(captured: bool)
signal game_started

const QUEST_GOAL := 6

var collected_shards := 0
var total_shards := 0
var quest_completed := false
var game_is_running := false


func reset() -> void:
	collected_shards = 0
	total_shards = 0
	quest_completed = false
	game_is_running = false


func register_shard_total(total: int) -> void:
	total_shards = total
	shard_total_changed.emit(collected_shards, total_shards)
	_emit_quest()


func collect_shard() -> void:
	if quest_completed:
		return
	collected_shards = mini(collected_shards + 1, total_shards)
	if collected_shards >= QUEST_GOAL:
		quest_completed = true
	shard_total_changed.emit(collected_shards, total_shards)
	_emit_quest()
	if quest_completed:
		notification.emit("Görev tamamlandı! Ay Taşları yeniden parlıyor.")
	else:
		notification.emit("Ay Taşı toplandı  (%d/%d)" % [collected_shards, QUEST_GOAL])


func _emit_quest() -> void:
	var progress := mini(collected_shards, QUEST_GOAL)
	if quest_completed:
		quest_changed.emit(
			"KAYIP PARÇALAR",
			"Tüm Ay Taşları bulundu. Antik sunak yeniden ışıldıyor.",
			QUEST_GOAL,
			QUEST_GOAL,
			true
		)
	else:
		quest_changed.emit(
			"KAYIP PARÇALAR",
			"Antik sunağın dağılan 6 Ay Taşı'nı bul ve topla.",
			progress,
			QUEST_GOAL,
			false
		)


func set_prompt(text: String) -> void:
	prompt_changed.emit(text)
