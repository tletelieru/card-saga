class_name AndroidDevice
extends RefCounted

const HOTSPOT_ACTIONS: Array[String] = [
	"android.settings.TETHER_SETTINGS", "android.settings.WIRELESS_SETTINGS"
]

static var _lock: Object


static func is_here() -> bool:
	return OS.has_feature("android") and Engine.has_singleton("AndroidRuntime")


static func hear_broadcasts(listen: bool) -> void:
	if not is_here():
		return
	if _lock == null:
		var context: Object = _runtime().call("getApplicationContext")
		var wifi: Object = context.call("getSystemService", "wifi")
		if wifi == null:
			return
		_lock = wifi.call("createMulticastLock", "card-saga")
		_lock.call("setReferenceCounted", false)
	_lock.call("acquire" if listen else "release")


static func open_hotspot_settings() -> void:
	if not is_here():
		return
	var intents: Object = JavaClassWrapper.wrap("android.content.Intent")
	var activity: Object = _runtime().call("getActivity")
	for action in HOTSPOT_ACTIONS:
		var intent: Object = intents.call("Intent", action)
		activity.call("startActivity", intent)
		if JavaClassWrapper.get_exception() == null:
			return


static func _runtime() -> Object:
	return Engine.get_singleton("AndroidRuntime")
