class_name OxScreen
extends Control

@export var game: StringName = GamePalettes.HUB

var full_width := false
var body := VBoxContainer.new()
var footer := VBoxContainer.new()
var _background := Panel.new()
var _margin := MarginContainer.new()
var _column := VBoxContainer.new()
var _scroll := ScrollContainer.new()


func _init() -> void:
	_background.theme_type_variation = &"OxPage"
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [_background, _margin]:
		add_child(part)
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for box: VBoxContainer in [_column, body, footer]:
		box.add_theme_constant_override(&"separation", Tokens.GAP)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(body)
	_column.add_child(_scroll)
	_column.add_child(footer)
	_margin.add_child(_column)


func _ready() -> void:
	OxCard.use_deck_of(game)
	Settings.changed.connect(_apply_theme)
	resized.connect(_layout)
	_apply_theme()
	_build()
	_layout()


func is_wide() -> bool:
	return size.x >= Tokens.WIDE_FROM


func fix_body() -> void:
	_scroll.remove_child(body)
	_column.remove_child(_scroll)
	_scroll.queue_free()
	_column.add_child(body)
	_column.move_child(body, 0)


func handle_back() -> bool:
	for child in get_children():
		var dialog := child as OxDialog
		if dialog != null and not dialog.locked and not dialog.is_queued_for_deletion():
			dialog.queue_free()
			return true
	return false


func set_top_bar(bar: OxTopBar) -> void:
	bar.back_pressed.connect(Router.back)
	_column.add_child(bar)
	_column.move_child(bar, 0)


func _build() -> void:
	pass


func _resized() -> void:
	pass


func _apply_theme() -> void:
	theme = Settings.build_theme(game)


func _layout() -> void:
	var safe := safe_insets(size)
	var column := float(Tokens.WIDE_COLUMN if is_wide() else Tokens.PHONE_COLUMN)
	if full_width:
		column = size.x
	var side := maxf(Tokens.PAGE_MARGIN, (size.x - column) / 2.0)
	_margin.add_theme_constant_override(&"margin_left", roundi(maxf(side, safe.position.x)))
	_margin.add_theme_constant_override(&"margin_right", roundi(maxf(side, safe.size.x)))
	_margin.add_theme_constant_override(&"margin_top", roundi(safe.position.y) + Tokens.GAP)
	_margin.add_theme_constant_override(&"margin_bottom", roundi(safe.size.y) + Tokens.PAGE_MARGIN)
	_resized()


static func safe_insets(space: Vector2) -> Rect2:
	if not OS.has_feature("mobile"):
		return Rect2()
	var window := Vector2(DisplayServer.window_get_size())
	if window.x <= 0.0 or window.y <= 0.0:
		return Rect2()
	var area := Rect2(DisplayServer.get_display_safe_area())
	var ratio := space / window
	return Rect2(area.position * ratio, (window - area.end).max(Vector2.ZERO) * ratio)
