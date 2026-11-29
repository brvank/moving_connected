extends Node

signal lives_changed(current_lives: int, max_lives: int)
signal timer_updated(seconds_remaining: int, formatted_time: String)
signal lives_restored_all()
signal life_restored_single()

const MAX_LIVES: int = 5
const RESTORE_TIME_SECONDS: int = 300  # 5 minutes = 300 seconds

var lives: int = MAX_LIVES
var last_life_restore_timestamp: int = 0
var time_to_next_restore: float = 0.0

var _last_emitted_second: int = -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_lives()
	lives_changed.emit(lives, MAX_LIVES)

func _process(_delta: float) -> void:
	if lives < MAX_LIVES:
		var now: int = int(Time.get_unix_time_from_system())
		if last_life_restore_timestamp <= 0:
			last_life_restore_timestamp = now

		var elapsed: int = now - last_life_restore_timestamp
		if elapsed >= RESTORE_TIME_SECONDS:
			var restore_count: int = int(elapsed / RESTORE_TIME_SECONDS)
			restore_count = mini(restore_count, MAX_LIVES - lives)
			lives += restore_count
			if lives >= MAX_LIVES:
				lives = MAX_LIVES
				last_life_restore_timestamp = 0
				time_to_next_restore = 0.0
			else:
				last_life_restore_timestamp += restore_count * RESTORE_TIME_SECONDS
				time_to_next_restore = float(RESTORE_TIME_SECONDS - (now - last_life_restore_timestamp))
			save_lives()
			lives_changed.emit(lives, MAX_LIVES)
			life_restored_single.emit()
			_last_emitted_second = -1
		else:
			time_to_next_restore = float(RESTORE_TIME_SECONDS - elapsed)
			var current_sec: int = int(time_to_next_restore)
			if current_sec != _last_emitted_second:
				_last_emitted_second = current_sec
				timer_updated.emit(current_sec, get_formatted_time())
	else:
		if last_life_restore_timestamp != 0:
			last_life_restore_timestamp = 0
			time_to_next_restore = 0.0
			save_lives()

func get_lives() -> int:
	return lives

func has_lives() -> bool:
	return lives > 0

func consume_life() -> bool:
	if lives <= 0:
		return false
	lives -= 1
	var now: int = int(Time.get_unix_time_from_system())
	if last_life_restore_timestamp <= 0:
		last_life_restore_timestamp = now
	time_to_next_restore = float(RESTORE_TIME_SECONDS)
	_last_emitted_second = -1
	save_lives()
	lives_changed.emit(lives, MAX_LIVES)
	return true

func refill_all_lives() -> void:
	lives = MAX_LIVES
	last_life_restore_timestamp = 0
	time_to_next_restore = 0.0
	_last_emitted_second = -1
	save_lives()
	lives_changed.emit(lives, MAX_LIVES)
	lives_restored_all.emit()

func restore_single_life() -> void:
	if lives < MAX_LIVES:
		lives += 1
		if lives >= MAX_LIVES:
			lives = MAX_LIVES
			last_life_restore_timestamp = 0
			time_to_next_restore = 0.0
		else:
			last_life_restore_timestamp += RESTORE_TIME_SECONDS
		_last_emitted_second = -1
		save_lives()
		lives_changed.emit(lives, MAX_LIVES)
		life_restored_single.emit()

func get_formatted_time() -> String:
	if lives >= MAX_LIVES:
		return "FULL"
	var total_seconds: int = int(maxf(0.0, time_to_next_restore))
	var mins: int = total_seconds / 60
	var secs: int = total_seconds % 60
	return "%02d:%02d" % [mins, secs]

func load_lives() -> void:
	lives = MAX_LIVES
	last_life_restore_timestamp = 0
	time_to_next_restore = 0.0

	if not FileAccess.file_exists(FileNames.SaveData):
		return

	var content: String = FileIO.readFile(FileNames.SaveData)
	if content.is_empty():
		return

	var json := JSON.new()
	var err := json.parse(content)
	if err != OK or not (json.data is Dictionary):
		return

	var data: Dictionary = json.data
	if data.has("lives"):
		lives = clampi(int(data["lives"]), 0, MAX_LIVES)
	if data.has("last_life_restore_timestamp"):
		last_life_restore_timestamp = int(data["last_life_restore_timestamp"])

	# Catch up on any time passed while the game was closed
	if lives < MAX_LIVES and last_life_restore_timestamp > 0:
		var now: int = int(Time.get_unix_time_from_system())
		if now >= last_life_restore_timestamp:
			var elapsed: int = now - last_life_restore_timestamp
			var restore_count: int = int(elapsed / RESTORE_TIME_SECONDS)
			if restore_count > 0:
				restore_count = mini(restore_count, MAX_LIVES - lives)
				lives += restore_count
				if lives >= MAX_LIVES:
					lives = MAX_LIVES
					last_life_restore_timestamp = 0
					time_to_next_restore = 0.0
				else:
					last_life_restore_timestamp += restore_count * RESTORE_TIME_SECONDS
					time_to_next_restore = float(RESTORE_TIME_SECONDS - (now - last_life_restore_timestamp))
				save_lives()
			else:
				time_to_next_restore = float(RESTORE_TIME_SECONDS - elapsed)
		else:
			# System clock discrepancy
			last_life_restore_timestamp = now
			time_to_next_restore = float(RESTORE_TIME_SECONDS)
			save_lives()

func save_lives() -> void:
	var data: Dictionary = {}
	if FileAccess.file_exists(FileNames.SaveData):
		var content: String = FileIO.readFile(FileNames.SaveData)
		if not content.is_empty():
			var json := JSON.new()
			if json.parse(content) == OK and json.data is Dictionary:
				data = json.data

	data["lives"] = lives
	data["last_life_restore_timestamp"] = last_life_restore_timestamp
	if not data.has("version"):
		data["version"] = 1
	if not data.has("completed_levels"):
		data["completed_levels"] = []
	if not data.has("unlocked_levels"):
		data["unlocked_levels"] = ["1_1"]

	FileIO.writeFile(FileNames.SaveData, JSON.stringify(data, "\t"))
