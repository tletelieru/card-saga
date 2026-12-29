class_name TestQr
extends GdUnitTestSuite

const LINK := "cardsaga://join?h=192.168.43.1&p=47770&c=4K7P"
const ROWS: Array[String] = [
	"1fcf46a7f",
	"104524841",
	"175e52a5d",
	"175e04a5d",
	"17537905d",
	"10570a841",
	"1fd55557f",
	"001857e00",
	"17c48f57c",
	"04098a247",
	"0bc1f959c",
	"06908c34e",
	"08f573ebb",
	"19b7a436d",
	"014735426",
	"0c1420ba7",
	"0bfbbd338",
	"1da942ec7",
	"045965800",
	"189ef0eec",
	"1f5ce4b10",
	"179df14ed",
	"15e64a55a",
	"1094d7c46",
	"1759df5fb",
	"001a0a11f",
	"1fc569756",
	"105a1d11d",
	"175753dfa",
	"175a2c23d",
	"175af5a48",
	"104524ad4",
	"1fd22d1aa",
]


func test_a_link_gives_the_code_checked_with_an_outside_reader() -> void:
	var code := QrEncoder.encode(LINK)
	assert_int(code.size).is_equal(ROWS.size())
	for y in code.size:
		var row := 0
		for x in code.size:
			row = row << 1 | int(code.is_dark(x, y))
		assert_str("%09x" % row).is_equal(ROWS[y])


func test_a_text_that_does_not_fit_gives_nothing() -> void:
	assert_object(QrEncoder.encode("x".repeat(107))).is_null()
