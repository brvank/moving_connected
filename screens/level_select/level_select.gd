extends Control

@onready var back_button: Button = $VBoxContainer/TopBar/BackButton
@onready var content_vbox: VBoxContainer = $VBoxContainer/ScrollContainer/ContentVBox
@onready var lives_label: Label = $VBoxContainer/TopBar/LivesHUD/LivesIconLabel
@onready var timer_label: Label = $VBoxContainer/TopBar/LivesHUD/TimerLabel
@onready var refill_button: Button = $VBoxContainer/TopBar/LivesHUD/RefillButton

const NUM_WORLDS: int = 4
const LEVELS_PER_WORLD: int = 12

const WORLD_INFO := [
	{"title": "SECTOR 1 // KINETIC BARRIERS", "color": Color(0.0, 0.85, 1.0, 1), "desc": "Fixed & shifting kinetic bulkheads"},
	{"title": "SECTOR 2 // RADIATION FIELDS", "color": Color(1.0, 0.6, 0.2, 1), "desc": "Static & mobile plasma hazards"},
	{"title": "SECTOR 3 // PULSING FLUX", "color": Color(1.0, 0.35, 0.55, 1), "desc": "Timed cyclic radiation zones"},
	{"title": "SECTOR 4 // QUANTUM PHASE GATES", "color": Color(0.75, 0.45, 1.0, 1), "desc": "Antimatter gates & matrix terminals"},
]

var _level_buttons: Dictionary = {}  # "w_l" -> Button
var _world_headers: Dictionary = {}  # world -> Label

func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	if refill_button:
		refill_button.pressed.connect(_on_refill_pressed)

	var lives_mgr = get_node_or_null("/root/LivesManager")
	if lives_mgr:
		lives_mgr.lives_changed.connect(_on_lives_changed)
		lives_mgr.timer_updated.connect(_on_timer_updated)

	_build_ui()
	_update_ui()
	_update_lives_hud()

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

func _build_ui() -> void:
	for world in range(1, NUM_WORLDS + 1):
		var info = WORLD_INFO[world - 1]

		var section = VBoxContainer.new()
		section.add_theme_constant_override("separation", 12)
		content_vbox.add_child(section)

		var header = Label.new()
		header.add_theme_color_override("font_color", info.color)
		header.add_theme_font_size_override("font_size", 22)
		header.text = info.title
		section.add_child(header)
		_world_headers[world] = header

		var grid = GridContainer.new()
		grid.columns = 6
		grid.add_theme_constant_override("h_separation", 20)
		grid.add_theme_constant_override("v_separation", 20)
		section.add_child(grid)

		for level in range(1, LEVELS_PER_WORLD + 1):
			var btn = Button.new()
			btn.custom_minimum_size = Vector2(140, 100)
			btn.add_theme_font_size_override("font_size", 18)
			btn.add_theme_stylebox_override("normal", _style_card())
			btn.add_theme_stylebox_override("hover", _style_card_hover())
			btn.add_theme_stylebox_override("pressed", _style_card_hover())
			btn.add_theme_stylebox_override("disabled", _style_card_disabled())
			btn.add_theme_color_override("font_disabled_color", Color(0.5, 0.53, 0.62, 0.7))
			grid.add_child(btn)
			btn.pressed.connect(_on_level_selected.bind(world, level))
			_level_buttons["%d_%d" % [world, level]] = btn

func _style_card() -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.07, 0.14, 0.9)
	s.set_corner_radius_all(6)
	s.set_border_width_all(2)
	s.border_color = Color(0.0, 0.75, 1.0, 0.5)
	return s

func _style_card_hover() -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.0, 0.35, 0.6, 0.85)
	s.set_corner_radius_all(6)
	s.set_border_width_all(2)
	s.border_color = Color(0.3, 1.0, 1.0, 1.0)
	return s

func _style_card_disabled() -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.025, 0.04, 0.08, 0.6)
	s.set_corner_radius_all(6)
	s.set_border_width_all(1)
	s.border_color = Color(0.12, 0.2, 0.3, 0.35)
	return s

func _update_ui() -> void:
	var gm = get_node_or_null("/root/GameManager")

	for world in range(1, NUM_WORLDS + 1):
		var header: Label = _world_headers.get(world)
		if header:
			var info = WORLD_INFO[world - 1]
			var is_unlocked: bool = (gm == null or gm.is_world_unlocked(world))
			if is_unlocked:
				header.text = info.title
				header.modulate = Color.WHITE
			else:
				header.text = info.title + "  [STASIS 🔒]"
				header.modulate = Color(0.55, 0.6, 0.7, 0.7)

		for level in range(1, LEVELS_PER_WORLD + 1):
			var btn: Button = _level_buttons.get("%d_%d" % [world, level])
			if btn == null:
				continue
			var lvl_unlocked: bool = (gm == null or gm.is_level_unlocked(world, level))
			var is_completed: bool = (gm != null and gm.is_level_completed(world, level))
			var title = "Chamber %d-%d" % [world, level]

			btn.disabled = not lvl_unlocked
			if not lvl_unlocked:
				btn.text = "%s\n[LOCKED]" % title
				btn.modulate = Color(0.6, 0.65, 0.75, 0.65)
			elif is_completed:
				btn.text = "%s\n[SYNCED ✓]" % title
				btn.modulate = Color(0.3, 1.0, 0.7, 1.0)
			else:
				btn.text = "%s\n[READY]" % title
				btn.modulate = Color(0.8, 0.95, 1.0, 1.0)

func _on_level_selected(world: int, level: int) -> void:
	var gm = get_node_or_null("/root/GameManager")
	if gm != null and not gm.is_level_unlocked(world, level):
		print("LevelSelect: Level %d-%d is locked" % [world, level])
		return

	var lives_mgr = get_node_or_null("/root/LivesManager")
	if lives_mgr != null and not lives_mgr.has_lives():
		print("LevelSelect: 0 lives remaining. Showing consent refill popup.")
		LivesRefillDialog.open(self, func() -> void:
			_update_lives_hud()
			if gm != null:
				gm.load_level(world, level)
		)
		return

	print("Level selected: World %d, Level %d" % [world, level])
	if gm != null:
		gm.load_level(world, level)

func _on_back_pressed() -> void:
	var gm = get_node_or_null("/root/GameManager")
	if gm != null:
		gm.go_to_main_menu()
