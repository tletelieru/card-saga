class_name ThemeBuilder
extends RefCounted

const TYPE := &"Ox"
const PIXEL_FONT := preload("res://assets/fonts/vt323.ttf")
const PLAIN_FONT := preload("res://assets/fonts/inter.ttf")
const PIXEL_SIZE := 21.0
const PLAIN_SIZE := 16.0
const SHADE := 4
const TEXTURE_SIZE := 24

static var _plain_texture: ImageTexture
static var _shaded_texture: ImageTexture


static func build(
	accent: Color, dark: bool, text_scale: float = 1.0, pixel_font: bool = true
) -> Theme:
	var theme := Theme.new()
	var colors := Tokens.colors(dark).duplicate()
	colors[&"accent"] = accent
	for key: StringName in colors:
		theme.set_color(key, TYPE, colors[key])
	var base := (PIXEL_SIZE if pixel_font else PLAIN_SIZE) * text_scale
	theme.default_font = PIXEL_FONT if pixel_font else PLAIN_FONT
	theme.default_font_size = roundi(base)
	_labels(theme, colors, base)
	_buttons(theme, colors, base)
	_panels(theme, colors)
	_fields(theme, colors, base)
	_scroll(theme, colors)
	return theme


static func pixel_box(
	color: Color, horizontal: int, vertical: int, shaded: bool = false
) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = _texture(shaded)
	box.modulate_color = color
	box.set_texture_margin_all(Tokens.PIXEL + SHADE)
	box.content_margin_left = horizontal
	box.content_margin_right = horizontal
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical + (SHADE if shaded else 0)
	return box


static func _texture(shaded: bool) -> ImageTexture:
	if shaded:
		if _shaded_texture == null:
			_shaded_texture = _draw_texture(true)
		return _shaded_texture
	if _plain_texture == null:
		_plain_texture = _draw_texture(false)
	return _plain_texture


