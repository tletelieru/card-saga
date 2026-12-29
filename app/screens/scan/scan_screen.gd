extends OxScreen

const PERMISSION := "android.permission.CAMERA"

var _camera: OxCameraView
var _done := false


func _build() -> void:
	fix_body()
	set_top_bar(OxTopBar.create("SCAN_QR", true))
	footer.add_child(OxButton.create("USE_CODE", Router.back))
	get_tree().on_request_permissions_result.connect(_on_permission)
	if AndroidDevice.is_here() and OS.request_permission(PERMISSION):
		_open()
	elif not AndroidDevice.is_here():
		_explain()


func _on_permission(permission: String, granted: bool) -> void:
	if permission != PERMISSION or _camera != null:
		return
	if granted:
		_open()
	else:
		_explain()


func _explain() -> void:
	body.add_child(OxEmptyState.create(&"wifi", "CAMERA_NEEDED", "CAMERA_NEEDED_BODY"))


func _open() -> void:
	_camera = OxCameraView.new()
	body.add_child(_camera)
	body.add_child(OxLabel.create("SCAN_HINT", &"OxMuted", true).centered())
	_camera.frame_ready.connect(_on_frame)
	_camera.start()


func _on_frame(image: Image) -> void:
	if _done:
		return
	var link := JoinLink.parse(QrReader.read(image))
	if link == null:
		return
	_done = true
	OxSfx.play(&"chime")
	Lobby.scanned = link
	Router.enter()
