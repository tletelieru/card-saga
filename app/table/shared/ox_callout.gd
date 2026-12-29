class_name OxCallout
extends PanelContainer

const SECONDS := 1.1


static func announce(host: Control, text: String) -> void:
	var callout := OxCallout.new()
	callout.theme_type_variation = &"OxGoldBox"
	callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	callout.z_index = 2
	callout.add_child(OxLabel.literal(text, &"OxCall").centered())
	host.add_child(callout)
	callout.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	OxMotion.fade_in(callout, OxMotion.QUICK)
	await OxMotion.pause(callout, SECONDS)
	if not is_instance_valid(callout):
		return
	await OxMotion.fade_out(callout, OxMotion.QUICK)
	callout.queue_free()
