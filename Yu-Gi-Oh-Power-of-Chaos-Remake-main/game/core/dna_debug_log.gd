class_name DnaDebugLog
extends RefCounted
## Diagnostic lines go to the console/log only. There is no on-screen overlay in any build.


static func note(text: String) -> void:
	print("[diag] ", text)


static func add(text: String) -> void:
	print("[diag] ", text)
