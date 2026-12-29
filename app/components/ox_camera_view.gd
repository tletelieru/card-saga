class_name OxCameraView
extends TextureRect

signal frame_ready(image: Image)

const EVERY := 0.4
const LONG_SIDE := 1280
const GRAY := """
shader_type canvas_item;
uniform mat3 turn = mat3(1.0);
uniform vec2 crop = vec2(1.0);
void fragment() {
	vec2 spot = (UV - 0.5) * crop + 0.5;
	COLOR = vec4(vec3(texture(TEXTURE, fract((turn * vec3(spot, 1.0)).xy)).r), 1.0);
}
"""

var _feed: CameraFeed
var _wait := 0.0
var _paint := ShaderMaterial.new()


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paint.shader = Shader.new()
	_paint.shader.code = GRAY
	material = _paint


func start() -> void:
	CameraServer.camera_feeds_updated.connect(_on_feeds)
	CameraServer.monitoring_feeds = true


func _exit_tree() -> void:
	if _feed != null:
		_feed.feed_is_active = false
		_feed = null
	CameraServer.monitoring_feeds = false


func _process(delta: float) -> void:
	if _feed == null:
		return
	_fit()
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		frame_ready.emit(texture.get_image())


func _fit() -> void:
	var turn := _feed.feed_transform
	_paint.set_shader_parameter(&"turn", turn)
	var picture := texture.get_size()
	if picture.y <= 0.0 or size.y <= 0.0:
		return
	if absf(turn.x.y) > 0.5:
		picture = Vector2(picture.y, picture.x)
	var ratio := (size.x / size.y) / (picture.x / picture.y)
	_paint.set_shader_parameter(&"crop", Vector2(minf(ratio, 1.0), minf(1.0 / ratio, 1.0)))


func _on_feeds() -> void:
	if _feed != null:
		return
	for feed: CameraFeed in CameraServer.feeds():
		if feed.get_position() == CameraFeed.FEED_BACK:
			_open(feed)
			return


func _open(feed: CameraFeed) -> void:
	_feed = feed
	var best := 0
	for index in feed.formats.size():
		if _miss(feed, index) < _miss(feed, best):
			best = index
	_feed.set_format(best, {})
	_feed.feed_is_active = true
	var picture := CameraTexture.new()
	picture.camera_feed_id = feed.get_id()
	picture.which_feed = CameraServer.FEED_RGBA_IMAGE
	picture.camera_is_active = true
	texture = picture


func _miss(feed: CameraFeed, index: int) -> int:
	return absi((feed.formats[index]["width"] as int) - LONG_SIDE)
