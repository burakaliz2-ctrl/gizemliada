extends Node
## Proje ayarlarındaki input haritasını doğrular.
## Proje ayarları bozulsa bile oyunun kontrolleri çalışmaya devam eder.

const ACTION_KEYS := {
	"move_forward": KEY_W,
	"move_back": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"jump": KEY_SPACE,
	"sprint": KEY_SHIFT,
	"interact": KEY_E,
}


func _enter_tree() -> void:
	for action: String in ACTION_KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		var event := InputEventKey.new()
		event.physical_keycode = ACTION_KEYS[action]
		InputMap.action_add_event(action, event)
