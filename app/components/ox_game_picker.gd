class_name OxGamePicker
extends RefCounted


static func open(host: Control, picked: Callable) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 8)
	var cancel := OxButton.create("CANCEL")
	cancel.name = "cancel"
	var dialog := OxDialog.with_content("CHOOSE_GAME", grid, [cancel])
	for id in GameList.ICONS:
		if not GameRegistry.has(id):
			continue
		var tile := GameList.tile(id)
		tile.pressed.connect(
			func() -> void:
				dialog.queue_free()
				picked.call(id)
		)
		grid.add_child(tile)
	host.add_child(dialog)
