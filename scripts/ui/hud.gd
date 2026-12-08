extends CanvasLayer
## Arayüz tamamen kodla kurulur: görev kartı, sayaç, kontroller, etkileşim
## istemi, bildirimler, başlangıç ekranı ve ESC mola ekranı.

const GOLD := Color(0.97, 0.81, 0.44)
const MINT := Color(0.55, 0.92, 0.83)
const CREAM := Color(0.94, 0.94, 0.87)
const MUTED := Color(0.66, 0.76, 0.74)
const DIM := Color(0.46, 0.56, 0.56)
const PANEL_BG := Color(0.035, 0.085, 0.105, 0.88)
const PANEL_BORDER := Color(0.32, 0.62, 0.58, 0.55)

var _quest_panel: PanelContainer
var _quest_status: Label
var _quest_title: Label
var _quest_desc: Label
var _quest_bar: ProgressBar
var _quest_progress: Label
var _counter_value: Label
var _counter_panel: PanelContainer
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _start_overlay: Control
var _pause_overlay: Control
var _start_button: Button
var _resume_button: Button
var _started := false
var _bar_fill: StyleBoxFlat


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()

	GameState.quest_changed.connect(_on_quest_changed)
	GameState.shard_total_changed.connect(_on_shards_changed)
	GameState.notification.connect(_on_notification)
	GameState.prompt_changed.connect(_on_prompt_changed)

	_initial_values()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_start_overlay.visible = true
	_pause_overlay.visible = false
	_start_button.call_deferred("grab_focus")


func begin_game() -> void:
	_started = true
	_start_overlay.visible = false
	_pause_overlay.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.game_is_running = true
	GameState.game_started.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _started:
		return
	if event.is_action_pressed("ui_cancel"):
		if get_tree().paused:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()


func _pause() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.game_is_running = false
	_pause_overlay.visible = true
	_resume_button.call_deferred("grab_focus")


func _resume() -> void:
	_pause_overlay.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.game_is_running = true


func _initial_values() -> void:
	_on_quest_changed(
		"KAYIP PARÇALAR",
		"Antik sunağın dağılan 6 Ay Taşı'nı bul ve topla.",
		GameState.collected_shards,
		GameState.QUEST_GOAL,
		GameState.quest_completed
	)
	var total := GameState.total_shards
	if total <= 0:
		total = GameState.QUEST_GOAL
	_on_shards_changed(GameState.collected_shards, total)
	_on_prompt_changed("")


func _on_quest_changed(
	title: String, description: String, progress: int, goal: int, completed: bool
) -> void:
	_quest_title.text = title
	_quest_desc.text = description
	_quest_bar.max_value = maxi(goal, 1)
	_quest_bar.value = progress
	_quest_progress.text = "%d / %d" % [progress, goal]
	if completed:
		_quest_status.text = "TAMAMLANDI"
		_quest_status.add_theme_color_override("font_color", GOLD)
		_quest_title.add_theme_color_override("font_color", GOLD)
		_quest_panel.add_theme_stylebox_override("panel", _panel_style(PANEL_BG, GOLD, 12, 2))
		_quest_desc.add_theme_color_override("font_color", Color(0.82, 0.83, 0.74))
		if _bar_fill != null:
			_bar_fill.bg_color = GOLD
	else:
		_quest_status.text = "AKTİF"
		_quest_status.add_theme_color_override("font_color", MINT)
		_quest_title.add_theme_color_override("font_color", CREAM)
		_quest_desc.add_theme_color_override("font_color", MUTED)
		_quest_panel.add_theme_stylebox_override("panel", _panel_style(PANEL_BG, PANEL_BORDER, 12, 1))
		if _bar_fill != null:
			_bar_fill.bg_color = MINT


