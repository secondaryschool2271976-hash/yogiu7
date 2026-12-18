extends Node
## Cell: multi-base manifest routing, the Android-only proposal (2026-12-18).
##
## What it proves, all of it offline and without a network:
##   A  the base-specific manifest name is derived from the old one and cannot collide with it or
##      with another build's name;
##   B  the fallback to the old name happens ONLY on a confirmed 404 - a 500, a timeout (0) or a
##      403 is an error, not an absence, and a 200 is never treated as absent;
##   C  the installed patch counts only for the build it was made for, so an APK update to a new
##      base does not inherit the old base's patch number and refuse the new base's patch;
##   D  the legacy manifest name is still exactly the string old clients ask for, so the migration
##      cannot silently move the file they read.
##
## Run: godot --headless --path . res://tests/patch_route_cell.tscn

var checks := 0
var fails := 0

func _check(name: String, ok: bool, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, ("  [" + detail + "]") if detail != "" else ""])

func _ready() -> void:
	var pf := load("res://autoload/patch_fetch.gd")
	_arm_naming(pf)
	_arm_routing(pf)
	_arm_installed_per_base(pf)
	_arm_legacy_name(pf)
	_arm_retry_policy(pf)
	print("== patch route cell: %d checks, %d failed" % [checks, fails])
	get_tree().quit(0 if fails == 0 else 1)

func _arm_naming(pf) -> void:
	var a: String = pf.base_specific_url("https://x/update-feed/patch_manifest.json", 97588076)
	_check("A1 android name carries the base code",
		a == "https://x/update-feed/patch_manifest-97588076.json", a)
	var pc: String = pf.base_specific_url("https://x/update-feed/patch_manifest_pc.json", 94)
	_check("A2 the same rule gives the PC name without a branch",
		pc == "https://x/update-feed/patch_manifest_pc-94.json", pc)
	_check("A3 no code, no specific name", pf.base_specific_url("https://x/patch_manifest.json", 0) == "")
	_check("A4 a non-json name is left alone", pf.base_specific_url("https://x/manifest.txt", 5) == "")
	var b: String = pf.base_specific_url("https://x/update-feed/patch_manifest.json", 97446913)
	_check("A5 two builds cannot land on one name", a != b)
	_check("A6 neither can collide with the legacy name",
		a != "https://x/update-feed/patch_manifest.json" and b != a)

func _arm_routing(pf) -> void:
	_check("B1 404 is the only absence", pf.route_for_status(404) == "legacy")
	_check("B2 200 is present", pf.route_for_status(200) == "specific")
	_check("B3 206 is present", pf.route_for_status(206) == "specific")
	_check("B4 a server error is not an absence", pf.route_for_status(500) == "error")
	_check("B5 no response at all is not an absence", pf.route_for_status(0) == "error")
	_check("B6 403 is not an absence", pf.route_for_status(403) == "error")

func _arm_installed_per_base(pf) -> void:
	var dir := "user://patch_route_cell"
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("current.json")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"patch_version": 7, "base_apk_version": 111}))
	f.close()
	var node = pf.new()
	node.patch_dir = dir
	var got_same: int = node._read_installed_version()
	# the running build in a source tree has no build_info.json, so its code is 0: 111 must not count
	_check("C1 a patch for another base does not count", got_same == 0, str(got_same))
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"patch_version": 7, "base_apk_version": node._build_version_code()}))
	f.close()
	var got_own: int = node._read_installed_version()
	_check("C2 a patch for this build counts", got_own == 7, str(got_own))
	node.free()
	DirAccess.remove_absolute(path)

func _arm_retry_policy(pf) -> void:
	_check("E1 a dropped connection is retryable", pf.is_retryable("manifest_unreachable") == true)
	_check("E2 an empty body is retryable", pf.is_retryable("download_empty") == true)
	_check("E3 a bad signature is NOT retryable", pf.is_retryable("signature_invalid patch_version=6") == false)
	_check("E4 a malformed manifest is NOT retryable", pf.is_retryable("manifest_not_json specific=x") == false)
	_check("E5 a wrong base is NOT retryable", pf.is_retryable("base_version_mismatch want=1 have=2") == false)
	_check("E6 a wrong platform is NOT retryable", pf.is_retryable("platform_mismatch want=pc have=android") == false)
	_check("E7 the wait doubles and stops at the ceiling", [pf.retry_wait(1, 5.0), pf.retry_wait(2, 5.0), pf.retry_wait(3, 5.0), pf.retry_wait(9, 5.0)] == [5.0, 10.0, 20.0, 60.0])
	_check("E8 a long outage fits in the retry window", pf.retry_wait(1, 30.0) + pf.retry_wait(2, 30.0) + pf.retry_wait(3, 30.0) + pf.retry_wait(4, 30.0) + pf.retry_wait(5, 30.0) <= 600.0)


func _arm_legacy_name(pf) -> void:
	var legacy := String(pf.DEFAULT_MANIFEST_URL)
	_check("D1 the legacy android name old clients ask for is unchanged",
		legacy == "https://raw.githubusercontent.com/secondaryschool2271976-hash/yogiu7/update-feed/patch_manifest.json", legacy)
