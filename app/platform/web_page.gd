class_name WebPage
extends RefCounted

const TAKE_CODE := """(() => {
	const url = new URL(location.href)
	const code = url.searchParams.get('c') || ''
	if (code) {
		url.searchParams.delete('c')
		history.replaceState(null, '', url)
	}
	return code
})()"""


static func is_here() -> bool:
	return OS.has_feature("web")


static func origin() -> String:
	return str(JavaScriptBridge.eval("location.origin", true)) if is_here() else ""


static func take_code() -> String:
	return RoomCode.clean(str(JavaScriptBridge.eval(TAKE_CODE, true))) if is_here() else ""