func _on_shards_changed(collected: int, total: int) -> void:
	_counter_value.text = "%d / %d" % [collected, total]
	var pulse := create_tween()
	_counter_panel.pivot_offset = _counter_panel.size * 0.5
	pulse.tween_property(_counter_panel, "scale", Vector2(1.06, 1.06), 0.08)
	pulse.tween_property(_counter_panel, "scale", Vector2.ONE, 0.16)


func _on_notification(text: String) -> void:
	_toast_label.text = text
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.18)
	_toast_tween.tween_interval(3.6)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.4)
	_toast_tween.tween_callback(func() -> void: _toast_panel.visible = false)


func _on_prompt_changed(text: String) -> void:
	_prompt_label.text = text
	_prompt_panel.visible = not text.is_empty()


# ------------------------------------------------------------------ build

func _build_ui() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_quest_panel(root)
	_build_counter(root)
	_build_controls(root)
	_build_prompt(root)
	_build_toast(root)
	_build_crosshair(root)
	_build_start_overlay(root)
	_build_pause_overlay(root)


func _build_quest_panel(root: Control) -> void:
	_quest_panel = PanelContainer.new()
	_quest_panel.name = "QuestPanel"
	_quest_panel.anchor_left = 0.0
	_quest_panel.anchor_top = 0.0
	_quest_panel.anchor_right = 0.0
	_quest_panel.anchor_bottom = 0.0
	_quest_panel.offset_left = 24.0
	_quest_panel.offset_top = 24.0
	_quest_panel.offset_right = 396.0
	_quest_panel.offset_bottom = 24.0
	_quest_panel.grow_horizontal = Control.GROW_DIRECTION_END
	_quest_panel.grow_vertical = Control.GROW_DIRECTION_END
	_quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_panel.add_theme_stylebox_override("panel", _panel_style(PANEL_BG, PANEL_BORDER, 12, 1))
	root.add_child(_quest_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_quest_panel.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)

	var tag := _make_label("GÖREV", 11, GOLD)
	tag.add_theme_constant_override("outline_size", 3)
	header.add_child(tag)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	_quest_status = _make_label("AKTİF", 10, MINT)
	header.add_child(_quest_status)

	_quest_title = _make_label("KAYIP PARÇALAR", 21, CREAM)
	_quest_title.add_theme_constant_override("outline_size", 4)
	box.add_child(_quest_title)

	_quest_desc = _make_label("Antik sunağın dağılan 6 Ay Taşı'nı bul ve topla.", 13, MUTED)
	_quest_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_desc.custom_minimum_size = Vector2(344.0, 0.0)
	box.add_child(_quest_desc)

	var progress_row := HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", 10)
	box.add_child(progress_row)

	_quest_bar = ProgressBar.new()
	_quest_bar.show_percentage = false
	_quest_bar.custom_minimum_size = Vector2(0.0, 8.0)
	_quest_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quest_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_quest_bar.max_value = GameState.QUEST_GOAL
	_quest_bar.value = 0
	_quest_bar.add_theme_stylebox_override("background", _bar_style(Color(0.02, 0.05, 0.06, 0.9), Color(0.2, 0.33, 0.33, 0.9)))
	_bar_fill = _bar_style(MINT, Color(0.3, 0.7, 0.62, 0.8))
	_bar_fill.corner_radius_top_left = 4
	_bar_fill.corner_radius_top_right = 4
	_bar_fill.corner_radius_bottom_left = 4
	_bar_fill.corner_radius_bottom_right = 4
	_quest_bar.add_theme_stylebox_override("fill", _bar_fill)
	progress_row.add_child(_quest_bar)

	_quest_progress = _make_label("0 / 6", 12, CREAM)
	_quest_progress.custom_minimum_size = Vector2(44.0, 0.0)
	_quest_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	progress_row.add_child(_quest_progress)


