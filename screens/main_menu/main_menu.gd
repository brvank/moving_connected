extends Control

const ICON_MUSIC_ON = preload("res://assets/icons/music_on.svg")
const ICON_MUSIC_OFF = preload("res://assets/icons/music_off.svg")
const ICON_SFX_ON = preload("res://assets/icons/sfx_on.svg")
const ICON_SFX_OFF = preload("res://assets/icons/sfx_off.svg")

@onready var play_button: Button = $CenterContainer/VBoxContainer/ButtonsVBox/PlayButton
@onready var editor_button: Button = $CenterContainer/VBoxContainer/ButtonsVBox/EditorButton
@onready var exit_button: Button = $CenterContainer/VBoxContainer/ButtonsVBox/ExitButton
@onready var bgm_toggle_button: Button = $AudioControls/BgmToggleButton
@onready var sfx_toggle_button: Button = $AudioControls/SfxToggleButton
@onready var lives_label: Label = $LivesHUD/LivesIconLabel
@onready var timer_label: Label = $LivesHUD/TimerLabel
@onready var refill_button: Button = $LivesHUD/RefillButton

func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	if editor_button:
		var show_editor: bool = GameManager.is_debug() if GameManager != null else OS.is_debug_build()
		editor_button.visible = show_editor
		if show_editor:
			editor_button.pressed.connect(_on_editor_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	play_button.grab_focus()

	# Lives HUD setup
	if refill_button:
		refill_button.pressed.connect(_on_refill_pressed)

	var lives_mgr = get_node_or_null("/root/LivesManager")
	if lives_mgr:
		lives_mgr.lives_changed.connect(_on_lives_changed)
		lives_mgr.timer_updated.connect(_on_timer_updated)
	_update_lives_hud()

	# Audio Toggle Buttons
	if bgm_toggle_button:
		bgm_toggle_button.pressed.connect(_on_bgm_toggle_pressed)
		_update_bgm_button(SoundManager.is_bgm_muted)
		SoundManager.bgm_toggled.connect(_update_bgm_button)

	if sfx_toggle_button:
		sfx_toggle_button.pressed.connect(_on_sfx_toggle_pressed)
		_update_sfx_button(SoundManager.is_sfx_muted)
		SoundManager.sfx_toggled.connect(_update_sfx_button)

func _on_play_pressed() -> void:
	GameManager.go_to_level_select()

func _on_editor_pressed() -> void:
	GameManager.go_to_level_editor()

func _on_exit_pressed() -> void:
	get_tree().quit()

func _on_bgm_toggle_pressed() -> void:
	SoundManager.toggle_bgm()

func _on_sfx_toggle_pressed() -> void:
	SoundManager.toggle_sfx()

func _update_bgm_button(is_muted: bool) -> void:
	if not bgm_toggle_button:
		return
	bgm_toggle_button.icon = ICON_MUSIC_OFF if is_muted else ICON_MUSIC_ON
	bgm_toggle_button.tooltip_text = "Music: MUTED (Click to Unmute)" if is_muted else "Music: ACTIVE (Click to Mute)"
	bgm_toggle_button.modulate = Color(0.65, 0.7, 0.8, 0.75) if is_muted else Color(1.0, 1.0, 1.0, 1.0)

func _update_sfx_button(is_muted: bool) -> void:
	if not sfx_toggle_button:
		return
	sfx_toggle_button.icon = ICON_SFX_OFF if is_muted else ICON_SFX_ON
	sfx_toggle_button.tooltip_text = "SFX: MUTED (Click to Unmute)" if is_muted else "SFX: ACTIVE (Click to Mute)"
	sfx_toggle_button.modulate = Color(0.65, 0.7, 0.8, 0.75) if is_muted else Color(1.0, 1.0, 1.0, 1.0)

func _update_lives_hud() -> void:
	var lives_mgr = get_node_or_null("/root/LivesManager")
	if not lives_mgr or not is_instance_valid(lives_label):
		return

	var cur: int = lives_mgr.get_lives()
	var max_lives: int = lives_mgr.MAX_LIVES
	lives_label.text = "💙 %d/%d" % [cur, max_lives]

	if cur <= 0:
		lives_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
		if timer_label:
			timer_label.text = lives_mgr.get_formatted_time()
			timer_label.visible = true
	elif cur < max_lives:
		lives_label.add_theme_color_override("font_color", Color(0, 0.9, 1))
		if timer_label:
			timer_label.text = lives_mgr.get_formatted_time()
			timer_label.visible = true
	else:
		lives_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.6))
		if timer_label:
			timer_label.text = ""
			timer_label.visible = false

func _on_lives_changed(_cur: int, _max_val: int) -> void:
	_update_lives_hud()

func _on_timer_updated(_sec_left: int, formatted_time: String) -> void:
	var lives_mgr = get_node_or_null("/root/LivesManager")
	if lives_mgr and lives_mgr.get_lives() < lives_mgr.MAX_LIVES and timer_label:
		timer_label.text = formatted_time

func _on_refill_pressed() -> void:
	LivesRefillDialog.open(self, func() -> void:
		_update_lives_hud()
	)
