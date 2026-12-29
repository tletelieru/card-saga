@tool
extends EditorPlugin

var _export := AndroidExtras.new()


func _enter_tree() -> void:
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)


class AndroidExtras:
	extends EditorExportPlugin

	const LIBRARIES: Array[String] = ["com.google.zxing:core:3.5.3"]

	func _get_name() -> String:
		return "AndroidExtras"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_dependencies(
		_platform: EditorExportPlatform, _debug: bool
	) -> PackedStringArray:
		return LIBRARIES
