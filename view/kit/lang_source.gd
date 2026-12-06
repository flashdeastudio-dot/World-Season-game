class_name LangSource
extends Translation

static var added: LangSource = null


static func install() -> void:
	if added != null:
		return
	added = LangSource.new()
	added.locale = "en"
	TranslationServer.add_translation(added)
	TranslationServer.set_locale("en")


static func remove() -> void:
	if added == null:
		return
	TranslationServer.remove_translation(added)
	added = null


func _get_message(src_message: StringName, _context: StringName) -> StringName:
	var text := String(src_message)
	if text == "":
		return src_message
	return StringName(Lang.t(text))
