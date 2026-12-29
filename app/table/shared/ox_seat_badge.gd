class_name OxSeatBadge
extends OxPanel

var _name := OxLabel.literal("").centered().one_line()
var _detail := OxLabel.literal("", &"OxMuted").centered().one_line()
var _hand := OxOpponentHand.new()


static func for_player(player_name: String) -> OxSeatBadge:
	var badge := OxSeatBadge.new()
	badge._name.shrink_to_fit(player_name)
	return badge


func _init() -> void:
	super()
	theme_type_variation = &"OxTight"
	content.add_theme_constant_override(&"separation", 0)
	for part: Control in [_name, _detail, _hand]:
		content.add_child(part)


func set_detail(text: String) -> void:
	_detail.shrink_to_fit(text)


func set_count(count: int) -> void:
	_hand.count = count


func set_open_card(card: int) -> void:
	_hand.open_card = card
	var held := card != OxOpponentHand.NO_CARD
	accessibility_description = OxCard.describe(card) if held else ""


func open_card() -> int:
	return _hand.open_card


func drop_card() -> void:
	_hand.count = maxi(_hand.count - 1, 0)


func anchor() -> Vector2:
	return _hand.get_global_rect().get_center()
