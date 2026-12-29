class_name OxColorPicker
extends GridContainer

signal picked(hue: int)

const COLUMNS := 2


static func open(host: Control, action: Callable) -> OxDialog:
	var picker := OxColorPicker.new()
	var close := OxButton.create("CLOSE")
	close.name = "close"
	var dialog := OxDialog.with_content("CHOOSE_COLOR", picker, [close])
	picker.picked.connect(
		func(hue: int) -> void:
			dialog.queue_free()
			action.call(hue)
	)
	host.add_child(dialog)
	return dialog


func _init() -> void:
	columns = COLUMNS
	add_theme_constant_override(&"h_separation", Tokens.GAP)
	add_theme_constant_override(&"v_separation", Tokens.GAP)
	for hue in OneDeck.HUES:
		add_child(OxColorSwatch.choice(hue, picked.emit.bind(hue)))
