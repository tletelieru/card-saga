class_name QrReader
extends RefCounted

const ZXING := "com.google.zxing."
const LONGEST := 800


static func read(image: Image) -> String:
	if image == null or image.is_empty():
		return ""
	var gray := image.duplicate() as Image
	if gray.get_format() == Image.FORMAT_R8:
		gray = Image.create_from_data(
			gray.get_width(), gray.get_height(), false, Image.FORMAT_L8, gray.get_data()
		)
	var ratio := float(LONGEST) / maxi(gray.get_width(), gray.get_height())
	if ratio < 1.0:
		gray.resize(
			roundi(gray.get_width() * ratio),
			roundi(gray.get_height() * ratio),
			Image.INTERPOLATE_BILINEAR
		)
	gray.convert(Image.FORMAT_L8)
	var width := gray.get_width()
	var height := gray.get_height()
	var source := _create(
		"PlanarYUVLuminanceSource", [gray.get_data(), width, height, 0, 0, width, height, false]
	)
	var binary := _create("common.HybridBinarizer", [source])
	var bitmap := _create("BinaryBitmap", [binary])
	var reader := _create("qrcode.QRCodeReader", [])
	if bitmap == null or reader == null:
		return ""
	var result: Object = reader.call("decode", bitmap)
	if JavaClassWrapper.get_exception() != null or result == null:
		return ""
	return result.call("getText")


static func _create(type: String, arguments: Array) -> Object:
	var java := JavaClassWrapper.wrap(ZXING + type)
	return java.callv(type.get_extension() if type.contains(".") else type, arguments)
