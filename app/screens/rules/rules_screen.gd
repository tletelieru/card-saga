extends OxScreen

var _list := VBoxContainer.new()


func _init() -> void:
	super()
	game = Router.game


func _build() -> void:
	set_top_bar(OxTopBar.create("RULES_%s" % String(game).to_upper(), true))
	var tabs: Array[String] = []
	for section: Dictionary in RuleBook.sections(game):
		tabs.append(section["tab"] as String)
	body.add_child(OxSegmented.create(tabs, 0, _fill))
	_list.add_theme_constant_override(&"separation", 8)
	body.add_child(_list)
	_fill(0)


func _fill(index: int) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for rule: Array in RuleBook.sections(game)[index]["rules"]:
		var box := OxPanel.create()
		box.content.add_child(OxLabel.create(rule[0] as String, &"", true))
		var example := rule[1] as String
		if not example.is_empty():
			box.content.add_child(_example(example))
		_list.add_child(box)


func _example(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 6)
	for part in text.split(" "):
		if RuleBook.is_card(part):
			row.add_child(OxCard.create(RuleBook.parse(part), OxCard.SMALL))
			continue
		var text_key: String = RuleBook.WORDS.get(part, part.replace("=", "= "))
		var label := OxLabel.create(text_key, &"OxMuted").centered()
		label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.add_child(label)
	return row
