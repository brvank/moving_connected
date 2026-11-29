extends CanvasLayer

signal retry_pressed
signal home_pressed
signal next_level_pressed
signal level_select_pressed
signal pause_pressed
signal cancel_pressed

@onready var game_over_panel: PanelContainer = $Overlay/CenterContainer/GameOverPanel
@onready var level_complete_panel: PanelContainer = $Overlay/CenterContainer/LevelCompletePanel
@onready var pause_panel: PanelContainer = $Overlay/CenterContainer/PausePanel
@onready var pause_button: Button = $PauseButton
@onready var next_level_button: Button = $Overlay/CenterContainer/LevelCompletePanel/VBoxContainer/ButtonsHBox/NextLevelButton
@onready var overlay: ColorRect = $Overlay

@onready var game_over_lives_label: Label = $Overlay/CenterContainer/GameOverPanel/VBoxContainer/LivesInfoVBox/GameOverLivesLabel
@onready var game_over_timer_label: Label = $Overlay/CenterContainer/GameOverPanel/VBoxContainer/LivesInfoVBox/GameOverTimerLabel
@onready var refill_lives_button: Button = $Overlay/CenterContainer/GameOverPanel/VBoxContainer/LivesInfoVBox/RefillLivesButton
@onready var retry_button: Button = $Overlay/CenterContainer/GameOverPanel/VBoxContainer/ButtonsHBox/RetryButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide_dialogs()
	
	# Connect Pause button
	if pause_button:
		pause_button.pressed.connect(_on_pause_button_pressed)
	
	# Connect Pause Panel buttons
	$Overlay/CenterContainer/PausePanel/VBoxContainer/ButtonsHBox/RestartButton.pressed.connect(_on_retry_pressed)
	$Overlay/CenterContainer/PausePanel/VBoxContainer/ButtonsHBox/HomeButton.pressed.connect(_on_home_pressed)
	$Overlay/CenterContainer/PausePanel/VBoxContainer/ButtonsHBox/CancelButton.pressed.connect(_on_cancel_pressed)
	$Overlay/CenterContainer/PausePanel/VBoxContainer/ButtonsHBox/LevelsButton.pressed.connect(_on_level_select_pressed)
	
	# Connect Game Over buttons
	retry_button.pressed.connect(_on_retry_pressed)
	$Overlay/CenterContainer/GameOverPanel/VBoxContainer/ButtonsHBox/HomeButton.pressed.connect(_on_home_pressed)
	$Overlay/CenterContainer/GameOverPanel/VBoxContainer/ButtonsHBox/LevelsButton.pressed.connect(_on_level_select_pressed)
	if refill_lives_button:
		refill_lives_button.pressed.connect(_on_refill_lives_button_pressed)

	var lives_mgr = get_node_or_null("/root/LivesManager")
	if lives_mgr:
		lives_mgr.lives_changed.connect(_on_lives_changed)
		lives_mgr.timer_updated.connect(_on_timer_updated)
	
	# Connect Level Complete buttons
	next_level_button.pressed.connect(_on_next_level_pressed)
	$Overlay/CenterContainer/LevelCompletePanel/VBoxContainer/ButtonsHBox/RetryButton.pressed.connect(_on_retry_pressed)
	$Overlay/CenterContainer/LevelCompletePanel/VBoxContainer/ButtonsHBox/HomeButton.pressed.connect(_on_home_pressed)
	$Overlay/CenterContainer/LevelCompletePanel/VBoxContainer/ButtonsHBox/LevelsButton.pressed.connect(_on_level_select_pressed)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if is_paused():
			_on_cancel_pressed()
			get_viewport().set_input_as_handled()
		elif not game_over_panel.visible and not level_complete_panel.visible:
			show_pause()
			get_viewport().set_input_as_handled()

func hide_dialogs() -> void:
	overlay.visible = false
	game_over_panel.visible = false
	level_complete_panel.visible = false
	if pause_panel:
		pause_panel.visible = false
	if pause_button:
		pause_button.visible = true

func is_paused() -> bool:
	return pause_panel != null and pause_panel.visible

func show_pause() -> void:
	if game_over_panel.visible or level_complete_panel.visible:
		return
	get_tree().paused = true
	overlay.visible = true
	pause_panel.visible = true
	game_over_panel.visible = false
	level_complete_panel.visible = false
	if pause_button:
		pause_button.visible = false
	pause_pressed.emit()

func resume_game() -> void:
	get_tree().paused = false
	hide_dialogs()
	cancel_pressed.emit()

func show_game_over() -> void:
	get_tree().paused = false
	overlay.visible = true
	game_over_panel.visible = true
	level_complete_panel.visible = false
	if pause_panel:
		pause_panel.visible = false
	if pause_button:
		pause_button.visible = false
	_update_game_over_lives_ui()

