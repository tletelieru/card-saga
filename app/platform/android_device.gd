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


static func take_link() -> String:
	if not is_here():
		return ""
	var activity: Object = _runtime().call("getActivity")
	var intent: Object = activity.call("getIntent")
	if intent == null:
		return ""
	var link: Variant = intent.call("getDataString")
	if not link is String:
		return ""
	intent.call("setData", null)
	return link


static func share(text: String) -> bool:
	if not is_here():
		return false
	var intents: Object = JavaClassWrapper.wrap("android.content.Intent")
	var intent: Object = intents.call("Intent", "android.intent.action.SEND")
	intent.call("setType", "text/plain")
	intent.call("putExtra", "android.intent.extra.TEXT", text)
	var chooser: Object = intents.call("createChooser", intent, "Card Saga")
	(_runtime().call("getActivity") as Object).call("startActivity", chooser)
	return JavaClassWrapper.get_exception() == null