static func _draw_texture(shaded: bool) -> ImageTexture:
	var image := Image.create_empty(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	if shaded:
		image.fill_rect(Rect2i(0, TEXTURE_SIZE - SHADE, TEXTURE_SIZE, SHADE), Color(0.8, 0.8, 0.8))
	var last := TEXTURE_SIZE - Tokens.PIXEL
	for x: int in [0, last]:
		for y: int in [0, last]:
			image.fill_rect(Rect2i(x, y, Tokens.PIXEL, Tokens.PIXEL), Color.TRANSPARENT)
	return ImageTexture.create_from_image(image)


static func _outline(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = color
	box.set_border_width_all(Tokens.PIXEL)
	box.set_expand_margin_all(2)
	return box


static func _labels(theme: Theme, colors: Dictionary[StringName, Color], base: float) -> void:
	theme.set_color(&"font_color", &"Label", colors[&"ink"])
	theme.set_constant(&"line_spacing", &"Label", 0)
	var tones: Dictionary[StringName, StringName] = {
		&"OxMuted": &"mute",
		&"OxAccent": &"accent",
		&"OxGood": &"good",
		&"OxBad": &"bad",
		&"OxGold": &"gold",
		&"OxOnAccent": &"on_accent",
	}
	for variation: StringName in tones:
		theme.set_type_variation(variation, &"Label")
		theme.set_color(&"font_color", variation, colors[tones[variation]])
	theme.set_type_variation(&"OxTitle", &"Label")
	theme.set_font_size(&"font_size", &"OxTitle", roundi(base * 1.35))
	theme.set_type_variation(&"OxGoldTitle", &"Label")
	theme.set_font_size(&"font_size", &"OxGoldTitle", roundi(base * 1.35))
	theme.set_color(&"font_color", &"OxGoldTitle", colors[&"gold"])
	theme.set_type_variation(&"OxCall", &"Label")
	theme.set_font_size(&"font_size", &"OxCall", roundi(base * 1.35))
	theme.set_color(&"font_color", &"OxCall", colors[&"on_accent"])
	theme.set_type_variation(&"OxHuge", &"Label")
	theme.set_font_size(&"font_size", &"OxHuge", roundi(base * 2.0))


static func _buttons(theme: Theme, colors: Dictionary[StringName, Color], base: float) -> void:
	_button(theme, &"Button", colors[&"raised"], colors[&"ink"], colors)
	_variant(theme, &"OxPrimary", colors[&"accent"], colors[&"on_accent"], colors)
	_variant(theme, &"OxDanger", colors[&"bad"], colors[&"on_accent"], colors)
	_variant(theme, &"OxTile", colors[&"surface"], colors[&"ink"], colors)
	theme.set_type_variation(&"OxSmall", &"Button")
	theme.set_font_size(&"font_size", &"OxSmall", roundi(base * 0.9))
	_variant(theme, &"OxAction", colors[&"raised"], colors[&"ink"], colors, 5)
	theme.set_font_size(&"font_size", &"OxAction", roundi(base * 0.95))
	theme.set_type_variation(&"OxSegment", &"Button")
	var off := pixel_box(Color.TRANSPARENT, 4, 6)
	var on := pixel_box(colors[&"accent"], 4, 6)
	for state: StringName in [&"normal", &"hover", &"disabled"]:
		theme.set_stylebox(state, &"OxSegment", off)
	for state: StringName in [&"pressed", &"hover_pressed"]:
		theme.set_stylebox(state, &"OxSegment", on)
	theme.set_color(&"font_pressed_color", &"OxSegment", colors[&"on_accent"])
	theme.set_color(&"font_hover_pressed_color", &"OxSegment", colors[&"on_accent"])
	theme.set_type_variation(&"OxGhost", &"Button")
	var clear := pixel_box(Color.TRANSPARENT, 6, 4)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		theme.set_stylebox(state, &"OxGhost", clear)


static func _variant(
	theme: Theme,
	variation: StringName,
	fill: Color,
	text: Color,
	colors: Dictionary[StringName, Color],
	side: int = 12
) -> void:
	theme.set_type_variation(variation, &"Button")
	_button(theme, variation, fill, text, colors, side)


static func _button(
	theme: Theme,
	type: StringName,
	fill: Color,
	text: Color,
	colors: Dictionary[StringName, Color],
	side: int = 12
) -> void:
	theme.set_stylebox(&"normal", type, pixel_box(fill, side, 6, true))
	theme.set_stylebox(&"hover", type, pixel_box(fill.lerp(colors[&"ink"], 0.06), side, 6, true))
	theme.set_stylebox(&"pressed", type, pixel_box(fill.lerp(colors[&"ink"], 0.14), side, 8))
	theme.set_stylebox(&"disabled", type, pixel_box(Color(fill, 0.45), side, 6, true))
	theme.set_stylebox(&"focus", type, _outline(colors[&"accent"]))
	var states: Array[StringName] = [
		&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"
	]
	for state in states:
		theme.set_color(state, type, text)
	theme.set_color(&"font_disabled_color", type, Color(text, 0.55))


static func _panels(theme: Theme, colors: Dictionary[StringName, Color]) -> void:
	theme.set_stylebox(&"panel", &"PanelContainer", pixel_box(colors[&"surface"], 12, 10))
	var fills: Dictionary[StringName, Color] = {
		&"OxRaised": colors[&"raised"],
		&"OxAvatarBox": colors[&"mute"],
	}
	for variation: StringName in fills:
		theme.set_type_variation(variation, &"PanelContainer")
		theme.set_stylebox(&"panel", variation, pixel_box(fills[variation], 4, 4))
	theme.set_type_variation(&"OxTight", &"PanelContainer")
	theme.set_stylebox(&"panel", &"OxTight", pixel_box(colors[&"surface"], 6, 6))
	theme.set_type_variation(&"OxGoldBox", &"PanelContainer")
	theme.set_stylebox(&"panel", &"OxGoldBox", pixel_box(colors[&"gold"], 16, 8))
	theme.set_type_variation(&"OxPage", &"Panel")
	var page := StyleBoxFlat.new()
	page.bg_color = colors[&"bg"]
	theme.set_stylebox(&"panel", &"OxPage", page)
	theme.set_type_variation(&"OxScrim", &"Panel")
	var scrim := StyleBoxFlat.new()
	scrim.bg_color = colors[&"scrim"]
	theme.set_stylebox(&"panel", &"OxScrim", scrim)
	var rule := StyleBoxLine.new()
	rule.color = colors[&"line"]
	rule.thickness = 2
	theme.set_stylebox(&"separator", &"HSeparator", rule)
	theme.set_constant(&"separation", &"HSeparator", 2)


static func _fields(theme: Theme, colors: Dictionary[StringName, Color], base: float) -> void:
	theme.set_stylebox(&"normal", &"LineEdit", pixel_box(colors[&"surface"], 12, 8))
	theme.set_stylebox(&"focus", &"LineEdit", _outline(colors[&"accent"]))
	theme.set_color(&"font_color", &"LineEdit", colors[&"ink"])
	theme.set_color(&"caret_color", &"LineEdit", colors[&"accent"])
	theme.set_color(&"font_placeholder_color", &"LineEdit", colors[&"mute"])
	theme.set_color(&"selection_color", &"LineEdit", Color(colors[&"accent"], 0.3))
	theme.set_font_size(&"font_size", &"LineEdit", roundi(base * 1.2))
	theme.set_type_variation(&"OxCode", &"LineEdit")
	theme.set_font_size(&"font_size", &"OxCode", roundi(base * 2.2))


static func _scroll(theme: Theme, colors: Dictionary[StringName, Color]) -> void:
	theme.set_stylebox(&"panel", &"ScrollContainer", StyleBoxEmpty.new())
	theme.set_stylebox(&"focus", &"ScrollContainer", StyleBoxEmpty.new())
	theme.set_stylebox(&"scroll", &"VScrollBar", StyleBoxEmpty.new())
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		theme.set_stylebox(state, &"VScrollBar", pixel_box(colors[&"line"], 3, 3))
