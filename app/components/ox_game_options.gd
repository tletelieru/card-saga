class_name OxGameOptions
extends VBoxContainer


static func create(game: StringName, values: Dictionary) -> OxGameOptions:
	var box := OxGameOptions.new()
	box.add_theme_constant_override(&"separation", Tokens.GAP)
	var switches := OxPanel.create()
	for option in GameRegistry.module(game).options():
		var id: String = option["id"]
		if values[id] is bool:
			if switches.content.get_child_count() > 0:
				switches.content.add_child(HSeparator.new())
			switches.content.add_child(_switch(game, id, values))
			continue
		box.add_child(OxLabel.create(_key(game, id)))
		box.add_child(_choice(option["values"] as Array, id, values))
	if switches.content.get_child_count() > 0:
		box.add_child(switches)
	return box


static func describe(game: StringName, values: Dictionary) -> String:
	var parts: Array[String] = []
	for option in GameRegistry.module(game).options():
		var id: String = option["id"]
		var title := TranslationServer.translate(_key(game, id))
		if not values[id] is bool:
			parts.append("%s: %d" % [title, values[id]])
		elif values[id]:
			parts.append(title)
	return ". ".join(parts)


static func _key(game: StringName, id: String) -> String:
	return ("OPTION_%s_%s" % [game, id]).to_upper()


static func _switch(game: StringName, id: String, values: Dictionary) -> OxToggle:
	var key := _key(game, id)
	return OxToggle.create(
		key, key + "_HINT", values[id] as bool, func(on: bool) -> void: values[id] = on
	)


static func _choice(choices: Array, id: String, values: Dictionary) -> OxSegmented:
	var labels: Array[String] = []
	for choice: int in choices:
		labels.append(str(choice))
	return OxSegmented.create(
		labels, choices.find(values[id]), func(index: int) -> void: values[id] = choices[index]
	)
