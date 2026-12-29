class_name OxCallout
extends PanelContainer

const SECONDS := 1.5


static func announce(host: Control, text: String) -> void:
	var callout := OxCallout.new()
	callout.theme_type_variation = &"OxGoldBox"
	callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	callout.z_index = 2
	callout.add_child(OxLabel.literal(text, &"OxCall").centered())
	callout.top_level = true
	host.add_child(callout)
	callout.reset_size()
	var middle := host.get_global_rect().get_center() - callout.size / 2.0
	callout.global_position = middle.round()
	OxMotion.fade_in(callout, OxMotion.QUICK)
	await OxMotion.pause(callout, SECONDS)
	if not is_instance_valid(callout):
		return
	await OxMotion.fade_out(callout, OxMotion.QUICK)
	callout.queue_free()
