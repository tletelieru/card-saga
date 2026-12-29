class_name OxColorSwatch
extends BaseButton

const SMALL := Vector2(34, 48)
const LARGE := Vector2(0, 84)
const LABEL_HEIGHT := 26.0
const MARK_HEIGHT := 0.36

var hue := 0
var _named := false


static func create(swatch_hue: int) -> OxColorSwatch:
	var swatch := OxColorSwatch.new()
	swatch.hue = swatch_hue
	swatch.custom_minimum_size = SMALL
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.focus_mode = Control.FOCUS_NONE
	return swatch


static func choice(swatch_hue: int, action: Callable) -> OxColorSwatch:
	var swatch := OxColorSwatch.new()
	swatch.hue = swatch_hue
	swatch._named = true
	swatch.custom_minimum_size = LARGE
	swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	swatch.accessibility_name = OxOneFace.hue_name(swatch_hue)
	swatch.pressed.connect(action)
	return swatch


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()


func _draw() -> void:
	var full := Rect2(Vector2.ZERO, size)
	var edge := Tokens.CARD[&"edge"]
	if has_focus(true):
		edge = get_theme_color(&"accent", ThemeBuilder.TYPE)
	OxCard.draw_stepped(self, full, 3.0, 1, edge)
	OxOneFace.draw_swatch(self, hue, full.grow(-3.0), 3.0, MARK_HEIGHT if _named else 0.5)
	if _named:
		_draw_name()


func _draw_name() -> void:
	var text := OxOneFace.hue_name(hue).capitalize()
	var text_size := get_theme_default_font_size()
	var line := Vector2(0.0, size.y - LABEL_HEIGHT / 2.0)
	draw_string(
		get_theme_default_font(),
		line,
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		size.x,
		text_size,
		Tokens.ONE_INKS[hue]
	)
