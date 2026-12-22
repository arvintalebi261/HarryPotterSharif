class_name GameFonts
extends RefCounted

static var _loaded: bool = false
static var _card_name_font: Font = null
static var _spell_font: Font = null
static var _body_font: Font = null

static func get_card_name_font() -> Font:
	_ensure_loaded()
	return _card_name_font

static func get_spell_font() -> Font:
	_ensure_loaded()
	return _spell_font

static func get_body_font() -> Font:
	_ensure_loaded()
	return _body_font

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_card_name_font = _load_first_existing([
		"res://assets/fonts/harry_potter.ttf",
		"res://assets/fonts/HarryPotter-ov4z.ttf",
		"res://assets/fonts/WizardFont-Bold.otf"
	])
	_spell_font = _load_first_existing([
		"res://assets/fonts/dumbledor.ttf",
		"res://assets/fonts/dum1.ttf",
		"res://assets/fonts/dum2.ttf",
		"res://assets/fonts/WizardFont-Bold.otf"
	])
	_body_font = _load_first_existing([
		"res://assets/fonts/hanry_potter.ttf",
		"res://assets/fonts/HanryPotterDemoRegular.ttf",
		"res://assets/fonts/WizardFont-Regular.otf"
	])

static func _load_first_existing(paths: Array) -> Font:
	for path in paths:
		if ResourceLoader.exists(path):
			var f = load(path) as Font
			if f != null:
				return f
	return null

static func load_card_back_texture() -> Texture2D:
	for path in [
		"res://assets/images/card_back.jpg",
		"res://assets/images/card_back.png",
		"res://assets/images/card_back.jpeg"
	]:
		if ResourceLoader.exists(path):
			var tex = load(path) as Texture2D
			if tex != null:
				return tex
	return null