func _build_counter(root: Control) -> void:
	_counter_panel = PanelContainer.new()
	_counter_panel.name = "ShardCounter"
	_counter_panel.anchor_left = 1.0
	_counter_panel.anchor_top = 0.0
	_counter_panel.anchor_right = 1.0
	_counter_panel.anchor_bottom = 0.0
	_counter_panel.offset_left = -242.0
	_counter_panel.offset_top = 24.0
	_counter_panel.offset_right = -24.0
	_counter_panel.offset_bottom = 24.0
	_counter_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_counter_panel.grow_vertical = Control.GROW_DIRECTION_END
	_counter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_counter_panel.add_theme_stylebox_override("panel", _panel_style(PANEL_BG, PANEL_BORDER, 12, 1))
	root.add_child(_counter_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_counter_panel.add_child(row)

	var gem := _make_label("◆", 30, MINT)
	gem.add_theme_constant_override("outline_size", 6)
	gem.add_theme_color_override("font_outline_color", Color(0.02, 0.1, 0.11, 0.8))
	gem.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(gem)

	var text_box := VBoxContainer.new()
	text_box.add_theme_constant_override("separation", -2)
	row.add_child(text_box)

	_counter_value = _make_label("0 / 6", 22, CREAM)
	_counter_value.add_theme_constant_override("outline_size", 4)
	text_box.add_child(_counter_value)

	var caption := _make_label("AY TAŞI", 10, MUTED)
	text_box.add_child(caption)


func _build_controls(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.name = "Controls"
	panel.anchor_left = 0.0
	panel.anchor_top = 1.0
	panel.anchor_right = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 24.0
	panel.offset_top = -116.0
	panel.offset_right = 462.0
	panel.offset_bottom = -24.0
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.075, 0.09, 0.76), Color(0.25, 0.45, 0.44, 0.4), 10, 1))
	root.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)

	var title := _make_label("KONTROLLER", 10, GOLD)
	box.add_child(title)

	var text := _make_label(
		"WASD  Hareket     Shift  Koş     Space  Zıpla\n"
		+ "E  Etkileşim     Fare  Kamera     ESC  Fareyi Bırak",
		12, Color(0.78, 0.85, 0.83)
	)
	box.add_child(text)


func _build_prompt(root: Control) -> void:
	_prompt_panel = PanelContainer.new()
	_prompt_panel.name = "InteractPrompt"
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_top = 1.0
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.anchor_bottom = 1.0
	_prompt_panel.offset_left = -260.0
	_prompt_panel.offset_top = -182.0
	_prompt_panel.offset_right = 260.0
	_prompt_panel.offset_bottom = -122.0
	_prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.09, 0.1, 0.92), GOLD, 10, 1))
	_prompt_panel.visible = false
	root.add_child(_prompt_panel)

	_prompt_label = _make_label("E   Etkileşim", 15, CREAM)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt_label)


func _build_toast(root: Control) -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "Toast"
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_top = 0.0
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_bottom = 0.0
	_toast_panel.offset_left = -220.0
	_toast_panel.offset_top = 26.0
	_toast_panel.offset_right = 220.0
	_toast_panel.offset_bottom = 26.0
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_panel.grow_vertical = Control.GROW_DIRECTION_END
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.1, 0.11, 0.94), GOLD, 10, 1))
	_toast_panel.visible = false
	root.add_child(_toast_panel)

	_toast_label = _make_label("", 13, CREAM)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.custom_minimum_size = Vector2(404.0, 0.0)
	_toast_panel.add_child(_toast_label)


func _build_crosshair(root: Control) -> void:
	var dot := ColorRect.new()
	dot.name = "Crosshair"
	dot.color = Color(1.0, 0.98, 0.9, 0.75)
	dot.anchor_left = 0.5
	dot.anchor_top = 0.5
	dot.anchor_right = 0.5
	dot.anchor_bottom = 0.5
	dot.offset_left = -2.0
	dot.offset_top = -2.0
	dot.offset_right = 2.0
	dot.offset_bottom = 2.0
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dot)


