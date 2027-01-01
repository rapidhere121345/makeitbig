extends Label
## Fit short paragraphs to the current font and translated copy. Keep the
## original line count and give the last line room for more than one word.
## Only the right inset changes. The source text stays intact for translation.


func _ready() -> void:
	resized.connect(balance)
	balance()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		balance.call_deferred()


func balance() -> void:
	var width := floori(size.x)
	if width < 120 or not is_inside_tree():
		return
	var copy := tr(text)
	var paragraph := TextParagraph.new()
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE | autowrap_trim_flags
	paragraph.add_string(copy, get_theme_font("font"), get_theme_font_size("font_size"))
	paragraph.width = width
	var count := paragraph.get_line_count()
	var inset := 0
	if count > 1 and count <= 5 and not copy.contains("\n"):
		var best := INF
		# At most 25 measurements. Prefer a sentence break to a mid-phrase
		# break when both arrangements leave similar space on each line.
		for step in 25:
			var pad := floori(width * step * 0.02)
			paragraph.width = width - pad
			if paragraph.get_line_count() > count: break
			var score := _score(paragraph, copy, width)
			if score < best:
				best = score
				inset = pad
	if get_theme_stylebox("normal").get_content_margin(SIDE_RIGHT) == inset:
		return
	var margin := StyleBoxEmpty.new()
	margin.content_margin_right = inset
	add_theme_stylebox_override("normal", margin)


func _score(paragraph: TextParagraph, copy: String, width: int) -> float:
	var longest := 0.0
	var shortest := float(width)
	var bonus := 0.0
	for i in paragraph.get_line_count():
		var length := paragraph.get_line_width(i)
		longest = maxf(longest, length)
		shortest = minf(shortest, length)
		if i == 0: continue
		var start := paragraph.get_line_range(i).x
		var end := copy.left(start).strip_edges().right(1)
		if end.is_empty(): continue
		# Include the ideographic full stop and fullwidth punctuation.
		if end in ".!?" or end.unicode_at(0) in [0x3002, 0xff01, 0xff1f]: bonus += 0.24
		elif end == "," or end.unicode_at(0) == 0xff0c: bonus += 0.10
	return (longest - shortest) / width - bonus
