extends Node
## Renders the update dialog at 100% with the real 1.9.8 manifest numbers and saves a PNG, so the
## layout can be looked at instead of assumed. Run:
##   xvfb-run -a godot --path game --resolution 1280x720 res://tests/patch_probe/update_dialog_shot.tscn
const NOTES := "إصلاح سحب البطاقة في محرر الدكة، وإصلاح فتح البطاقة المقلوبة عند الخصم، وإصلاح فتح Quick-Play بدون سلسلة، وإصلاح عرض وضع البطاقة في منطقة 0xaa"

func _ready() -> void:
	await get_tree().process_frame
	var dialog: Control = load("res://scenes/launcher/update_dialog.gd").new()
	add_child(dialog)
	dialog.present(NOTES, 638812)
	dialog.set_progress(638812, "اكتمل التنزيل، جارٍ التحقق من التوقيع...")
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print("SHOT ", img.get_width(), "x", img.get_height())
	img.save_png("/tmp/build/out/dialog.png")
	get_tree().quit()
