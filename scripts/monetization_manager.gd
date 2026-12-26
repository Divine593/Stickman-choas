extends Node

signal reward_earned
signal ad_unavailable
signal ads_ready

const ADMOB_SCRIPT_PATH := "res://addons/AdmobPlugin/Admob.gd"
const ANDROID_TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"

var _admob: Node
var _ads_allowed := false
var _rewarded_loaded := false
var _reward_in_progress := false
var _reward_earned_this_ad := false


func _ready() -> void:
	if not OS.has_feature("android"):
		return
	if not ResourceLoader.exists(ADMOB_SCRIPT_PATH):
		return

	var admob_script: Script = load(ADMOB_SCRIPT_PATH)
	if admob_script == null:
		return

	_admob = Node.new()
	_admob.name = "Admob"
	_admob.set_script(admob_script)
	_admob.set("is_real", false)
	_admob.set("android_debug_application_id", ANDROID_TEST_APP_ID)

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
	add_child(_admob)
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
	var status := consent.to_status_string()
	_ads_allowed = status == "NOT_REQUIRED" or status == "OBTAINED"
	if not _ads_allowed:
		return
	ads_ready.emit()
	if not _admob.is_rewarded_ad_loaded():
		_admob.load_rewarded_ad()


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
