class_name OxAwayBanner
extends OxPanel

var over: Control
var _seat := -1
var _title := OxLabel.literal("", &"", true)
var _detail := OxLabel.literal("", &"OxMuted", true)
var _cover := OxButton.create("PUT_BOT", Callable(), OxButton.Kind.SMALL)


func _init() -> void:
	super()
	theme_type_variation = &"OxRaised"
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.GAP)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override(&"separation", 0)
	texts.add_child(_title)
	texts.add_child(_detail)
	row.add_child(texts)
	_cover.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_cover)
	content.add_child(row)
	_cover.pressed.connect(_on_cover)
	hide()


func _process(_delta: float) -> void:
	_seat = _first_away()
	visible = _seat >= 0
	if not visible:
		return
	var place := over.get_global_rect()
	global_position = place.position
	size = Vector2(place.size.x, 0.0)
	_title.text = tr("PERSON_LOST").format({"name": Session.seat_name(_seat)})
	_detail.text = tr("BOT_PLAYS_IN").format({"seconds": Lobby.away_seconds(_seat)})
	_cover.disabled = not Lobby.client.is_creator()


func _first_away() -> int:
	if not Session.is_remote() or not Lobby.is_active() or not Lobby.client.is_joined():
		return -1
	if Session.view()["over"]:
		return -1
	for seat: int in Session.view()["players"]:
		if Lobby.away_seconds(seat) >= 0:
			return seat
	return -1


func _on_cover() -> void:
	Lobby.client.cover(_seat)
