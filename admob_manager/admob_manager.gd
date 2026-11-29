extends Node

signal rewarded_ad_loaded
signal rewarded_ad_failed_to_load(error_message: String)
signal rewarded_ad_opened
signal rewarded_ad_closed
signal user_earned_reward(amount: int, reward_type: String)

# Google AdMob Test Rewarded Ad Unit IDs (Safe for testing, never triggers invalid clicks)
const TEST_REWARDED_AD_UNIT_ID_ANDROID: String = "ca-app-pub-3940256099942544/5224354917"

# Set to false when deploying to Google Play Store with real production ads.
# If true (or in debug builds), official Google test ads will be shown.
@export var is_test_mode: bool = false

# Optional: Add your physical device ID here if testing production ads on your real phone.
# When a real phone runs AdMob, look in logcat/console for:
# "Use RequestConfiguration.Builder.setTestDeviceIds(Arrays.asList("YOUR_DEVICE_ID"))"
@export var test_device_ids: Array[String] = []

var _rewarded_ad: RewardedAd = null
var _rewarded_loader: RewardedAdLoader = null
var _is_loading: bool = false
var _is_initialized: bool = false

# Pending callbacks for active show session
var _current_on_reward: Callable = Callable()
var _current_on_dismiss: Callable = Callable()
var _current_on_fail: Callable = Callable()
var _reward_granted_in_session: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_initialize_admob()

func get_rewarded_ad_unit_id() -> String:
	# If test mode is enabled, ALWAYS use Google's official safe test ad unit IDs
	if is_test_mode:
		return TEST_REWARDED_AD_UNIT_ID_ANDROID

	# Otherwise, fetch production Ad Unit ID configured in ProjectSettings or script
	var prod_id: String = ProjectSettings.get_setting("admob/rewarded/ad_unit_id", "")
	if not prod_id.is_empty():
		return prod_id

	push_warning("[AdMobManager] Production ad unit ID is empty! Falling back to test ID.")
	return TEST_REWARDED_AD_UNIT_ID_ANDROID

func is_native_admob_supported() -> bool:
	return OS.get_name() == "Android" or OS.get_name() == "iOS" or OS.has_feature("editor")

func _initialize_admob() -> void:
	if not is_native_admob_supported():
		print("[AdMobManager] Running on non-mobile platform without mock. Standby simulator active.")
		_is_initialized = true
		return

	print("[AdMobManager] Initializing Google Mobile Ads SDK (Test Mode: %s)..." % str(is_test_mode))
	
	var request_config := RequestConfiguration.new()
	request_config.tag_for_child_directed_treatment = RequestConfiguration.TagForChildDirectedTreatment.TRUE
	request_config.tag_for_under_age_of_consent = RequestConfiguration.TagForUnderAgeOfConsent.TRUE
	request_config.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_G
	if not test_device_ids.is_empty():
		request_config.test_device_ids = test_device_ids

	MobileAds.set_request_configuration(request_config)

	var on_init_listener := OnInitializationCompleteListener.new()
	on_init_listener.on_initialization_complete = func(_status: InitializationStatus) -> void:
		print("[AdMobManager] AdMob initialization complete.")
		_is_initialized = true
		load_rewarded_ad()

	MobileAds.initialize(on_init_listener)

func load_rewarded_ad() -> void:
	if _is_loading:
		return
	if _rewarded_ad != null:
		print("[AdMobManager] Rewarded ad is already cached and ready.")
		return

	if not is_native_admob_supported():
		print("[AdMobManager] Desktop simulated mode: Rewarded ad is ready.")
		rewarded_ad_loaded.emit()
		return

	_is_loading = true
	var unit_id: String = get_rewarded_ad_unit_id()
	print("[AdMobManager] Loading rewarded ad with Unit ID: %s" % unit_id)

	if _rewarded_loader == null:
		_rewarded_loader = RewardedAdLoader.new()

	var callback := RewardedAdLoadCallback.new()
	callback.on_ad_loaded = _on_ad_loaded
	callback.on_ad_failed_to_load = _on_ad_failed_to_load

	_rewarded_loader.load(unit_id, AdRequest.new(), callback)

func _on_ad_loaded(ad: RewardedAd) -> void:
	_is_loading = false
	_rewarded_ad = ad
	print("[AdMobManager] Rewarded ad loaded successfully.")
	_setup_ad_callbacks()
	rewarded_ad_loaded.emit()

