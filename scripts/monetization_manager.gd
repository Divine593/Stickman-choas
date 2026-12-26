extends Node

signal reward_earned
signal ad_unavailable
signal ads_ready
signal interstitial_closed
signal interstitial_unavailable

const ADMOB_CONFIG_SCENE_PATH := "res://scenes/admob_config.tscn"

var _admob: Variant
var _ads_allowed := false
var _rewarded_loaded := false
var _reward_in_progress := false
var _reward_earned_this_ad := false
var _interstitial_loaded := false
var _interstitial_in_progress := false


func _ready() -> void:
	if not OS.has_feature("android"):
		return
	if not ResourceLoader.exists(ADMOB_CONFIG_SCENE_PATH):
		return

	var config_scene: PackedScene = load(ADMOB_CONFIG_SCENE_PATH)
	if config_scene == null:
		return
	var config_root := config_scene.instantiate()
	_admob = config_root.get_node_or_null("Admob")
	if not is_instance_valid(_admob):
		config_root.queue_free()
		return

	_admob.connect("initialization_completed", _on_initialization_completed)
	_admob.connect("consent_info_updated", _on_consent_info_updated)
	_admob.connect("consent_info_update_failed", _on_consent_info_update_failed)
	_admob.connect("consent_form_loaded", _on_consent_form_loaded)
	_admob.connect("consent_form_dismissed", _on_consent_form_dismissed)
	_admob.connect("consent_form_failed_to_load", _on_consent_form_failed_to_load)
	_admob.connect("rewarded_ad_loaded", _on_rewarded_ad_loaded)
	_admob.connect("rewarded_ad_failed_to_load", _on_rewarded_ad_failed_to_load)
	_admob.connect("rewarded_ad_user_earned_reward", _on_rewarded_ad_user_earned_reward)
	_admob.connect("rewarded_ad_dismissed_full_screen_content", _on_rewarded_ad_dismissed)
	_admob.connect("rewarded_ad_failed_to_show_full_screen_content", _on_rewarded_ad_failed_to_show)
	_admob.connect("interstitial_ad_loaded", _on_interstitial_ad_loaded)
	_admob.connect("interstitial_ad_failed_to_load", _on_interstitial_ad_failed_to_load)
	_admob.connect("interstitial_ad_dismissed_full_screen_content", _on_interstitial_ad_dismissed)
	_admob.connect("interstitial_ad_failed_to_show_full_screen_content", _on_interstitial_ad_failed_to_show)
	_admob.connect("privacy_options_form_dismissed", _on_privacy_options_form_dismissed)
	add_child(config_root)
	_admob.initialize()

func is_available() -> bool:
	return _ads_allowed and is_instance_valid(_admob)


func show_rewarded() -> bool:
	if not is_available() or _reward_in_progress:
		return false

	_reward_in_progress = true
	_reward_earned_this_ad = false
	if _rewarded_loaded and _admob.is_rewarded_ad_loaded():
		_show_loaded_rewarded()
	else:
		_rewarded_loaded = false
		_admob.load_rewarded_ad()
	return true



func show_interstitial() -> bool:
	if not is_available() or _interstitial_in_progress or not _interstitial_loaded:
		return false
	_interstitial_in_progress = true
	_interstitial_loaded = false
	_admob.show_interstitial_ad()
	return true

func show_privacy_options() -> bool:
	if not is_instance_valid(_admob) or not _ads_allowed:
		return false
	if not _admob.is_privacy_options_required():
		return false
	_admob.show_privacy_options_form()
	return true

func _show_loaded_rewarded() -> void:
	if not _reward_in_progress or not is_instance_valid(_admob):
		return
	_rewarded_loaded = false
	_admob.show_rewarded_ad()


func _on_initialization_completed(_status_data: Variant) -> void:
	_admob.update_consent_info()


func _on_consent_info_updated() -> void:
	if _admob.is_consent_form_available():
		_admob.load_consent_form()
	else:
		_enable_ads_if_consent_allows()


func _on_consent_info_update_failed(_error_data: Variant) -> void:
	_enable_ads_if_consent_allows()


func _on_consent_form_loaded() -> void:
	_admob.show_consent_form()


func _on_consent_form_dismissed(_error_data: Variant) -> void:
	_enable_ads_if_consent_allows()


func _on_consent_form_failed_to_load(_error_data: Variant) -> void:
	_enable_ads_if_consent_allows()


func _enable_ads_if_consent_allows() -> void:
	var consent = _admob.get_consent_status()
	if consent == null:
		return
	var status: String = consent.to_status_string()
	_ads_allowed = status == "NOT_REQUIRED" or status == "OBTAINED"
	if not _ads_allowed:
		return
	ads_ready.emit()
	if not _admob.is_rewarded_ad_loaded():
		_admob.load_rewarded_ad()
	if not _admob.is_interstitial_ad_loaded():
		_admob.load_interstitial_ad()


func _on_rewarded_ad_loaded(_ad_info: Variant, _response_info: Variant) -> void:
	_rewarded_loaded = true
	if _reward_in_progress:
		_show_loaded_rewarded()


func _on_rewarded_ad_failed_to_load(_ad_info: Variant, _error_data: Variant) -> void:
	_rewarded_loaded = false
	if _reward_in_progress:
		_reward_in_progress = false
		ad_unavailable.emit()


func _on_rewarded_ad_user_earned_reward(_ad_info: Variant, _reward_data: Variant) -> void:
	if _reward_in_progress and not _reward_earned_this_ad:
		_reward_earned_this_ad = true
		reward_earned.emit()


func _on_rewarded_ad_dismissed(_ad_info: Variant) -> void:
	_reward_in_progress = false
	_rewarded_loaded = false
	if _ads_allowed and is_instance_valid(_admob):
		_admob.load_rewarded_ad()


func _on_rewarded_ad_failed_to_show(_ad_info: Variant, _error_data: Variant) -> void:
	_reward_in_progress = false
	_rewarded_loaded = false
	ad_unavailable.emit()
	if _ads_allowed and is_instance_valid(_admob):
		_admob.load_rewarded_ad()

func _on_interstitial_ad_loaded(_ad_info: Variant, _response_info: Variant) -> void:
	_interstitial_loaded = true

func _on_interstitial_ad_failed_to_load(_ad_info: Variant, _error_data: Variant) -> void:
	_interstitial_loaded = false
	if _interstitial_in_progress:
		_interstitial_in_progress = false
		interstitial_unavailable.emit()

func _on_interstitial_ad_dismissed(_ad_info: Variant) -> void:
	_interstitial_in_progress = false
	_interstitial_loaded = false
	interstitial_closed.emit()
	if _ads_allowed and is_instance_valid(_admob):
		_admob.load_interstitial_ad()

func _on_interstitial_ad_failed_to_show(_ad_info: Variant, _error_data: Variant) -> void:
	_interstitial_in_progress = false
	_interstitial_loaded = false
	interstitial_unavailable.emit()
	if _ads_allowed and is_instance_valid(_admob):
		_admob.load_interstitial_ad()

func _on_privacy_options_form_dismissed(_error_data: Variant) -> void:
	_enable_ads_if_consent_allows()