func _update_game_over_lives_ui() -> void:
	var lives_mgr = get_node_or_null("/root/LivesManager")
	if not lives_mgr or not is_instance_valid(game_over_lives_label):
		return

	var cur_lives: int = lives_mgr.get_lives()
	var max_lives: int = lives_mgr.MAX_LIVES
	var formatted_time: String = lives_mgr.get_formatted_time()

	var hearts_str: String = ""
	for i in range(max_lives):
		if i < cur_lives:
			hearts_str += "💙 "
		else:
			hearts_str += "🖤 "

	game_over_lives_label.text = "ENERGY CELLS: %s (%d/%d)" % [hearts_str.strip_edges(), cur_lives, max_lives]

	if cur_lives <= 0:
		game_over_timer_label.text = "NEXT CELL RECHARGE: %s" % formatted_time
		game_over_timer_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
		if refill_lives_button:
			refill_lives_button.visible = true
		if retry_button:
			retry_button.text = "Recharge Energy"
	elif cur_lives < max_lives:
		game_over_timer_label.text = "NEXT CELL RECHARGE: %s" % formatted_time
		game_over_timer_label.add_theme_color_override("font_color", Color(0.6, 0.8, 1, 0.9))
		if refill_lives_button:
			refill_lives_button.visible = true
		if retry_button:
			retry_button.text = "Reboot Chamber"
	else:
		game_over_timer_label.text = "POWER STATUS: MAXIMUM CAPACITY"
		game_over_timer_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.6))
		if refill_lives_button:
			refill_lives_button.visible = false
		if retry_button:
			retry_button.text = "Reboot Chamber"

func _on_lives_changed(_cur: int, _max_val: int) -> void:
	if game_over_panel and game_over_panel.visible:
		_update_game_over_lives_ui()

func _on_timer_updated(_sec_left: int, formatted_time: String) -> void:
	if game_over_panel and game_over_panel.visible and is_instance_valid(game_over_timer_label):
		var lives_mgr = get_node_or_null("/root/LivesManager")
		if lives_mgr and lives_mgr.get_lives() < lives_mgr.MAX_LIVES:
			game_over_timer_label.text = "NEXT CELL RECHARGE: %s" % formatted_time

func _on_refill_lives_button_pressed() -> void:
	LivesRefillDialog.open(self, func() -> void:
		_update_game_over_lives_ui()
	)

func show_level_complete(has_next_level: bool = true) -> void:
	get_tree().paused = false
	overlay.visible = true
	level_complete_panel.visible = true
	game_over_panel.visible = false
	if pause_panel:
		pause_panel.visible = false
	if pause_button:
		pause_button.visible = false
	next_level_button.visible = has_next_level

func _on_pause_button_pressed() -> void:
	show_pause()

func _on_cancel_pressed() -> void:
	resume_game()

func _get_game_manager() -> Node:
	return get_node_or_null("/root/GameManager")

func _on_retry_pressed() -> void:
	var gm = _get_game_manager()
	var is_custom: bool = gm != null and gm.is_testing_custom_level
	var lives_mgr = get_node_or_null("/root/LivesManager")
	if not is_custom and lives_mgr != null and not lives_mgr.has_lives():
		LivesRefillDialog.open(self, func() -> void:
			_update_game_over_lives_ui()
			if gm:
				gm.restart_current_level()
		)
		return

	get_tree().paused = false
	retry_pressed.emit()
	if gm:
		gm.restart_current_level()

func _on_home_pressed() -> void:
	get_tree().paused = false
	home_pressed.emit()
	var gm = _get_game_manager()
	if gm:
		if gm.is_testing_custom_level:
			gm.go_to_level_editor()
		else:
			gm.go_to_main_menu()

func _on_next_level_pressed() -> void:
	var gm = _get_game_manager()
	var is_custom: bool = gm != null and gm.is_testing_custom_level
	var lives_mgr = get_node_or_null("/root/LivesManager")
	if not is_custom and lives_mgr != null and not lives_mgr.has_lives():
		LivesRefillDialog.open(self, func() -> void:
			if gm:
				if gm.is_testing_custom_level:
					gm.go_to_level_editor()
				else:
					gm.load_next_level()
		)
		return

	get_tree().paused = false
	next_level_pressed.emit()
	if gm:
		if gm.is_testing_custom_level:
			gm.go_to_level_editor()
		else:
			gm.load_next_level()

func _on_level_select_pressed() -> void:
	get_tree().paused = false
	level_select_pressed.emit()
	var gm = _get_game_manager()
	if gm:
		if gm.is_testing_custom_level:
			gm.go_to_level_editor()
		else:
			gm.go_to_level_select()