func _on_ad_failed_to_load(error: LoadAdError) -> void:
	_is_loading = false
	_rewarded_ad = null
	var msg: String = error.message if error != null else "Unknown error"
	print("[AdMobManager] Rewarded ad failed to load: %s" % msg)
	rewarded_ad_failed_to_load.emit(msg)

func _pause_audio_for_ad() -> void:
	var sound_mgr = get_node_or_null("/root/SoundManager")
	if sound_mgr and sound_mgr.has_method("pause_bgm_for_ad"):
		sound_mgr.pause_bgm_for_ad()

func _resume_audio_after_ad() -> void:
	var sound_mgr = get_node_or_null("/root/SoundManager")
	if sound_mgr and sound_mgr.has_method("resume_bgm_after_ad"):
		sound_mgr.resume_bgm_after_ad()

func _setup_ad_callbacks() -> void:
	if _rewarded_ad == null:
		return

	var callbacks := FullScreenContentCallback.new()

	callbacks.on_ad_showed_full_screen_content = func() -> void:
		print("[AdMobManager] Rewarded ad full-screen displayed.")
		_pause_audio_for_ad()
		rewarded_ad_opened.emit()

	callbacks.on_ad_dismissed_full_screen_content = func() -> void:
		print("[AdMobManager] Rewarded ad dismissed.")
		_resume_audio_after_ad()
		_destroy_current_ad()
		rewarded_ad_closed.emit()
		if _current_on_dismiss.is_valid():
			_current_on_dismiss.call()
		_clear_session_callbacks()
		# Preload next ad automatically
		load_rewarded_ad()

	callbacks.on_ad_failed_to_show_full_screen_content = func(err: AdError) -> void:
		var msg: String = err.message if err != null else "Show failed"
		print("[AdMobManager] Rewarded ad failed to show: %s" % msg)
		_resume_audio_after_ad()
		_destroy_current_ad()
		if _current_on_fail.is_valid():
			_current_on_fail.call(msg)
		_clear_session_callbacks()
		# Preload next ad automatically
		load_rewarded_ad()

	_rewarded_ad.full_screen_content_callback = callbacks

func _destroy_current_ad() -> void:
	if _rewarded_ad != null:
		_rewarded_ad.destroy()
		_rewarded_ad = null

func _clear_session_callbacks() -> void:
	_current_on_reward = Callable()
	_current_on_dismiss = Callable()
	_current_on_fail = Callable()
	_reward_granted_in_session = false

func is_rewarded_ad_ready() -> bool:
	if not is_native_admob_supported():
		return true
	return _rewarded_ad != null

func show_rewarded_ad(
	on_reward: Callable = Callable(),
	on_dismiss: Callable = Callable(),
	on_fail: Callable = Callable()
) -> void:
	_current_on_reward = on_reward
	_current_on_dismiss = on_dismiss
	_current_on_fail = on_fail
	_reward_granted_in_session = false

	# If running on non-mobile without mock, provide seamless testing fallback
	if not is_native_admob_supported():
		print("[AdMobManager] Triggering simulated rewarded ad (Desktop fallback)...")
		_pause_audio_for_ad()
		_reward_granted_in_session = true
		user_earned_reward.emit(1, "lives_refill")
		if _current_on_reward.is_valid():
			_current_on_reward.call()
		_resume_audio_after_ad()
		if _current_on_dismiss.is_valid():
			_current_on_dismiss.call()
		_clear_session_callbacks()
		return

	if _rewarded_ad == null:
		print("[AdMobManager] Ad not loaded yet. Attempting immediate reload...")
		load_rewarded_ad()
		if _current_on_fail.is_valid():
			_current_on_fail.call("Transmission link initializing. Please try again in a moment.")
		_clear_session_callbacks()
		return

	_pause_audio_for_ad()

	var reward_listener := OnUserEarnedRewardListener.new()
	reward_listener.on_user_earned_reward = func(item: RewardedItem) -> void:
		_reward_granted_in_session = true
		var amt: int = item.amount if item != null else 1
		var typ: String = item.type if item != null else "lives"
		print("[AdMobManager] User earned reward: %d %s" % [amt, typ])
		user_earned_reward.emit(amt, typ)
		if _current_on_reward.is_valid():
			_current_on_reward.call()

	print("[AdMobManager] Showing rewarded ad to user...")
	_rewarded_ad.show(reward_listener)
