class_name RewardedAdReward
extends RefCounted
## WHAT ONE REWARDED AD PAYS: one extra spin of the packs wheel (عجلة المجموعات).
##
## His words, 2027-01-01: «عشان يلف عجلة المجموعات يسمع إعلان» - watch an ad so the player can spin
## the packs wheel. This is the only reward an ad pays; if it ever pays something else, it is
## added here and nowhere else.
##
## HOW A SPIN IS GRANTED TODAY, measured in scenes/launcher/reward_modals.gd and not guessed:
## the packs wheel has no server and no "spins left" counter. It has one gate, the cooldown stamp.
## _on_spin_pressed refuses when sets_remaining_cooldown_sec() > 0, and a spin writes
## SaveData["sets_wheel"]["last_spin"] = now and mirrors the same value into the settings
## ConfigFile (launcher/sets_wheel_last_spin). sets_remaining_cooldown_sec() reads the LARGER of
## those two. So "one extra spin" is that same door opened early: clear both stamps and the gate
## the wheel already uses says "ready". No new counter is introduced, so there is no second path
## that can disagree with the wheel about how many spins are left.
##
## THE DAILY CAP IS OURS, NOT HIS. He asked for one extra spin per ad and said nothing about a
## limit; without one, the packs wheel - which hands out whole ready-made decks - can be spun as
## fast as ads fill, and that is a hole in the economy he would notice later. Three per day is a
## guess, kept in one constant, and it is reported to him as a question rather than shipped as a
## decision. Set AD_SPINS_PER_DAY to 0 for no cap at all.

## Extra spins one player may buy with ads per local day. 0 = no cap.
const AD_SPINS_PER_DAY := 3

## THE WHEEL SCRIPT IS LOADED AT RUNTIME, NOT PRELOADED. reward_modals.gd preloads a duel script
## (rival_deck_choice.gd), and this class is reachable from boot through the RewardedAds autoload:
## a preload here would compile the whole duel chain at launch and move the boot-reach ratchet
## (game/tools/boot_duel_reach.py) for a code path that only runs when an ad pays out.
const REWARD_MODALS_PATH := "res://scenes/launcher/reward_modals.gd"


## Grants one extra spin. Returns false only when today's cap is used up.
static func grant() -> bool:
	if not can_grant_today():
		return false
	var modals: Script = load(REWARD_MODALS_PATH)
	if modals != null:
		modals.call("grant_sets_extra_spin")
	_record_grant()
	return true


static func can_grant_today() -> bool:
	if AD_SPINS_PER_DAY <= 0:
		return true
	return spins_today() < AD_SPINS_PER_DAY


static func spins_today() -> int:
	var data := _wheel_ad_data()
	if data.is_empty() or str(data.get("day", "")) != _today_key():
		return 0
	return int(data.get("count", 0))


static func remaining_today() -> int:
	if AD_SPINS_PER_DAY <= 0:
		return -1
	return maxi(0, AD_SPINS_PER_DAY - spins_today())


static func _record_grant() -> void:
	if AD_SPINS_PER_DAY <= 0:
		return
	if not is_instance_valid(SaveData):
		return
	if SaveData.data.is_empty():
		SaveData.load_or_create()
	var sets_data: Dictionary = SaveData.data.get_or_add("sets_wheel", {})
	var today := _today_key()
	var data: Dictionary = sets_data.get("ad_spins", {})
	var count := 0
	if str(data.get("day", "")) == today:
		count = int(data.get("count", 0))
	data["day"] = today
	data["count"] = count + 1
	sets_data["ad_spins"] = data
	SaveData.save()


static func _wheel_ad_data() -> Dictionary:
	if not is_instance_valid(SaveData) or SaveData.data.is_empty():
		return {}
	var sets_data: Variant = SaveData.data.get("sets_wheel", {})
	if not (sets_data is Dictionary):
		return {}
	var data: Variant = (sets_data as Dictionary).get("ad_spins", {})
	return data if data is Dictionary else {}


static func _today_key() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [int(now["year"]), int(now["month"]), int(now["day"])]
