class_name OxScoreTable
extends GridContainer

const MANY := 4
const CROWDED := 5


static func create(head: Array[String], rows: Array[Array], highlight: int = -1) -> OxScoreTable:
	var table := OxScoreTable.new()
	table.columns = head.size()
	if table.columns > MANY:
		table.add_theme_constant_override(&"h_separation", 6)
	table._add_row(head, &"OxMuted")
	if table.columns > CROWDED:
		table._wrap_names()
	for index in rows.size():
		table._add_row(rows[index], &"OxAccent" if index == highlight else &"")
	return table


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"h_separation", Tokens.GAP)
	add_theme_constant_override(&"v_separation", 6)


func _add_row(cells: Array, style: StringName) -> void:
	for column in cells.size():
		var label := OxLabel.create(str(cells[column]), style)
		if column > 0 or columns < MANY:
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		else:
			label.autowrap_mode = TextServer.AUTOWRAP_OFF
			label.size_flags_horizontal = Control.SIZE_FILL
		if column > 0:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(label)


func _wrap_names() -> void:
	for column in range(1, columns):
		var label := get_child(column) as Label
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.max_lines_visible = 2
