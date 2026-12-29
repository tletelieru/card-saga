extends OxScreen

const FILTERS: Array[String] = ["ALL", "MODE_BOTS", "MODE_LOCAL", "MODE_ONLINE"]
const MODES: Array[String] = ["", "bots", "local", "online"]
const WEEKDAYS: Array[String] = [
	"SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY"
]
const PLACES: Array[String] = ["", "PLACE_1", "PLACE_2", "PLACE_3", "PLACE_4", "PLACE_5", "PLACE_6"]
const DAY := 86400
const SHOWN := 60

var _list := VBoxContainer.new()
var _summary := OxLabel.literal("", &"OxMuted").centered()
var _entries: Array[Dictionary] = []


func _build() -> void:
	_entries = HistoryStore.read()
	set_top_bar(OxTopBar.create("HISTORY", true))
	body.add_child(OxSegmented.create(FILTERS, 0, _fill))
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_list)
	footer.add_child(_summary)
	_fill(0)


func _fill(filter: int) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var found := _entries.filter(
		func(entry: Dictionary) -> bool: return filter == 0 or entry["mode"] == MODES[filter]
	)
	var won := found.filter(func(entry: Dictionary) -> bool: return _is_win(entry)).size()
	_summary.text = tr("HISTORY_SUMMARY").format({"played": found.size(), "won": won})
	if found.is_empty():
		_list.add_child(OxEmptyState.create(&"crown", "HISTORY_EMPTY", "HISTORY_EMPTY_HINT"))
		return
	var box := OxPanel.create()
	for entry: Dictionary in found.slice(0, SHOWN):
		if box.content.get_child_count() > 0:
			box.content.add_child(HSeparator.new())
		box.content.add_child(_row(entry))
	_list.add_child(box)


func _row(entry: Dictionary) -> OxListRow:
	var id := StringName(entry["game"] as String)
	var icon := OxIcon.create(GameList.icon(id), 26.0)
	icon.game = id
	var mode := tr(
		"AGAINST_BOTS" if entry["mode"] == "bots" else "MODE_%s" % entry["mode"].to_upper()
	)
	var detail := "%s, %s" % [_day(int(entry["at"])), mode]
	var place := clampi(int(entry["place"]), 1, PLACES.size() - 1)
	var text := "RESULT_TIED" if entry["tied"] else PLACES[place]
	var outcome := OxLabel.create(text, &"OxGood" if _is_win(entry) else &"")
	return OxListRow.create(icon, "GAME_%s" % String(id).to_upper(), detail, outcome)


func _is_win(entry: Dictionary) -> bool:
	return int(entry["place"]) == 1 and not entry["tied"]


func _day(at: int) -> String:
	var shift := int(Time.get_time_zone_from_system()["bias"]) * 60
	var now := int(Time.get_unix_time_from_system()) + shift
	var local := at + shift
	var days := now / DAY - local / DAY
	if days <= 0:
		return tr("TODAY")
	if days == 1:
		return tr("YESTERDAY")
	var date := Time.get_datetime_dict_from_unix_time(local)
	if days < 7:
		return tr(WEEKDAYS[date["weekday"] as int])
	return "%02d-%02d-%d" % [date["day"], date["month"], date["year"]]
