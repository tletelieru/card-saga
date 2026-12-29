class_name IncomingLink
extends RefCounted


static func take() -> JoinLink:
	if WebPage.is_here():
		var code := WebPage.take_code()
		var server := ServerAddress.clean(WebPage.origin())
		if code.length() != RoomCode.LENGTH or server.is_empty():
			return null
		return JoinLink.online(server, code)
	return JoinLink.parse(AndroidDevice.take_link())
