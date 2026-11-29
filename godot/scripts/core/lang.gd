class_name Lang
extends RefCounted
## The game is written in French; another language is laid over it where text is drawn or
## measured. Lang.t takes the French as it is about to be shown and gives it back in the chosen
## language: a whole string first, then a template with numbers or names in it ("Niveau %d"), then
## piece by piece across what joins several texts on one line. Translations live in
## res://lang/<code>.json, keyed by the French. Anything not found is shown as it is.

const LANGUAGES := [{code = "fr", name = "Français"}, {code = "en", name = "English"}]
## Joins between texts drawn as one string, longest first so "\n\n" is not cut as two "\n".
const SEPARATORS := ["\n\n", "\n", "   ·   ", "  ·  ", "  · ", " · ", " — ", ", ", " / "]

static var _words := {}
## [[RegEx, translated template]], most specific first.
static var _templates: Array = []
static var _said := {}
static var _in_use := 0


## Switches to LANGUAGES[index]; French needs nothing loaded.
static func use(index: int) -> void:
	if index == _in_use:
		return
	_in_use = index
	_words = {}
	_templates = []
	_said = {}
	var code: String = LANGUAGES[clampi(index, 0, LANGUAGES.size() - 1)].code
	if code == "fr":
		return
	var path := "res://lang/%s.json" % code
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		push_error("Lang: %s is missing or not a JSON object; the game stays in French." % path)
		return
	_words = data
	var keys: Array = _words.keys().filter(func(key: String) -> bool: return "%" in key)
	keys.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	for key: String in keys:
		var pattern := RegEx.create_from_string("^" + _pattern(key) + "$")
		if pattern == null:
			push_error("Lang: template %s does not compile." % key)
			continue
		_templates.append([pattern, _words[key]])


static func t(text: String) -> String:
	if _words.is_empty() or text.is_empty():
		return text
	if not _said.has(text):
		_said[text] = _translate(text)
	return _said[text]


static func _translate(text: String) -> String:
	if _words.has(text):
		return _words[text]
	for template: Array in _templates:
		var found: RegExMatch = template[0].search(text)
		if found == null:
			continue
		var filled: String = template[1]
		for i in range(1, found.get_group_count() + 1):
			filled = filled.replace("{%d}" % i, t(found.get_string(i)))
		return filled
	for separator: String in SEPARATORS:
		if separator in text:
			return separator.join(Array(text.split(separator)).map(func(part: String) -> String: return t(part)))
	return text


## A French template as a pattern: its words literally, each %d / %s / %.1f a group. The translated
## template marks where each group goes with {1}, {2}… (word order may change between languages).
static func _pattern(key: String) -> String:
	var pattern := ""
	var parts := RegEx.create_from_string("%(\\.\\d+)?[dsf]|%%").search_all(key)
	var from := 0
	for part in parts:
		pattern += _escape(key.substr(from, part.get_start() - from))
		pattern += "%" if part.get_string() == "%%" else ("(-?\\d+)" if part.get_string() == "%d" else "(.+?)")
		from = part.get_end()
	return pattern + _escape(key.substr(from))


static func _escape(text: String) -> String:
	var escaped := ""
	for c in text:
		escaped += "\\" + c if c in "\\.^$|?*+()[]{}" else c
	return escaped
