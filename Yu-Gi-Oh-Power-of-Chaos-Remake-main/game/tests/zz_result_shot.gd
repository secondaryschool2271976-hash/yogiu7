extends Node2D
var _dr: DuelResult
func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.20, 0.22, 0.20))
	_dr = DuelResult.new()
	add_child(_dr)
	_dr.game = "yugi"
	_dr.result = 1
	_dr._owns_banner = true
	_dr._state = 2
	_dr._banner = 0
	_dr._t = 0
	_dr._lang = "a"
	_run.call_deferred()
func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame
func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/zz_final_%s.png" % tag)
	print("SHOT %s notice=%s" % [tag, str(Online.top_notice_rect())])
func _run() -> void:
	await _frames(4)
	if not is_instance_valid(Online._global_invite_layer):
		Online._build_global_invite_toast()
	Online.show_top_notice("التصنيف: 1240 (+25)", 120.0)
	await _frames(8)
	_dr.queue_redraw()
	await _frames(2)
	await _shot("notice_up_banner_centre")
	get_tree().quit()
