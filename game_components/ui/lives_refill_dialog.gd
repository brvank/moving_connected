class_name LivesRefillDialog
extends CanvasLayer

signal refill_accepted
signal refill_declined
signal refill_completed

@onready var overlay: ColorRect = $Overlay
@onready var panel: PanelContainer = $Overlay/CenterContainer/PanelContainer
@onready var current_lives_label: Label = $Overlay/CenterContainer/PanelContainer/VBox/StatusContainer/CurrentLivesLabel
@onready var timer_label: Label = $Overlay/CenterContainer/PanelContainer/VBox/StatusContainer/TimerLabel
@onready var prompt_label: Label = $Overlay/CenterContainer/PanelContainer/VBox/PromptLabel
@onready var status_feedback_label: Label = $Overlay/CenterContainer/PanelContainer/VBox/StatusFeedbackLabel
@onready var watch_ad_button: Button = $Overlay/CenterContainer/PanelContainer/VBox/ButtonsHBox/WatchAdButton
@onready var cancel_button: Button = $Overlay/CenterContainer/PanelContainer/VBox/ButtonsHBox/CancelButton

var _is_processing_ad: bool = false

static func open(parent: Node, on_completed: Callable = Callable()) -> LivesRefillDialog:
	var dialog_scene = load("res://game_components/ui/lives_refill_dialog.tscn")
	var dialog: LivesRefillDialog = dialog_scene.instantiate()
	parent.add_child(dialog)
	if on_completed.is_valid():
		dialog.refill_completed.connect(on_completed)
	return dialog

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 25 # Ensure it sits above standard game dialogs (layer 10)

	watch_ad_button.pressed.connect(_on_watch_ad_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)

	if get_node_or_null("/root/LivesManager") != null:
		LivesManager.lives_changed.connect(_on_lives_changed)
		LivesManager.timer_updated.connect(_on_timer_updated)

	_update_ui()

func _update_ui() -> void:
	if not is_inside_tree():
		return

	var current_lives: int = 5
	var max_lives: int = 5
	var timer_text: String = "FULL"

	if get_node_or_null("/root/LivesManager") != null:
		current_lives = LivesManager.get_lives()
		max_lives = LivesManager.MAX_LIVES
		timer_text = LivesManager.get_formatted_time()

	# Display hearts visualization
	var hearts_str: String = ""
	for i in range(max_lives):
		if i < current_lives:
			hearts_str += "💙 "
		else:
			hearts_str += "🖤 "

	current_lives_label.text = "ENERGY CELLS: %s (%d/%d)" % [hearts_str.strip_edges(), current_lives, max_lives]

	if current_lives >= max_lives:
		timer_label.text = "POWER STATUS: MAXIMUM CAPACITY"
		timer_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.6))
		watch_ad_button.disabled = true
		status_feedback_label.text = "Energy cells are already fully charged."
	else:
		timer_label.text = "NEXT CELL RECHARGE: %s" % timer_text
		timer_label.add_theme_color_override("font_color", Color(0.4, 0.85, 1.0))
		watch_ad_button.disabled = _is_processing_ad
		if not _is_processing_ad:
			status_feedback_label.text = ""

func _on_lives_changed(_cur: int, _max_val: int) -> void:
	_update_ui()

func _on_timer_updated(_sec_left: int, formatted_time: String) -> void:
	if not is_inside_tree():
		return
	var lives_mgr = get_node_or_null("/root/LivesManager")
	if lives_mgr and lives_mgr.get_lives() < lives_mgr.MAX_LIVES:
		timer_label.text = "NEXT CELL RECHARGE: %s" % formatted_time

func _on_watch_ad_pressed() -> void:
	if _is_processing_ad:
		return

	var lives_mgr = get_node_or_null("/root/LivesManager")
	if lives_mgr and lives_mgr.get_lives() >= lives_mgr.MAX_LIVES:
		status_feedback_label.text = "Energy matrix already at 100%."
		return

	_is_processing_ad = true
	watch_ad_button.disabled = true
	cancel_button.disabled = true
	status_feedback_label.add_theme_color_override("font_color", Color(0.0, 0.9, 1.0))
	status_feedback_label.text = "Connecting to sponsored quantum link..."
	refill_accepted.emit()

	var admob = get_node_or_null("/root/AdMobManager")
	if admob == null:
		# Fallback if AdMobManager is absent
		_on_reward_granted()
		return

	admob.show_rewarded_ad(
		_on_reward_granted,
		_on_ad_dismissed,
		_on_ad_failed
	)

func _on_reward_granted() -> void:
	var lives_mgr = get_node_or_null("/root/LivesManager")
	if lives_mgr:
		lives_mgr.refill_all_lives()

	var sound_mgr = get_node_or_null("/root/SoundManager")
	if sound_mgr:
		sound_mgr.play_level_complete()

	status_feedback_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.5))
	status_feedback_label.text = "⚡ QUANTUM MATRIX RESTORED! ALL 5 LIVES GRANTED! ⚡"
	_update_ui()

	# Close modal after short visual reward confirmation
	var timer = get_tree().create_timer(1.2)
	timer.timeout.connect(func() -> void:
		refill_completed.emit()
		queue_free()
	)

func _on_ad_dismissed() -> void:
	_is_processing_ad = false
	watch_ad_button.disabled = false
	cancel_button.disabled = false
	_update_ui()

func _on_ad_failed(error_message: String) -> void:
	_is_processing_ad = false
	watch_ad_button.disabled = false
	cancel_button.disabled = false
	status_feedback_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	status_feedback_label.text = "Transmission unavailable (%s). Please retry." % error_message

func _on_cancel_pressed() -> void:
	refill_declined.emit()
	queue_free()
