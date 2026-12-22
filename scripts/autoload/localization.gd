extends Node
## Autoload "Localization": loads every CSV file in data/translations/ into Godot's TranslationServer.
## CSV format: the first column is the English text (it is also the lookup key); every other column
## is a language code (te, hi, ar...). A new column is a new language: no code changes needed.
## The "_language_name" row holds each language's own name for the Settings menu.
## Every font in assets/fonts/ becomes a fallback of the default font, so each script (Telugu,
## Devanagari, Arabic...) is drawn with a font that has its letters. Right-to-left languages mirror
## the UI automatically (Godot reads the direction from the language code).
## Two settings: language (all game text) and help_language (the "Explain in my language" panels).

signal language_changed(code: String)
signal help_language_changed(code: String)

@export var translations_folder: String = "res://data/translations"
@export var fonts_folder: String = "res://assets/fonts"
## The language of the first CSV column and of all text in JSON files and scenes.
@export var source_language: String = "en"
## CSV row whose cells are each language's own name, shown in Settings ("తెలుగు", "हिन्दी").
@export var language_name_key: String = "_language_name"
@export var font_extensions: PackedStringArray = ["ttf", "otf", "woff", "woff2"]

## Language codes in CSV column order, source language first.
var languages: Array[String] = []
var language: String = "en"
var help_language: String = "en"

var _translations: Dictionary = {}


func _ready() -> void:
	languages.append(source_language)
	language = source_language
	help_language = source_language
	_load_translations()
	_load_fonts()


func set_language(code: String) -> void:
	code = code if languages.has(code) else source_language
	language = code
	TranslationServer.set_locale(code)
	language_changed.emit(code)


func set_help_language(code: String) -> void:
	help_language = code if languages.has(code) else source_language
	help_language_changed.emit(help_language)


## English text in the current game language.
func text(english: String) -> String:
	return text_in(language, english)


## English text in the help language.
func help_text(english: String) -> String:
	return text_in(help_language, english)


func text_in(code: String, english: String) -> String:
	if english == "" or not _translations.has(code):
		return english
	var translated: String = str((_translations[code] as Translation).get_message(english))
	return translated if translated != "" else english


## A JSON field written per language, e.g. "explain_te". Falls back to the English one ("explain_en").
func field_in(data: Dictionary, field: String, code: String) -> String:
	for lang: String in [code, source_language]:
		var value: String = str(data.get("%s_%s" % [field, lang], ""))
		if value != "":
			return value
	return ""


## The language's own name ("తెలుగు"); falls back to its English name.
func language_name(code: String) -> String:
	var own: String = text_in(code, language_name_key)
	return own if own != language_name_key else english_name(code)


func english_name(code: String) -> String:
	return TranslationServer.get_locale_name(code)


func is_rtl(code: String) -> bool:
	return TextServerManager.get_primary_interface().is_locale_right_to_left(code)


## "తెలుగులో వివరించు (Explain in Telugu)": the help language's words, plus English when they differ.
func explain_button_text() -> String:
	var own: String = text_in(help_language, JsonData.ui_raw("explain_button"))
	if help_language == source_language or help_language == language:
		return own
	return "%s (%s)" % [own, JsonData.ui_raw("explain_button_english") % english_name(help_language)]


func _load_translations() -> void:
	if not DirAccess.dir_exists_absolute(translations_folder):
		push_warning("No translations folder: %s" % translations_folder)
		return
	var files: PackedStringArray = DirAccess.get_files_at(translations_folder)
	files.sort()
	for file: String in files:
		if file.get_extension().to_lower() == "csv":
			_load_csv(translations_folder.path_join(file))
	for code: String in _translations:
		TranslationServer.add_translation(_translations[code])


func _load_csv(path: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Could not read %s" % path)
		return
	var codes: PackedStringArray = file.get_csv_line()
	for i: int in codes.size():
		codes[i] = codes[i].replace("\ufeff", "").strip_edges()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 2 or row[0].strip_edges() == "":
			continue
		for i: int in range(1, mini(row.size(), codes.size())):
			var value: String = row[i].trim_suffix("\r")
			if codes[i] != "" and value != "":
				_translation_for(codes[i]).add_message(row[0], value)


func _translation_for(code: String) -> Translation:
	if not _translations.has(code):
		var translation: Translation = Translation.new()
		translation.locale = code
		_translations[code] = translation
		languages.append(code)
	return _translations[code]


func _load_fonts() -> void:
	if not DirAccess.dir_exists_absolute(fonts_folder):
		return
	var fonts: Array[Font] = []
	for file: String in ResourceLoader.list_directory(fonts_folder):
		if font_extensions.has(file.get_extension().to_lower()):
			var font: Font = load(fonts_folder.path_join(file)) as Font
			if font != null:
				fonts.append(font)
	if fonts.is_empty():
		return
	var base: Font = ThemeDB.fallback_font
	var chain: Array[Font] = base.fallbacks.duplicate()
	chain.append_array(fonts)
	base.fallbacks = chain
