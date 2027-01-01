extends Node
## Rewarded video ads (Android only), through the AdMob plugin in game/android/ads/.
##
## REWARDED ONLY. A player taps "شاهد إعلاناً" in the menu, chooses to watch a short video, and
## when the video pays out the game grants one thing: an extra spin of the packs wheel. Nothing
## else in the game plays an ad - no banner, no interstitial, no ad between duels - and nothing
## here plays an ad the player did not ask for.
##
## TEST ADS, AND SAYING SO. The two ids below are Google's official DEMO ids, published by Google
## for exactly this: a rewarded demo unit and a demo app id that are not attached to anyone's
## AdMob account. Taps on them cannot be charged to an advertiser and cannot flag an account for
## invalid traffic. THE BUILD IS RUNNING TEST ADS UNTIL THE LINE MARKED "REAL UNIT" CHANGES.
## The app id is not read here: it lives in the manifest, in game/android/ads/manifest_ads.xml,
## because the SDK reads it from there before any of this code runs.
##
## WHAT A REAL AD NEEDS FROM HIM (the report carries this too): an AdMob account, the app
## registered in it (Android, package com.powerofchaos.arabic.edition), one Rewarded ad unit, and
## then two ids pasted into two files - the app id in game/android/ads/manifest_ads.xml and the
## unit id in REWARDED_UNIT_ID below - followed by a new build. A patch cannot change the manifest.

## Plugin name on the Java side: game/android/ads/java/com/powerofchaos/ads/RewardedAdsPlugin.java
const PLUGIN_NAME := "RewardedAds"

## Google's demo AdMob app id (in manifest_ads.xml, repeated here so both ids are in one place).
const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
## Google's demo rewarded ad unit, from developers.google.com/admob/android/test-ads.
const TEST_REWARDED_UNIT_ID := "ca-app-pub-3940256099942544/5224354917"

## REAL UNIT: replace the line below with the AdMob rewarded ad unit id when it exists.
const REWARDED_UNIT_ID := TEST_REWARDED_UNIT_ID

signal sdk_ready
signal ad_loaded
signal ad_failed(message: String)
signal ad_shown
signal ad_dismissed
## Emitted once per paid-out ad, after the reward has been granted.
signal reward_granted

var _plugin: Object = null
var _loaded := false
var _last_error := ""
var _initialized := false


func _ready() -> void:
	if OS.get_name() != "Android":
		return
	_ensure_plugin()


## The plugin object, or null on every platform that is not Android (and on an Android build that
## was made without the plugin, which is the honest "ads are not available" answer).
func _ensure_plugin() -> Object:
	if _plugin != null and is_instance_valid(_plugin):
		return _plugin
	if not Engine.has_singleton(PLUGIN_NAME):
		return null
	_plugin = Engine.get_singleton(PLUGIN_NAME)
	if _plugin == null:
		return null
	if _plugin.has_signal("ad_loaded") and not _plugin.ad_loaded.is_connected(_on_ad_loaded):
		_plugin.ad_loaded.connect(_on_ad_loaded)
		_plugin.ad_failed.connect(_on_ad_failed)
		_plugin.ad_shown.connect(_on_ad_shown)
		_plugin.ad_dismissed.connect(_on_ad_dismissed)
		_plugin.ad_earned.connect(_on_ad_earned)
		_plugin.sdk_ready.connect(_on_sdk_ready)
	return _plugin


## True when this build can show a rewarded ad at all. False on PC, and false on an Android build
## with no plugin in it.
func available() -> bool:
	return _ensure_plugin() != null


func is_ready() -> bool:
	return _loaded and available()


func last_error() -> String:
	return _last_error


func is_test_unit() -> bool:
	return REWARDED_UNIT_ID == TEST_REWARDED_UNIT_ID


## Starts consent and the SDK once per run. Safe to call repeatedly.
func initialize() -> void:
	var plugin := _ensure_plugin()
	if plugin == null or _initialized:
		return
	_initialized = true
	plugin.call("initialize")


## Asks for one ad. The plugin keeps the request queued until the SDK is ready, so this can be
## called the moment the menu appears.
func request_load() -> void:
	var plugin := _ensure_plugin()
	if plugin == null:
		return
	plugin.call("load_ad", REWARDED_UNIT_ID)


## Shows the loaded ad. Returns false when there is nothing to show, which the caller should
## treat as "not yet", not as an error the player caused.
func show_ad() -> bool:
	var plugin := _ensure_plugin()
	if plugin == null or not _loaded:
		return false
	var shown: bool = bool(plugin.call("show_ad"))
	if shown:
		_loaded = false
	return shown


func _on_sdk_ready() -> void:
	sdk_ready.emit()
	request_load()


func _on_ad_loaded() -> void:
	_loaded = true
	_last_error = ""
	ad_loaded.emit()


func _on_ad_failed(message: String) -> void:
	_loaded = false
	_last_error = message
	ad_failed.emit(message)


func _on_ad_shown() -> void:
	ad_shown.emit()


func _on_ad_dismissed() -> void:
	_loaded = false
	ad_dismissed.emit()


func _on_ad_earned(_amount: int, _type: String) -> void:
	# The one place a paid-out ad becomes something in the game. What it pays is decided in
	# core/rewarded_ad_reward.gd, and nothing else in this file grants anything.
	RewardedAdReward.grant()
	reward_granted.emit()
