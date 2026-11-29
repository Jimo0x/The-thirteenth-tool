extends RefCounted
## The English laid over the French where text is drawn.

var t


func test_english_covers_whole_lines_templates_and_joined_texts() -> void:
	Lang.use(1)
	t.eq(Lang.t("Jouer"), "Play", "a whole line")
	t.eq(Lang.t("Niveau 4"), "Level 4", "a template with a number")
	t.eq(Lang.t("La Jument de Minuit chancelle…"), "The Midnight Mare staggers…", "a template with a name, itself translated")
	t.eq(Lang.t("Niveau 2  ·  +5 Cire"), "Level 2  ·  +5 Wax", "texts joined on one line")
	t.eq(Lang.t("Haut : prendre sa lanterne"), "Up: take his lantern", "a template whose value is itself a line")
	t.eq(Lang.t("Rien de connu ici"), "Rien de connu ici", "anything unknown is shown as it is")
	Lang.use(0)
	t.eq(Lang.t("Jouer"), "Jouer", "and back to French")


func test_every_template_compiles_and_names_its_places() -> void:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://lang/en.json"))
	t.ok(words.size() > 700, "the game's texts are there (%d)" % words.size())
	var bad := words.keys().filter(func(key: String) -> bool:
		var places := RegEx.create_from_string("%(\\.\\d+)?[dsf]").search_all(key).size()
		return places > 0 and not words[key].contains("{%d}" % places))
	t.eq(bad, [], "each template's translation says where its last value goes")