func _build_start_overlay(root: Control) -> void:
	_start_overlay = Control.new()
	_start_overlay.name = "StartOverlay"
	_start_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_start_overlay)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.055, 0.07, 0.82)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_start_overlay.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_start_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(660.0, 0.0)
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.085, 0.1, 0.95), PANEL_BORDER, 16, 1))
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)

	var kicker := _make_label("B İ R   M A C E R A   P R O T O T İ P İ", 10, MINT)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(kicker)

	var title := _make_label("GİZEMLİ ADA", 58, CREAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_outline_color", Color(0.0, 0.03, 0.04, 0.8))
	box.add_child(title)

	var subtitle := _make_label("Kayıp Parçalar", 21, GOLD)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 8.0)
	box.add_child(spacer)

	var story := _make_label(
		"Rüzgârın dört bir yana savurduğu Ay Taşları'nı bul.\n"
		+ "Antik sunağı yeniden uyandır ve adanın sırrını keşfet.",
		15, MUTED
	)
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(story)

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0.0, 8.0)
	box.add_child(spacer2)

	_start_button = _make_button("Keşfe Başla", true)
	_start_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_start_button.pressed.connect(begin_game)
	box.add_child(_start_button)

	var spacer3 := Control.new()
	spacer3.custom_minimum_size = Vector2(0.0, 6.0)
	box.add_child(spacer3)

	var controls := _make_label(
		"WASD  Hareket     Shift  Koş     Space  Zıpla     E  Etkileşim\n"
		+ "Fare  Kamera     ESC  Fareyi bırak",
		12, DIM
	)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(controls)

	var footer := _make_label("Godot 4.7.2  •  GL Compatibility  •  Oynanabilir prototip", 10, Color(0.36, 0.46, 0.46))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(footer)


func _build_pause_overlay(root: Control) -> void:
	_pause_overlay = Control.new()
	_pause_overlay.name = "PauseOverlay"
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_pause_overlay)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.05, 0.06, 0.68)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(500.0, 0.0)
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.085, 0.1, 0.96), GOLD, 16, 1))
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := _make_label("ARA VERİLDİ", 38, CREAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 6)
	box.add_child(title)

	var desc := _make_label("Fare serbest bırakıldı.\nDevam etmek için aşağıdaki düğmeye bas veya ESC'ye bas.", 13, MUTED)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(desc)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 4.0)
	box.add_child(spacer)

	_resume_button = _make_button("Devam Et", true)
	_resume_button.pressed.connect(_resume)
	box.add_child(_resume_button)

	var quit_button := _make_button("Oyundan Çık", false)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	box.add_child(quit_button)


# ------------------------------------------------------------------ helpers

func _make_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.02, 0.03, 0.55))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_button(text: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300.0, 52.0)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", CREAM if primary else MUTED)
	button.add_theme_color_override("font_hover_color", Color.WHITE if primary else CREAM)
	button.add_theme_color_override("font_pressed_color", CREAM)

	var base_color := Color(0.11, 0.36, 0.37, 0.95) if primary else Color(0.07, 0.16, 0.17, 0.9)
	var border_color := GOLD if primary else Color(0.3, 0.45, 0.44, 0.7)
	var hover := Color(0.15, 0.47, 0.46, 0.98) if primary else Color(0.1, 0.22, 0.23, 0.95)
	button.add_theme_stylebox_override("normal", _button_style(base_color, border_color))
	button.add_theme_stylebox_override("hover", _button_style(hover, border_color))
	button.add_theme_stylebox_override("pressed", _button_style(base_color.darkened(0.15), border_color))
	button.add_theme_stylebox_override("focus", _button_style(Color(0, 0, 0, 0), border_color))
	button.add_theme_stylebox_override("disabled", _button_style(base_color.darkened(0.3), DIM))
	return button


func _panel_style(bg: Color, border: Color, radius: int, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0.0, 4.0)
	return style


func _bar_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	return style


func _button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style
