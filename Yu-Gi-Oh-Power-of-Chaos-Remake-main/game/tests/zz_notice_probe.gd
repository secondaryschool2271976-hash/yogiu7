extends Node2D
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(Online._global_invite_layer):
		Online._build_global_invite_toast()
	Online.show_top_notice("التصنيف: 1240 (+25)", 120.0)
	for i in 6: await get_tree().process_frame
	print("PATCHED panel=", Online._top_notice.size, " label=", Online._top_notice_label.size, " rect=", Online.top_notice_rect())
	Online.show_top_notice("تحذير: إصدار مختلف عن الخصم (1.4.9 مقابل 1.4.8) - التحديث مطلوب قبل المبارزة", 120.0)
	for i in 6: await get_tree().process_frame
	print("LONG panel=", Online._top_notice.size, " rect=", Online.top_notice_rect())
	get_tree().quit()
